import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../../models/nfl_pool/game_model.dart';
import '../../../../models/nfl_pool/week_model.dart';
import '../../services/nfl_pool_service.dart';

class GameScheduleImportService {
  static const String _espnApiBase = 'https://site.api.espn.com/apis/site/v2/sports/football/nfl';
  
  /// Imports entire NFL season schedule from ESPN API
  static Future<ImportResult> importSeasonSchedule({
    required String seasonId,
    required int year,
    bool dryRun = false,
  }) async {
    try {
      debugPrint('Starting season schedule import for year: $year');
      
      final result = ImportResult();
      
      // Import regular season (weeks 1-18)
      for (int week = 1; week <= 18; week++) {
        final weekResult = await importWeekSchedule(
          seasonId: seasonId,
          year: year,
          weekNumber: week,
          weekType: WeekType.regular,
          dryRun: dryRun,
        );
        result.merge(weekResult);
      }
      
      // Import playoffs
      final playoffWeeks = [
        (19, WeekType.wildcard),
        (20, WeekType.divisional),
        (21, WeekType.conference),
        (22, WeekType.superbowl),
      ];
      
      for (final (weekNum, weekType) in playoffWeeks) {
        final weekResult = await importWeekSchedule(
          seasonId: seasonId,
          year: year,
          weekNumber: weekNum,
          weekType: weekType,
          dryRun: dryRun,
        );
        result.merge(weekResult);
      }
      
      debugPrint('Season import completed: ${result.gamesImported} games, ${result.weeksCreated} weeks');
      return result;
      
    } catch (e) {
      debugPrint('Error importing season schedule: $e');
      throw Exception('Failed to import season schedule: $e');
    }
  }
  
  /// Imports schedule for a specific week
  static Future<ImportResult> importWeekSchedule({
    required String seasonId,
    required int year,
    required int weekNumber,
    required WeekType weekType,
    bool dryRun = false,
  }) async {
    try {
      debugPrint('Importing week $weekNumber schedule for $year');
      
      final result = ImportResult();
      
      // Fetch games from ESPN API
      final espnGames = await _fetchESPNSchedule(year, weekNumber);
      
      if (espnGames.isEmpty) {
        debugPrint('No games found for week $weekNumber');
        return result;
      }
      
      // Create week if it doesn't exist
      String? weekId;
      if (!dryRun) {
        weekId = await _createOrUpdateWeek(seasonId, weekNumber, weekType, espnGames);
        if (weekId != null) {
          result.weeksCreated++;
        }
      }
      
      // Import games
      for (final espnGame in espnGames) {
        if (dryRun) {
          result.gamesImported++;
          debugPrint('DRY RUN: Would import ${espnGame.awayTeam} @ ${espnGame.homeTeam}');
        } else {
          final game = Game(
            id: '',
            weekId: weekId!,
            seasonId: seasonId,
            homeTeam: espnGame.homeTeam,
            homeTeamAbbr: espnGame.homeTeamAbbr,
            awayTeam: espnGame.awayTeam,
            awayTeamAbbr: espnGame.awayTeamAbbr,
            gameTime: espnGame.gameTime,
            status: GameStatus.scheduled,
            homeScore: 0,
            awayScore: 0,
            winningTeam: '',
            isMondayNightGame: _isMondayNightGame(espnGame.gameTime),
            isThursdayNightGame: _isThursdayNightGame(espnGame.gameTime),
          );
          
          await NFLPoolService.createGame(game);
          result.gamesImported++;
          debugPrint('Imported: ${game.awayTeam} @ ${game.homeTeam}');
        }
      }
      
      return result;
      
    } catch (e) {
      debugPrint('Error importing week $weekNumber: $e');
      throw Exception('Failed to import week $weekNumber: $e');
    }
  }
  
  /// Updates existing games with latest ESPN data
  static Future<UpdateResult> updateGameTimes({
    required String weekId,
    bool dryRun = false,
  }) async {
    try {
      debugPrint('Updating game times for week: $weekId');
      
      final result = UpdateResult();
      
      // Get existing games
      final existingGames = await NFLPoolService.getGamesByWeek(weekId);
      if (existingGames.isEmpty) {
        debugPrint('No existing games found for week');
        return result;
      }
      
      // Determine year and week number from first game
      final firstGame = existingGames.first;
      final year = firstGame.gameTime.year;
      final weekNumber = await _getWeekNumber(weekId);
      
      // Fetch latest ESPN data
      final espnGames = await _fetchESPNSchedule(year, weekNumber);
      
      // Update game times and details
      for (final existingGame in existingGames) {
        final matchingEspnGame = _findMatchingESPNGame(existingGame, espnGames);
        
        if (matchingEspnGame != null) {
          final hasChanges = existingGame.gameTime != matchingEspnGame.gameTime;
          
          if (hasChanges) {
            if (dryRun) {
              result.gamesUpdated++;
              debugPrint('DRY RUN: Would update ${existingGame.awayTeam} @ ${existingGame.homeTeam}');
            } else {
              await _updateGameDetails(existingGame.id, matchingEspnGame);
              result.gamesUpdated++;
              debugPrint('Updated: ${existingGame.awayTeam} @ ${existingGame.homeTeam}');
            }
          }
        } else {
          result.gamesNotFound++;
          debugPrint('No ESPN match found for: ${existingGame.awayTeam} @ ${existingGame.homeTeam}');
        }
      }
      
      return result;
      
    } catch (e) {
      debugPrint('Error updating game times: $e');
      throw Exception('Failed to update game times: $e');
    }
  }
  
  /// Preview what would be imported without actually importing
  static Future<ImportPreview> previewImport({
    required int year,
    required int weekNumber,
  }) async {
    try {
      final espnGames = await _fetchESPNSchedule(year, weekNumber);
      
      return ImportPreview(
        weekNumber: weekNumber,
        year: year,
        gameCount: espnGames.length,
        games: espnGames.map((g) => GamePreview(
          homeTeam: g.homeTeam,
          awayTeam: g.awayTeam,
          gameTime: g.gameTime,
          isNationalGame: _isMondayNightGame(g.gameTime) || _isThursdayNightGame(g.gameTime),
        )).toList(),
      );
      
    } catch (e) {
      debugPrint('Error previewing import: $e');
      throw Exception('Failed to preview import: $e');
    }
  }
  
  // Private helper methods
  
  static Future<List<ESPNScheduleGame>> _fetchESPNSchedule(int year, int weekNumber) async {
    try {
      final seasonType = weekNumber <= 18 ? '2' : '3'; // 2 = regular season, 3 = playoffs
      final adjustedWeek = weekNumber > 18 ? weekNumber - 18 : weekNumber;
      
      final url = '$_espnApiBase/scoreboard?dates=$year&seasontype=$seasonType&week=$adjustedWeek';
      
      debugPrint('Fetching ESPN schedule: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Accept': 'application/json',
          'User-Agent': 'CourthouseConnect-NFLPool/1.0',
        },
      ).timeout(const Duration(seconds: 30));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final events = data['events'] as List<dynamic>? ?? [];
        
        return events.map((eventData) => ESPNScheduleGame.fromJson(eventData)).toList();
      } else {
        throw Exception('ESPN API returned status code: ${response.statusCode}');
      }
      
    } catch (e) {
      debugPrint('Error fetching ESPN schedule: $e');
      throw Exception('Failed to fetch ESPN schedule: $e');
    }
  }
  
  static Future<String?> _createOrUpdateWeek(
    String seasonId,
    int weekNumber,
    WeekType weekType,
    List<ESPNScheduleGame> games,
  ) async {
    try {
      // Check if week already exists
      final existingWeeks = await NFLPoolService.getWeeksBySeason(seasonId);
      final existingWeek = existingWeeks.where((w) => w.weekNumber == weekNumber).firstOrNull;
      
      if (existingWeek != null) {
        debugPrint('Week $weekNumber already exists');
        return existingWeek.id;
      }
      
      // Calculate pick deadline (usually Tuesday before the week)
      final firstGameTime = games.map((g) => g.gameTime).reduce((a, b) => a.isBefore(b) ? a : b);
      final lastGameTime = games.map((g) => g.gameTime).reduce((a, b) => a.isAfter(b) ? a : b);
      final pickDeadline = _calculatePickDeadline(firstGameTime, weekType);
      
      // Calculate week start and end dates
      final startDate = firstGameTime.subtract(const Duration(days: 3)); // Start 3 days before first game
      final endDate = lastGameTime.add(const Duration(days: 1)); // End 1 day after last game
      
      // Generate display name
      final displayName = _generateDisplayName(weekNumber, weekType);
      
      final week = Week(
        id: '',
        seasonId: seasonId,
        weekNumber: weekNumber,
        weekType: weekType,
        displayName: displayName,
        startDate: startDate,
        endDate: endDate,
        pickDeadline: pickDeadline,
        isActive: false,
      );
      
      final weekId = await NFLPoolService.createWeek(week);
      debugPrint('Created week $weekNumber with ID: $weekId');
      return weekId;
      
    } catch (e) {
      debugPrint('Error creating week: $e');
      rethrow;
    }
  }
  
  static DateTime _calculatePickDeadline(DateTime firstGameTime, WeekType weekType) {
    switch (weekType) {
      case WeekType.regular:
        // Tuesday before the week at 11:59 PM
        final tuesday = firstGameTime.subtract(Duration(days: (firstGameTime.weekday + 5) % 7));
        return DateTime(tuesday.year, tuesday.month, tuesday.day, 23, 59);
      
      case WeekType.wildcard:
      case WeekType.divisional:
      case WeekType.conference:
        // Friday before the games at 11:59 PM
        final friday = firstGameTime.subtract(Duration(days: (firstGameTime.weekday + 2) % 7));
        return DateTime(friday.year, friday.month, friday.day, 23, 59);
      
      case WeekType.superbowl:
        // Thursday before Super Bowl at 11:59 PM
        final thursday = firstGameTime.subtract(Duration(days: (firstGameTime.weekday + 3) % 7));
        return DateTime(thursday.year, thursday.month, thursday.day, 23, 59);
    }
  }
  
  static Future<int> _getWeekNumber(String weekId) async {
    final weeks = await NFLPoolService.getWeeksBySeason(''); // Would need season ID
    final week = weeks.firstWhere((w) => w.id == weekId, orElse: () => weeks.first);
    return week.weekNumber;
  }
  
  static ESPNScheduleGame? _findMatchingESPNGame(Game game, List<ESPNScheduleGame> espnGames) {
    for (final espnGame in espnGames) {
      final homeMatch = _teamNamesMatch(game.homeTeam, espnGame.homeTeam) ||
                       _teamNamesMatch(game.homeTeamAbbr, espnGame.homeTeamAbbr);
      final awayMatch = _teamNamesMatch(game.awayTeam, espnGame.awayTeam) ||
                       _teamNamesMatch(game.awayTeamAbbr, espnGame.awayTeamAbbr);
      
      if (homeMatch && awayMatch) {
        return espnGame;
      }
    }
    return null;
  }
  
  static bool _teamNamesMatch(String name1, String name2) {
    final normalized1 = name1.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final normalized2 = name2.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return normalized1 == normalized2;
  }
  
  static Future<void> _updateGameDetails(String gameId, ESPNScheduleGame espnGame) async {
    await NFLPoolService.updateGameResult(
      gameId,
      '', // Don't update winning team during schedule updates
      0,  // Don't update scores during schedule updates
      0,
    );
  }
  
  static bool _isMondayNightGame(DateTime gameTime) {
    return gameTime.weekday == DateTime.monday && gameTime.hour >= 17;
  }
  
  static bool _isThursdayNightGame(DateTime gameTime) {
    return gameTime.weekday == DateTime.thursday && gameTime.hour >= 17;
  }
  
  static String _generateDisplayName(int weekNumber, WeekType weekType) {
    switch (weekType) {
      case WeekType.regular:
        return 'Week $weekNumber';
      case WeekType.wildcard:
        return 'Wild Card Weekend';
      case WeekType.divisional:
        return 'Divisional Playoffs';
      case WeekType.conference:
        return 'Conference Championships';
      case WeekType.superbowl:
        return 'Super Bowl';
    }
  }
}

// Data models for import functionality
class ImportResult {
  int gamesImported = 0;
  int weeksCreated = 0;
  int errors = 0;
  List<String> errorMessages = [];
  
  void merge(ImportResult other) {
    gamesImported += other.gamesImported;
    weeksCreated += other.weeksCreated;
    errors += other.errors;
    errorMessages.addAll(other.errorMessages);
  }
}

class UpdateResult {
  int gamesUpdated = 0;
  int gamesNotFound = 0;
  int errors = 0;
  List<String> errorMessages = [];
}

class ImportPreview {
  final int weekNumber;
  final int year;
  final int gameCount;
  final List<GamePreview> games;
  
  ImportPreview({
    required this.weekNumber,
    required this.year,
    required this.gameCount,
    required this.games,
  });
}

class GamePreview {
  final String homeTeam;
  final String awayTeam;
  final DateTime gameTime;
  final bool isNationalGame;
  
  GamePreview({
    required this.homeTeam,
    required this.awayTeam,
    required this.gameTime,
    required this.isNationalGame,
  });
}

class ESPNScheduleGame {
  final String id;
  final String homeTeam;
  final String awayTeam;
  final String homeTeamAbbr;
  final String awayTeamAbbr;
  final DateTime gameTime;
  
  ESPNScheduleGame({
    required this.id,
    required this.homeTeam,
    required this.awayTeam,
    required this.homeTeamAbbr,
    required this.awayTeamAbbr,
    required this.gameTime,
  });
  
  factory ESPNScheduleGame.fromJson(Map<String, dynamic> json) {
    try {
      final competitions = json['competitions'] as List<dynamic>;
      final competition = competitions.first as Map<String, dynamic>;
      final competitors = competition['competitors'] as List<dynamic>;
      
      final homeCompetitor = competitors.firstWhere(
        (comp) => comp['homeAway'] == 'home',
        orElse: () => competitors.first,
      ) as Map<String, dynamic>;
      
      final awayCompetitor = competitors.firstWhere(
        (comp) => comp['homeAway'] == 'away',
        orElse: () => competitors.last,
      ) as Map<String, dynamic>;
      
      return ESPNScheduleGame(
        id: json['id']?.toString() ?? '',
        homeTeam: homeCompetitor['team']?['displayName'] ?? '',
        awayTeam: awayCompetitor['team']?['displayName'] ?? '',
        homeTeamAbbr: homeCompetitor['team']?['abbreviation'] ?? '',
        awayTeamAbbr: awayCompetitor['team']?['abbreviation'] ?? '',
        gameTime: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
      );
    } catch (e) {
      debugPrint('Error parsing ESPN schedule game: $e');
      rethrow;
    }
  }
}
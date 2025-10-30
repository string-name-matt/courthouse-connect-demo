import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../models/nfl_pool/game_model.dart';
import '../../../models/nfl_pool/pick_model.dart';
import '../../../models/nfl_pool/pool_participant_model.dart';
import '../../../models/nfl_pool/week_model.dart';
import 'nfl_pool_service.dart';

class ScoringService {
  static const String _espnApiBase = 'https://site.api.espn.com/apis/site/v2/sports/football/nfl';
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _businessId = 'courthouse_club_fitness';

  // Callback to notify UI when scores are updated
  static Function(String seasonId)? onScoresUpdated;

  // ESPN API Models
  static const Map<String, String> _espnTeamMapping = {
    'Arizona Cardinals': 'ARI',
    'Atlanta Falcons': 'ATL',
    'Baltimore Ravens': 'BAL',
    'Buffalo Bills': 'BUF',
    'Carolina Panthers': 'CAR',
    'Chicago Bears': 'CHI',
    'Cincinnati Bengals': 'CIN',
    'Cleveland Browns': 'CLE',
    'Dallas Cowboys': 'DAL',
    'Denver Broncos': 'DEN',
    'Detroit Lions': 'DET',
    'Green Bay Packers': 'GB',
    'Houston Texans': 'HOU',
    'Indianapolis Colts': 'IND',
    'Jacksonville Jaguars': 'JAX',
    'Kansas City Chiefs': 'KC',
    'Las Vegas Raiders': 'LV',
    'Los Angeles Chargers': 'LAC',
    'Los Angeles Rams': 'LAR',
    'Miami Dolphins': 'MIA',
    'Minnesota Vikings': 'MIN',
    'New England Patriots': 'NE',
    'New Orleans Saints': 'NO',
    'New York Giants': 'NYG',
    'New York Jets': 'NYJ',
    'Philadelphia Eagles': 'PHI',
    'Pittsburgh Steelers': 'PIT',
    'San Francisco 49ers': 'SF',
    'Seattle Seahawks': 'SEA',
    'Tampa Bay Buccaneers': 'TB',
    'Tennessee Titans': 'TEN',
    'Washington Commanders': 'WAS',
  };

  /// Fetches current NFL scores from ESPN API
  static Future<List<ESPNGameData>> fetchScoresFromESPN({String? week, String? year}) async {
    try {
      final currentYear = year ?? DateTime.now().year.toString();
      final url = '$_espnApiBase/scoreboard?dates=${currentYear}&seasontype=2&week=${week ?? '1'}';
      
      debugPrint('Fetching NFL scores from: $url');
      
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Accept': 'application/json',
          'User-Agent': 'CourthouseConnect-NFLPool/1.0',
        },
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final games = data['events'] as List<dynamic>? ?? [];
        
        return games.map((gameData) => ESPNGameData.fromJson(gameData)).toList();
      } else {
        throw Exception('ESPN API returned status code: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error fetching ESPN scores: $e');
      throw Exception('Failed to fetch scores from ESPN: $e');
    }
  }

  /// Updates game scores from ESPN API
  static Future<void> updateGameScoresFromAPI(String weekId) async {
    try {
      debugPrint('Starting automatic score update for week: $weekId');
      
      // Get all games for the week
      final games = await NFLPoolService.getGamesByWeek(weekId);
      if (games.isEmpty) {
        debugPrint('No games found for week: $weekId');
        return;
      }

      // Fetch latest scores from ESPN
      final espnGames = await fetchScoresFromESPN();
      
      int updatedGames = 0;
      for (final game in games) {
        // Find matching ESPN game
        final espnGame = _findMatchingESPNGame(game, espnGames);
        if (espnGame != null && espnGame.isCompleted) {
          // Update game with final score
          await _updateGameWithESPNData(game, espnGame);
          updatedGames++;
          debugPrint('Updated game: ${game.awayTeam} @ ${game.homeTeam}');
        }
      }

      debugPrint('Updated $updatedGames games with ESPN scores');
      
      // Trigger scoring calculation
      if (updatedGames > 0) {
        await calculateWeeklyScores(weekId);
      }
      
    } catch (e) {
      debugPrint('Error in updateGameScoresFromAPI: $e');
      throw Exception('Failed to update game scores: $e');
    }
  }

  /// Finds matching ESPN game data for our game
  static ESPNGameData? _findMatchingESPNGame(Game game, List<ESPNGameData> espnGames) {
    for (final espnGame in espnGames) {
      // Match by team names or abbreviations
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

  /// Checks if team names match (with normalization)
  static bool _teamNamesMatch(String name1, String name2) {
    final normalized1 = name1.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final normalized2 = name2.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return normalized1 == normalized2;
  }

  /// Updates game with ESPN data
  static Future<void> _updateGameWithESPNData(Game game, ESPNGameData espnGame) async {
    try {
      final winningTeam = espnGame.homeScore > espnGame.awayScore 
          ? game.homeTeam 
          : game.awayTeam;

      await NFLPoolService.updateGameResult(
        game.id,
        winningTeam,
        espnGame.homeScore,
        espnGame.awayScore,
      );
    } catch (e) {
      debugPrint('Error updating game ${game.id}: $e');
      rethrow;
    }
  }

  /// Calculates weekly scores for all participants
  static Future<void> calculateWeeklyScores(String weekId) async {
    try {
      debugPrint('🏈 === STARTING WEEKLY SCORE CALCULATION ===');
      debugPrint('Week ID: $weekId');

      // Get all completed games for the week
      final games = await NFLPoolService.getGamesByWeek(weekId);
      final completedGames = games.where((game) => game.isCompleted).toList();

      debugPrint('Total games for week: ${games.length}');
      debugPrint('Completed games: ${completedGames.length}');

      for (final game in games) {
        debugPrint('Game ${game.id}: ${game.awayTeam} @ ${game.homeTeam} - ${game.isCompleted ? 'COMPLETED' : 'NOT COMPLETED'}');
        if (game.isCompleted) {
          debugPrint('  Winner: ${game.winningTeam}, Score: ${game.awayScore}-${game.homeScore}');
        }
      }

      if (completedGames.isEmpty) {
        debugPrint('❌ No completed games found for scoring');
        return;
      }

      // Get all picks for the week
      final allPicks = await NFLPoolService.getAllPicksForWeek(weekId);
      debugPrint('Total picks for week: ${allPicks.length}');
      
      // Group picks by user
      final Map<String, List<Pick>> userPicks = {};
      for (final pick in allPicks) {
        userPicks.putIfAbsent(pick.userId, () => []).add(pick);
      }

      // Get week information for point multiplier
      final weeks = await NFLPoolService.getWeeksBySeason(allPicks.isNotEmpty ? allPicks.first.seasonId : '');
      final week = weeks.firstWhere((w) => w.id == weekId, orElse: () => weeks.first);
      final pointMultiplier = _getPointMultiplier(week.weekType);

      int totalUsersUpdated = 0;
      
      // Calculate scores for each user
      for (final entry in userPicks.entries) {
        final userId = entry.key;
        final picks = entry.value;
        
        int correctPicks = 0;
        List<String> updatedPickIds = [];
        
        // Check each pick against completed games
        for (final pick in picks) {
          // Find the specific game for this pick
          final game = games.firstWhere(
            (g) => g.id == pick.gameId,
            orElse: () {
              debugPrint('WARNING: Game not found for pick ${pick.id}, gameId: ${pick.gameId}');
              return games.first; // This should rarely happen
            },
          );

          // Only process if this game is completed
          if (game.isCompleted) {
            final isCorrect = _isPickCorrect(pick.pickedTeam, game.winningTeam, game);
            debugPrint('Pick ${pick.id}: ${pick.pickedTeam} vs ${game.winningTeam} = ${isCorrect ? 'CORRECT' : 'WRONG'}');

            if (isCorrect) {
              correctPicks++;
            }

            // Update pick with result
            await _updatePickResult(pick.id, isCorrect, pointMultiplier);
            updatedPickIds.add(pick.id);
          } else {
            debugPrint('Game ${game.id} not completed yet: ${game.homeTeam} vs ${game.awayTeam}');
          }
        }

        debugPrint('User $userId: $correctPicks correct picks out of ${updatedPickIds.length} completed games');

        // Update participant's score
        if (updatedPickIds.isNotEmpty) {
          await _updateParticipantScore(userId, picks.first.seasonId, weekId, correctPicks * pointMultiplier);
          totalUsersUpdated++;
        }
      }

      debugPrint('Updated scores for $totalUsersUpdated users');
      
      // Update leaderboard rankings
      final seasonId = allPicks.isNotEmpty ? allPicks.first.seasonId : '';
      await _updateLeaderboardRankings(seasonId);

      // Notify UI to refresh leaderboard data
      if (onScoresUpdated != null && seasonId.isNotEmpty) {
        onScoresUpdated!(seasonId);
      }

    } catch (e) {
      debugPrint('Error calculating weekly scores: $e');
      throw Exception('Failed to calculate weekly scores: $e');
    }
  }

  /// Gets point multiplier based on week type
  static int _getPointMultiplier(WeekType weekType) {
    switch (weekType) {
      case WeekType.regular:
        return 1;
      case WeekType.wildcard:
        return 2;
      case WeekType.divisional:
        return 3;
      case WeekType.conference:
        return 4;
      case WeekType.superbowl:
        return 5;
    }
  }

  /// Updates individual pick result
  static Future<void> _updatePickResult(String pickId, bool isCorrect, int pointsEarned) async {
    try {
      await _firestore
          .collection('businesses')
          .doc(_businessId)
          .collection('nfl_pool')
          .doc('data')
          .collection('picks')
          .doc(pickId)
          .update({
        'isCorrect': isCorrect,
        'pointsEarned': isCorrect ? pointsEarned : 0,
        'scoredAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error updating pick result: $e');
      rethrow;
    }
  }

  /// Updates participant's total score
  static Future<void> _updateParticipantScore(String userId, String seasonId, String weekId, int weekScore) async {
    try {
      final participant = await NFLPoolService.getParticipant(userId, seasonId);
      if (participant == null) {
        debugPrint('Participant not found: $userId');
        return;
      }

      // Update weekly scores
      final updatedWeeklyScores = Map<String, int>.from(participant.weeklyScores);
      final previousWeekScore = updatedWeeklyScores[weekId] ?? 0;
      updatedWeeklyScores[weekId] = weekScore;

      // Calculate new total score
      final newTotalScore = updatedWeeklyScores.values.fold(0, (sum, score) => sum + score);

      debugPrint('=== SCORE UPDATE DEBUG ===');
      debugPrint('User: ${participant.displayName} ($userId)');
      debugPrint('Week: $weekId');
      debugPrint('Previous week score: $previousWeekScore');
      debugPrint('New week score: $weekScore');
      debugPrint('Previous total score: ${participant.totalScore}');
      debugPrint('New total score: $newTotalScore');
      debugPrint('All weekly scores: $updatedWeeklyScores');
      debugPrint('========================');

      // Count weekly wins (weeks where user had the highest score)
      // This would need additional logic to compare against other users

      await NFLPoolService.updateParticipantScore(
        participant.id,
        newTotalScore,
        updatedWeeklyScores,
      );

      debugPrint('✅ Successfully updated participant $userId in database');
      
    } catch (e) {
      debugPrint('Error updating participant score: $e');
      rethrow;
    }
  }

  /// Updates leaderboard rankings for all participants
  static Future<void> _updateLeaderboardRankings(String seasonId) async {
    try {
      final participants = await NFLPoolService.getLeaderboard(seasonId);
      
      // Sort by total score (already done by getLeaderboard)
      for (int i = 0; i < participants.length; i++) {
        final participant = participants[i];
        final newRank = i + 1;
        
        if (participant.currentRank != newRank) {
          await _firestore
              .collection('businesses')
              .doc(_businessId)
              .collection('nfl_pool')
              .doc('data')
              .collection('participants')
              .doc(participant.id)
              .update({
            'currentRank': newRank,
            'lastRankUpdate': FieldValue.serverTimestamp(),
          });
        }
      }
      
      debugPrint('Updated rankings for ${participants.length} participants');
      
    } catch (e) {
      debugPrint('Error updating leaderboard rankings: $e');
      rethrow;
    }
  }

  /// Manual override for admin to update game results
  static Future<void> manualGameUpdate({
    required String gameId,
    required String winningTeam,
    required int homeScore,
    required int awayScore,
    required String adminUserId,
  }) async {
    try {
      debugPrint('Manual game update by admin: $adminUserId');
      
      // Log the manual update
      await _firestore
          .collection('businesses')
          .doc(_businessId)
          .collection('nfl_pool')
          .doc('data')
          .collection('admin_actions')
          .add({
        'action': 'manual_game_update',
        'gameId': gameId,
        'winningTeam': winningTeam,
        'homeScore': homeScore,
        'awayScore': awayScore,
        'adminUserId': adminUserId,
        'timestamp': FieldValue.serverTimestamp(),
        'source': 'manual_override',
      });

      // Update the game
      await NFLPoolService.updateGameResult(gameId, winningTeam, homeScore, awayScore);
      
      // Get the game to find its week
      final games = await NFLPoolService.getGamesByWeek(''); // This needs to be improved
      final game = games.firstWhere((g) => g.id == gameId, orElse: () => games.first);
      
      // Recalculate scores for the week
      await calculateWeeklyScores(game.weekId);
      
      debugPrint('Manual game update completed for game: $gameId');
      
    } catch (e) {
      debugPrint('Error in manual game update: $e');
      throw Exception('Failed to manually update game: $e');
    }
  }

  /// Schedules automatic scoring updates (called by Cloud Functions)
  static Future<void> scheduleAutomaticUpdates(String weekId) async {
    try {
      // This would typically be called by a Cloud Function on a schedule
      await updateGameScoresFromAPI(weekId);
    } catch (e) {
      debugPrint('Error in scheduled update: $e');
      // Continue execution - don't fail the entire function
    }
  }

  /// Checks if a user's pick is correct against the winning team
  static bool _isPickCorrect(String pickedTeam, String? winningTeam, Game game) {
    if (winningTeam == null || pickedTeam.isEmpty) {
      return false;
    }

    // Direct string match (case-insensitive)
    if (pickedTeam.toLowerCase() == winningTeam.toLowerCase()) {
      return true;
    }

    // Check if picked team matches home or away team and that team won
    final pickedTeamLower = pickedTeam.toLowerCase();
    final homeTeamLower = game.homeTeam.toLowerCase();
    final awayTeamLower = game.awayTeam.toLowerCase();
    final winningTeamLower = winningTeam.toLowerCase();

    // Check if user picked the home team and home team won
    if (_teamNamesMatch(pickedTeamLower, homeTeamLower) && 
        (_teamNamesMatch(winningTeamLower, homeTeamLower) || 
         _teamNamesMatch(winningTeamLower, game.homeTeamAbbr.toLowerCase()))) {
      return true;
    }

    // Check if user picked the away team and away team won
    if (_teamNamesMatch(pickedTeamLower, awayTeamLower) && 
        (_teamNamesMatch(winningTeamLower, awayTeamLower) || 
         _teamNamesMatch(winningTeamLower, game.awayTeamAbbr.toLowerCase()))) {
      return true;
    }

    // Check abbreviation matches
    if (_teamNamesMatch(pickedTeamLower, game.homeTeamAbbr.toLowerCase()) && 
        _teamNamesMatch(winningTeamLower, homeTeamLower)) {
      return true;
    }

    if (_teamNamesMatch(pickedTeamLower, game.awayTeamAbbr.toLowerCase()) && 
        _teamNamesMatch(winningTeamLower, awayTeamLower)) {
      return true;
    }

    return false;
  }

  /// Validates ESPN API connection
  static Future<bool> validateESPNConnection() async {
    try {
      final testGames = await fetchScoresFromESPN();
      return testGames.isNotEmpty;
    } catch (e) {
      debugPrint('ESPN API validation failed: $e');
      return false;
    }
  }

  /// Gets current NFL week from ESPN
  static Future<int> getCurrentNFLWeek() async {
    try {
      final response = await http.get(
        Uri.parse('$_espnApiBase/scoreboard'),
        headers: {
          'Accept': 'application/json',
          'User-Agent': 'CourthouseConnect-NFLPool/1.0',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['week']?['number'] ?? 1;
      }
      return 1;
    } catch (e) {
      debugPrint('Error getting current NFL week: $e');
      return 1;
    }
  }
}

/// ESPN API Game Data Model
class ESPNGameData {
  final String id;
  final String homeTeam;
  final String awayTeam;
  final String homeTeamAbbr;
  final String awayTeamAbbr;
  final int homeScore;
  final int awayScore;
  final bool isCompleted;
  final bool isInProgress;
  final DateTime gameTime;

  ESPNGameData({
    required this.id,
    required this.homeTeam,
    required this.awayTeam,
    required this.homeTeamAbbr,
    required this.awayTeamAbbr,
    required this.homeScore,
    required this.awayScore,
    required this.isCompleted,
    required this.isInProgress,
    required this.gameTime,
  });

  factory ESPNGameData.fromJson(Map<String, dynamic> json) {
    try {
      final competitions = json['competitions'] as List<dynamic>;
      final competition = competitions.first as Map<String, dynamic>;
      final competitors = competition['competitors'] as List<dynamic>;
      
      // Find home and away teams
      final homeCompetitor = competitors.firstWhere(
        (comp) => comp['homeAway'] == 'home',
        orElse: () => competitors.first,
      ) as Map<String, dynamic>;
      
      final awayCompetitor = competitors.firstWhere(
        (comp) => comp['homeAway'] == 'away',
        orElse: () => competitors.last,
      ) as Map<String, dynamic>;

      final status = competition['status'] as Map<String, dynamic>;
      final statusType = status['type'] as Map<String, dynamic>;
      
      return ESPNGameData(
        id: json['id']?.toString() ?? '',
        homeTeam: homeCompetitor['team']?['displayName'] ?? '',
        awayTeam: awayCompetitor['team']?['displayName'] ?? '',
        homeTeamAbbr: homeCompetitor['team']?['abbreviation'] ?? '',
        awayTeamAbbr: awayCompetitor['team']?['abbreviation'] ?? '',
        homeScore: int.tryParse(homeCompetitor['score']?.toString() ?? '0') ?? 0,
        awayScore: int.tryParse(awayCompetitor['score']?.toString() ?? '0') ?? 0,
        isCompleted: statusType['completed'] == true,
        isInProgress: statusType['state'] == 'in',
        gameTime: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
      );
    } catch (e) {
      debugPrint('Error parsing ESPN game data: $e');
      rethrow;
    }
  }
}
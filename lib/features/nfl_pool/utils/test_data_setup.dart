import '../services/nfl_pool_service.dart';
import '../../../models/nfl_pool/season_model.dart';
import '../../../models/nfl_pool/week_model.dart';
import '../../../models/nfl_pool/game_model.dart';
import 'sample_data.dart';

class TestDataSetup {
  static Future<void> setupSampleData() async {
    try {
      print('Setting up NFL Pool sample data...');

      final season = NFLPoolSampleData.getSampleSeason();
      final seasonId = await NFLPoolService.createSeason(season);
      print('Created season: $seasonId');

      final week = NFLPoolSampleData.getSampleWeek(seasonId);
      final weekId = await NFLPoolService.createWeek(week);
      print('Created week: $weekId');

      final games = NFLPoolSampleData.getSampleGames(weekId, seasonId);
      for (final game in games) {
        final gameWithIds = Game(
          id: game.id,
          weekId: weekId,
          seasonId: seasonId,
          homeTeam: game.homeTeam,
          awayTeam: game.awayTeam,
          homeTeamAbbr: game.homeTeamAbbr,
          awayTeamAbbr: game.awayTeamAbbr,
          gameTime: game.gameTime,
          status: game.status,
          homeScore: game.homeScore,
          awayScore: game.awayScore,
          winningTeam: game.winningTeam,
          isMondayNightGame: game.isMondayNightGame,
          isThursdayNightGame: game.isThursdayNightGame,
        );
        
        final gameId = await NFLPoolService.createGame(gameWithIds);
        print('Created game: ${game.awayTeam} @ ${game.homeTeam} (ID: $gameId)');
      }

      print('Sample data setup complete!');
    } catch (e) {
      print('Error setting up sample data: $e');
      rethrow;
    }
  }

  static Future<void> clearAllData() async {
    try {
      print('Clearing all NFL Pool data...');
      print('Note: This would require admin privileges and direct Firestore access');
      print('For testing, you may want to manually delete the collections in Firestore console');
    } catch (e) {
      print('Error clearing data: $e');
      rethrow;
    }
  }
}
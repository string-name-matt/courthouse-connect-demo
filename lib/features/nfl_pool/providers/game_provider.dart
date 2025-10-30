import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../common/firebase_providers.dart';
import '../../../models/nfl_pool/game_model.dart';
import '../services/nfl_pool_service.dart';

final gameRepositoryProvider = Provider<GameRepository>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return GameRepository(firestore: firestore);
});

final gamesByWeekProvider = FutureProvider.family<List<Game>, String>((ref, weekId) async {
  if (weekId.isEmpty) return [];
  try {
    return await NFLPoolService.getGamesByWeek(weekId);
  } catch (e) {
    throw Exception('Failed to load games: $e');
  }
});

final gameLoadingStateProvider = StateProvider<bool>((ref) => false);

class GameRepository {
  final firestore;

  GameRepository({required this.firestore});

  Future<String> createGame(Game game) async {
    try {
      return await NFLPoolService.createGame(game);
    } catch (e) {
      throw Exception('Failed to create game: $e');
    }
  }

  Future<List<Game>> getGamesByWeek(String weekId) async {
    try {
      return await NFLPoolService.getGamesByWeek(weekId);
    } catch (e) {
      throw Exception('Failed to get games: $e');
    }
  }

  Future<void> updateGameResult(String gameId, String winningTeam, int homeScore, int awayScore) async {
    try {
      await NFLPoolService.updateGameResult(gameId, winningTeam, homeScore, awayScore);
    } catch (e) {
      throw Exception('Failed to update game result: $e');
    }
  }
}
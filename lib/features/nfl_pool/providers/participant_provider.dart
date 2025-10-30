import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../common/firebase_providers.dart';
import '../../../models/nfl_pool/pool_participant_model.dart';
import '../services/nfl_pool_service.dart';

final participantRepositoryProvider = Provider<ParticipantRepository>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return ParticipantRepository(firestore: firestore);
});

final currentParticipantProvider = FutureProvider.family<PoolParticipant?, UserSeasonParticipant>((ref, params) async {
  if (params.userId.isEmpty || params.seasonId.isEmpty) return null;
  try {
    return await NFLPoolService.getParticipant(params.userId, params.seasonId);
  } catch (e) {
    print('Current Participant Error: $e');
    throw Exception('Failed to load participant: $e');
  }
});

final leaderboardProvider = FutureProvider.family<List<PoolParticipant>, String>((ref, seasonId) async {
  if (seasonId.isEmpty) return [];
  try {
    return await NFLPoolService.getLeaderboard(seasonId);
  } catch (e) {
    print('Leaderboard Provider Error: $e');
    throw Exception('Failed to load leaderboard: $e');
  }
});

// Helper provider to invalidate leaderboard when scores are updated
final leaderboardRefreshProvider = StateProvider<int>((ref) => 0);

// Method to refresh leaderboard data
void refreshLeaderboard(WidgetRef ref, String seasonId) {
  ref.invalidate(leaderboardProvider(seasonId));
  ref.read(leaderboardRefreshProvider.notifier).update((state) => state + 1);
}

final joinPoolStateProvider = StateProvider<AsyncValue<String?>>((ref) => const AsyncValue.data(null));

class UserSeasonParticipant {
  final String userId;
  final String seasonId;

  UserSeasonParticipant({required this.userId, required this.seasonId});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserSeasonParticipant &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          seasonId == other.seasonId;

  @override
  int get hashCode => userId.hashCode ^ seasonId.hashCode;
}

class ParticipantRepository {
  final firestore;

  ParticipantRepository({required this.firestore});

  Future<String> joinPool(PoolParticipant participant) async {
    try {
      return await NFLPoolService.joinPool(participant);
    } catch (e) {
      print('Join Pool Error: $e');
      throw Exception('Failed to join pool: $e');
    }
  }

  Future<PoolParticipant?> getParticipant(String userId, String seasonId) async {
    try {
      return await NFLPoolService.getParticipant(userId, seasonId);
    } catch (e) {
      print('Get Participant Error: $e');
      throw Exception('Failed to get participant: $e');
    }
  }

  Future<List<PoolParticipant>> getLeaderboard(String seasonId) async {
    try {
      return await NFLPoolService.getLeaderboard(seasonId);
    } catch (e) {
      print('Repository Leaderboard Error: $e');
      throw Exception('Failed to get leaderboard: $e');
    }
  }

  Future<void> updateParticipantScore(String participantId, int totalScore, Map<String, int> weeklyScores) async {
    try {
      await NFLPoolService.updateParticipantScore(participantId, totalScore, weeklyScores);
    } catch (e) {
      print('Update Participant Score Error: $e');
      throw Exception('Failed to update participant score: $e');
    }
  }
}
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../common/firebase_providers.dart';
import '../../../models/nfl_pool/pick_model.dart';
import '../services/nfl_pool_service.dart';

final pickRepositoryProvider = Provider<PickRepository>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return PickRepository(firestore: firestore);
});

final userPicksProvider = FutureProvider.family<List<Pick>, UserWeekPicks>((ref, params) async {
  if (params.userId.isEmpty || params.weekId.isEmpty) return [];
  try {
    return await NFLPoolService.getUserPicksForWeek(params.userId, params.weekId);
  } catch (e) {
    throw Exception('Failed to load user picks: $e');
  }
});

final allPicksForWeekProvider = FutureProvider.family<List<Pick>, String>((ref, weekId) async {
  if (weekId.isEmpty) return [];
  try {
    return await NFLPoolService.getAllPicksForWeek(weekId);
  } catch (e) {
    throw Exception('Failed to load picks: $e');
  }
});

final currentUserPicksProvider = StateProvider<Map<String, Pick>>((ref) => {});
final pickSubmissionStateProvider = StateProvider<AsyncValue<void>>((ref) => const AsyncValue.data(null));

class UserWeekPicks {
  final String userId;
  final String weekId;

  UserWeekPicks({required this.userId, required this.weekId});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserWeekPicks &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          weekId == other.weekId;

  @override
  int get hashCode => userId.hashCode ^ weekId.hashCode;
}

class PickRepository {
  final firestore;

  PickRepository({required this.firestore});

  Future<String> submitPick(Pick pick) async {
    try {
      return await NFLPoolService.submitPick(pick);
    } catch (e) {
      throw Exception('Failed to submit pick: $e');
    }
  }

  Future<List<Pick>> getUserPicksForWeek(String userId, String weekId) async {
    try {
      return await NFLPoolService.getUserPicksForWeek(userId, weekId);
    } catch (e) {
      throw Exception('Failed to get user picks: $e');
    }
  }

  Future<List<Pick>> getAllPicksForWeek(String weekId) async {
    try {
      return await NFLPoolService.getAllPicksForWeek(weekId);
    } catch (e) {
      throw Exception('Failed to get all picks: $e');
    }
  }
}
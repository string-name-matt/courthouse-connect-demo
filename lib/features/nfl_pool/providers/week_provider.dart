import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../common/firebase_providers.dart';
import '../../../models/nfl_pool/week_model.dart';
import '../services/nfl_pool_service.dart';

final weekRepositoryProvider = Provider<WeekRepository>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return WeekRepository(firestore: firestore);
});

final weeksBySeasonProvider = FutureProvider.family<List<Week>, String>((ref, seasonId) async {
  try {
    return await NFLPoolService.getWeeksBySeason(seasonId);
  } catch (e) {
    throw Exception('Failed to load weeks: $e');
  }
});

final currentWeekProvider = FutureProvider.family<Week?, String>((ref, seasonId) async {
  try {
    return await NFLPoolService.getCurrentWeek(seasonId);
  } catch (e) {
    throw Exception('Failed to load current week: $e');
  }
});

final selectedWeekProvider = StateProvider<Week?>((ref) => null);

class WeekRepository {
  final firestore;

  WeekRepository({required this.firestore});

  Future<String> createWeek(Week week) async {
    try {
      return await NFLPoolService.createWeek(week);
    } catch (e) {
      throw Exception('Failed to create week: $e');
    }
  }

  Future<List<Week>> getWeeksBySeason(String seasonId) async {
    try {
      return await NFLPoolService.getWeeksBySeason(seasonId);
    } catch (e) {
      throw Exception('Failed to get weeks: $e');
    }
  }

  Future<Week?> getCurrentWeek(String seasonId) async {
    try {
      return await NFLPoolService.getCurrentWeek(seasonId);
    } catch (e) {
      throw Exception('Failed to get current week: $e');
    }
  }
}
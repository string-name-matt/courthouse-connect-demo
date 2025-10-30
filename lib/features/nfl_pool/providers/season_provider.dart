import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../common/firebase_providers.dart';
import '../../../models/nfl_pool/season_model.dart';
import '../services/nfl_pool_service.dart';

final seasonRepositoryProvider = Provider<SeasonRepository>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return SeasonRepository(firestore: firestore);
});

final activeSeasonProvider = FutureProvider<Season?>((ref) async {
  try {
    return await NFLPoolService.getActiveSeason();
  } catch (e) {
    // If there's no season or the collection doesn't exist, return null
    // This allows the UI to show the "no season" state instead of error state
    return null;
  }
});

final allSeasonsProvider = FutureProvider<List<Season>>((ref) async {
  try {
    return await NFLPoolService.getAllSeasons();
  } catch (e) {
    throw Exception('Failed to load seasons: $e');
  }
});

final selectedSeasonProvider = StateProvider<Season?>((ref) => null);

class SeasonRepository {
  final firestore;

  SeasonRepository({required this.firestore});

  Future<String> createSeason(Season season) async {
    try {
      return await NFLPoolService.createSeason(season);
    } catch (e) {
      throw Exception('Failed to create season: $e');
    }
  }

  Future<void> updateSeason(String seasonId, Map<String, dynamic> data) async {
    try {
      await NFLPoolService.updateSeason(seasonId, data);
    } catch (e) {
      throw Exception('Failed to update season: $e');
    }
  }

  Future<Season?> getActiveSeason() async {
    try {
      return await NFLPoolService.getActiveSeason();
    } catch (e) {
      throw Exception('Failed to get active season: $e');
    }
  }
}
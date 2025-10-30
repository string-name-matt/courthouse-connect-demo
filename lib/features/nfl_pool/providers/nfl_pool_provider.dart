import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/nfl_pool/pool_participant_model.dart';
import '../../../models/nfl_pool/season_model.dart';
import '../../../providers/app_user_provider.dart';
import '../services/nfl_pool_service.dart';

// Provider to get the active NFL season
final activeNFLSeasonProvider = FutureProvider<Season?>((ref) async {
  try {
    return await NFLPoolService.getActiveSeason();
  } catch (e) {
    return null;
  }
});

// Provider to check if current user should see NFL Pool (participants OR admins)
final isNFLPoolParticipantProvider = FutureProvider<bool>((ref) async {
  try {
    final appUser = ref.watch(appUserProvider);
    final user = appUser.user;
    if (user == null) return false;

    // Show to admins regardless of participation
    if (appUser.isAdmin) return true;

    // Show to participants
    final activeSeason = await NFLPoolService.getActiveSeason();
    if (activeSeason == null) return false;

    final participant =
        await NFLPoolService.getParticipant(user.id, activeSeason.id);
    return participant != null && participant.isActive;
  } catch (e) {
    return false;
  }
});

// Provider to get current user's NFL Pool participant data
final nflPoolParticipantProvider =
    FutureProvider<PoolParticipant?>((ref) async {
  try {
    final user = ref.watch(appUserProvider).user;
    if (user == null) return null;

    final activeSeason = await NFLPoolService.getActiveSeason();
    if (activeSeason == null) return null;

    return await NFLPoolService.getParticipant(user.id, activeSeason.id);
  } catch (e) {
    return null;
  }
});

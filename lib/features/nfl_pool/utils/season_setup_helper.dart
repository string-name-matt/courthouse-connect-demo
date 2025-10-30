import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/nfl_pool/season_model.dart';
import '../../../models/nfl_pool/pool_participant_model.dart';
import '../services/nfl_pool_service.dart';

class SeasonSetupHelper {
  /// Creates the 2025 NFL season - run this once to get started
  static Future<String> createInitialSeason() async {
    try {
      // Create 2025 NFL Season
      final season = Season(
        id: '',
        year: 2025,
        name: '2025 NFL Season',
        startDate: DateTime(2025, 9, 4), // NFL season typically starts early September
        endDate: DateTime(2026, 2, 9), // Super Bowl is typically in February
        isActive: true,
        playoffWeightings: const {
          'wildcard': 2,
          'divisional': 3,
          'conference': 4,
          'superbowl': 5,
        },
      );

      final seasonId = await NFLPoolService.createSeason(season);
      print('✅ Created season with ID: $seasonId');
      return seasonId;
    } catch (e) {
      print('❌ Error creating season: $e');
      rethrow;
    }
  }

  /// Creates yourself as a participant in the active season
  static Future<void> addInitialParticipant({
    required String seasonId,
    required String userId,
    required String displayName,
    required String email,
  }) async {
    try {
      // Check if you're already a participant
      final existingParticipant = await NFLPoolService.getParticipant(userId, seasonId);
      if (existingParticipant != null) {
        print('✅ You are already a participant');
        return;
      }

      // Add yourself as a participant using the proper service
      final participant = PoolParticipant(
        id: '',
        userId: userId,
        seasonId: seasonId,
        displayName: displayName,
        email: email,
        totalScore: 0,
        weeklyScores: {},
        weeklyWins: 0,
        currentRank: 1,
        isActive: true,
        joinedAt: DateTime.now(),
        lastPickSubmission: null,
      );

      await NFLPoolService.joinPool(participant);

      print('✅ Added you as a participant');
    } catch (e) {
      print('❌ Error adding participant: $e');
      rethrow;
    }
  }

  /// Complete setup - creates season and adds you as participant
  static Future<void> completeInitialSetup({
    required String userId,
    required String displayName,
    required String email,
  }) async {
    try {
      print('🏈 Starting NFL Pool setup...');
      
      // Step 1: Create season
      final seasonId = await createInitialSeason();
      
      // Step 2: Add yourself as participant
      await addInitialParticipant(
        seasonId: seasonId,
        userId: userId,
        displayName: displayName,
        email: email,
      );
      
      print('🎉 NFL Pool setup complete!');
      print('Season ID: $seasonId');
      print('You can now use the admin tools to:');
      print('- Import game schedules from ESPN');
      print('- Add more participants');
      print('- Configure settings');
    } catch (e) {
      print('❌ Setup failed: $e');
      rethrow;
    }
  }
}
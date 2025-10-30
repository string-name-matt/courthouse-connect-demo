import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../models/nfl_pool/pool_participant_model.dart';
import '../../../models/nfl_pool/pick_model.dart';
import '../../../models/nfl_pool/game_model.dart';
import '../../../models/nfl_pool/week_model.dart';
import 'nfl_pool_service.dart';

class PicksTrackingService {
  static const String _businessId = 'courthouse_club_fitness';
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Gets pick submission statistics for a week
  static Future<PickSubmissionStats> getWeekPickStats(String weekId) async {
    try {
      debugPrint('Getting pick stats for week: $weekId');
      
      // Get all games for the week
      final games = await NFLPoolService.getGamesByWeek(weekId);
      if (games.isEmpty) {
        return PickSubmissionStats(
          weekId: weekId,
          totalParticipants: 0,
          participantsWithPicks: 0,
          participantsWithoutPicks: 0,
          totalGames: 0,
          pickableGames: 0,
          participantDetails: [],
        );
      }

      // Get week info to check if picks are still allowed
      final weeks = await NFLPoolService.getWeeksBySeason(games.first.seasonId);
      final week = weeks.firstWhere((w) => w.id == weekId, orElse: () => weeks.first);
      
      // Get all participants for the season
      final participants = await NFLPoolService.getLeaderboard(games.first.seasonId);
      
      // Get all picks for the week
      final allPicks = await NFLPoolService.getAllPicksForWeek(weekId);
      
      // Group picks by user
      final Map<String, List<Pick>> userPicks = {};
      for (final pick in allPicks) {
        userPicks.putIfAbsent(pick.userId, () => []).add(pick);
      }

      // Count pickable games (games that haven't started yet and are scheduled)
      final pickableGames = games.where((game) => game.isPickable).toList();

      // Create participant details
      final participantDetails = <ParticipantPickStatus>[];
      int participantsWithPicks = 0;

      for (final participant in participants) {
        final picks = userPicks[participant.userId] ?? [];
        final hasSubmittedPicks = picks.isNotEmpty;
        final picksCount = picks.length;
        final expectedPicks = pickableGames.isNotEmpty ? pickableGames.length : games.length;
        
        if (hasSubmittedPicks) {
          participantsWithPicks++;
        }

        participantDetails.add(ParticipantPickStatus(
          participantId: participant.id,
          userId: participant.userId,
          displayName: participant.displayName,
          email: participant.email,
          hasSubmittedPicks: hasSubmittedPicks,
          picksSubmitted: picksCount,
          expectedPicks: expectedPicks,
          lastPickSubmission: participant.lastPickSubmission,
          isComplete: picksCount >= expectedPicks,
        ));
      }

      final stats = PickSubmissionStats(
        weekId: weekId,
        totalParticipants: participants.length,
        participantsWithPicks: participantsWithPicks,
        participantsWithoutPicks: participants.length - participantsWithPicks,
        totalGames: games.length,
        pickableGames: pickableGames.length,
        participantDetails: participantDetails,
        pickDeadline: week.pickDeadline,
        isPickingOpen: week.isPickable,
      );

      debugPrint('Pick stats calculated: ${participantsWithPicks}/${participants.length} participants have picks');
      return stats;

    } catch (e) {
      debugPrint('Error getting week pick stats: $e');
      throw Exception('Failed to get pick statistics: $e');
    }
  }

  /// Gets participants who haven't submitted picks yet
  static Future<List<ParticipantPickStatus>> getParticipantsNeedingReminder(String weekId) async {
    try {
      final stats = await getWeekPickStats(weekId);
      
      return stats.participantDetails
          .where((participant) => !participant.hasSubmittedPicks)
          .toList();
          
    } catch (e) {
      debugPrint('Error getting participants needing reminder: $e');
      throw Exception('Failed to get participants needing reminder: $e');
    }
  }

  /// Gets participants with incomplete picks (submitted some but not all)
  static Future<List<ParticipantPickStatus>> getParticipantsWithIncompletePicks(String weekId) async {
    try {
      final stats = await getWeekPickStats(weekId);
      
      return stats.participantDetails
          .where((participant) => 
              participant.hasSubmittedPicks && 
              !participant.isComplete)
          .toList();
          
    } catch (e) {
      debugPrint('Error getting participants with incomplete picks: $e');
      throw Exception('Failed to get participants with incomplete picks: $e');
    }
  }

  /// Logs reminder sent to prevent duplicate reminders
  static Future<void> logReminderSent({
    required String weekId,
    required String participantId,
    required String reminderType,
    required String channel,
  }) async {
    try {
      await _firestore
          .collection('businesses')
          .doc(_businessId)
          .collection('nfl_pool')
          .doc('data')
          .collection('reminder_logs')
          .add({
        'weekId': weekId,
        'participantId': participantId,
        'reminderType': reminderType, // 'missing_picks', 'incomplete_picks', 'deadline_warning'
        'channel': channel, // 'email', 'sms', 'push'
        'sentAt': FieldValue.serverTimestamp(),
        'status': 'sent',
      });
    } catch (e) {
      debugPrint('Error logging reminder: $e');
      // Don't throw - this is just logging
    }
  }

  /// Checks if reminder was already sent to participant for this week
  static Future<bool> wasReminderSent({
    required String weekId,
    required String participantId,
    required String reminderType,
    Duration? within,
  }) async {
    try {
      var query = _firestore
          .collection('businesses')
          .doc(_businessId)
          .collection('nfl_pool')
          .doc('data')
          .collection('reminder_logs')
          .where('weekId', isEqualTo: weekId)
          .where('participantId', isEqualTo: participantId)
          .where('reminderType', isEqualTo: reminderType);

      if (within != null) {
        final cutoff = DateTime.now().subtract(within);
        query = query.where('sentAt', isGreaterThan: Timestamp.fromDate(cutoff));
      }

      final snapshot = await query.limit(1).get();
      return snapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint('Error checking reminder status: $e');
      return false; // Err on the side of sending reminder
    }
  }

  /// Gets reminder statistics for admin dashboard
  static Future<ReminderStats> getReminderStats(String weekId) async {
    try {
      final snapshot = await _firestore
          .collection('businesses')
          .doc(_businessId)
          .collection('nfl_pool')
          .doc('data')
          .collection('reminder_logs')
          .where('weekId', isEqualTo: weekId)
          .get();

      final remindersByType = <String, int>{};
      final remindersByChannel = <String, int>{};
      
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final type = data['reminderType'] as String? ?? 'unknown';
        final channel = data['channel'] as String? ?? 'unknown';
        
        remindersByType[type] = (remindersByType[type] ?? 0) + 1;
        remindersByChannel[channel] = (remindersByChannel[channel] ?? 0) + 1;
      }

      return ReminderStats(
        weekId: weekId,
        totalRemindersSent: snapshot.docs.length,
        remindersByType: remindersByType,
        remindersByChannel: remindersByChannel,
        lastReminderSent: snapshot.docs.isNotEmpty
            ? (snapshot.docs.first.data()['sentAt'] as Timestamp?)?.toDate()
            : null,
      );
    } catch (e) {
      debugPrint('Error getting reminder stats: $e');
      throw Exception('Failed to get reminder statistics: $e');
    }
  }
}

/// Pick submission statistics for a week
class PickSubmissionStats {
  final String weekId;
  final int totalParticipants;
  final int participantsWithPicks;
  final int participantsWithoutPicks;
  final int totalGames;
  final int pickableGames;
  final List<ParticipantPickStatus> participantDetails;
  final DateTime? pickDeadline;
  final bool isPickingOpen;

  PickSubmissionStats({
    required this.weekId,
    required this.totalParticipants,
    required this.participantsWithPicks,
    required this.participantsWithoutPicks,
    required this.totalGames,
    required this.pickableGames,
    required this.participantDetails,
    this.pickDeadline,
    this.isPickingOpen = false,
  });

  double get participationRate => 
      totalParticipants > 0 ? (participantsWithPicks / totalParticipants) : 0.0;

  int get participantsWithIncompletePicks => participantDetails
      .where((p) => p.hasSubmittedPicks && !p.isComplete)
      .length;
}

/// Individual participant's pick status
class ParticipantPickStatus {
  final String participantId;
  final String userId;
  final String displayName;
  final String email;
  final bool hasSubmittedPicks;
  final int picksSubmitted;
  final int expectedPicks;
  final DateTime? lastPickSubmission;
  final bool isComplete;

  ParticipantPickStatus({
    required this.participantId,
    required this.userId,
    required this.displayName,
    required this.email,
    required this.hasSubmittedPicks,
    required this.picksSubmitted,
    required this.expectedPicks,
    this.lastPickSubmission,
    required this.isComplete,
  });

  double get completionRate => 
      expectedPicks > 0 ? (picksSubmitted / expectedPicks) : 0.0;
}

/// Reminder statistics
class ReminderStats {
  final String weekId;
  final int totalRemindersSent;
  final Map<String, int> remindersByType;
  final Map<String, int> remindersByChannel;
  final DateTime? lastReminderSent;

  ReminderStats({
    required this.weekId,
    required this.totalRemindersSent,
    required this.remindersByType,
    required this.remindersByChannel,
    this.lastReminderSent,
  });
}
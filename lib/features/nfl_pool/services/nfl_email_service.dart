import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../../models/nfl_pool/week_model.dart';

/// Service for sending NFL Pool related emails via Cloud Functions
/// All emails are now sent server-side to keep API keys secure
///
/// SECURITY NOTE: This service no longer uses client-side Mailgun API calls.
/// All email sending is handled by Cloud Functions with API keys stored
/// securely in Firebase Secrets.
class NFLEmailService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'us-west1');

  // Base path for NFL pool data
  static const String _businessId = 'courthouse_club_fitness';

  /// Send new week notification to all active participants via Cloud Function
  /// If [testEmail] is provided, only send to that email address for testing
  ///
  /// This now uses a secure Cloud Function instead of client-side Mailgun API
  static Future<void> sendNewWeekNotification({
    required String seasonId,
    required Week week,
    String? testEmail,
  }) async {
    try {
      print('📧 Calling sendNFLPoolNewWeekNotification Cloud Function');
      print('   Season: $seasonId');
      print('   Week: ${week.displayName}');
      if (testEmail != null) {
        print('   Test mode: sending to $testEmail only');
      }

      final callable = _functions.httpsCallable('sendNFLPoolNewWeekNotification');
      final result = await callable.call({
        'seasonId': seasonId,
        'weekId': week.id,
        if (testEmail != null) 'testEmail': testEmail,
      });

      final data = result.data as Map<String, dynamic>;
      final status = data['status'] as String?;
      final emailsSent = data['emailsSent'] as int? ?? 0;

      if (status == 'success') {
        print('✅ New week notifications sent successfully');
        print('   Emails sent: $emailsSent');
      } else {
        print('⚠️ New week notification completed with status: $status');
        print('   Emails sent: $emailsSent');
      }
    } catch (e, stackTrace) {
      print('❌ Error calling sendNFLPoolNewWeekNotification Cloud Function: $e');
      print('   Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Thursday reminders are now handled automatically by a scheduled Cloud Function
  /// that runs every Thursday at 9:00 AM Pacific Time.
  ///
  /// This client-side function is deprecated and no longer needed.
  /// The Cloud Function (sendNFLPoolThursdayReminders) automatically:
  /// - Checks all active participants
  /// - Identifies those with incomplete picks
  /// - Sends both in-app notifications and email reminders
  @Deprecated('Thursday reminders are now handled by Cloud Function sendNFLPoolThursdayReminders')
  static Future<void> sendThursdayReminders({
    required String seasonId,
    required String weekId,
  }) async {
    print('⚠️ Thursday reminders are now automated via Cloud Function');
    print('   This function is deprecated and does nothing.');
    print('   The scheduled Cloud Function "sendNFLPoolThursdayReminders"');
    print('   runs automatically every Thursday at 9:00 AM Pacific Time.');
  }
}

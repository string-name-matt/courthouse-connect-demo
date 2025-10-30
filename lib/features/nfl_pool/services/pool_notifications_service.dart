import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/intl.dart';

import '../../../models/nfl_pool/pool_participant_model.dart';
import '../../../models/nfl_pool/pick_model.dart';
import '../../../models/nfl_pool/week_model.dart';
import '../../../models/nfl_pool/game_model.dart';
import 'nfl_pool_service.dart';
import 'picks_tracking_service.dart';

class PoolNotificationsService {
  static const String _businessName = 'Courthouse Club Fitness';
  static const String _businessEmail = 'nfl-pool@courthouseclubfitness.com';
  
  // Mailgun configuration - Add these to your keys.env file:
  // MAILGUN_API_KEY=your_mailgun_api_key_here
  // MAILGUN_DOMAIN=your_mailgun_domain_here
  // MAILGUN_BASE_URL=https://api.mailgun.net/v3
  static String get _mailgunApiKey => dotenv.env['MAILGUN_API_KEY'] ?? '';
  static String get _mailgunDomain => dotenv.env['MAILGUN_DOMAIN'] ?? '';
  static String get _mailgunBaseUrl => dotenv.env['MAILGUN_BASE_URL'] ?? 'https://api.mailgun.net/v3';
  
  /// Sends weekly reminder to submit picks (Tuesday)
  static Future<void> sendWeeklyPickReminder(String seasonId, String weekId) async {
    try {
      debugPrint('Sending weekly pick reminders for week: $weekId');
      
      final participants = await NFLPoolService.getLeaderboard(seasonId);
      final week = await _getCurrentWeek(seasonId, weekId);
      final games = await NFLPoolService.getGamesByWeek(weekId);
      
      if (week == null || games.isEmpty) {
        debugPrint('No week data or games found for weekly reminder');
        return;
      }
      
      final pickableGames = games.where((g) => g.isPickable).toList();
      if (pickableGames.isEmpty) {
        debugPrint('No pickable games found for weekly reminder');
        return;
      }
      
      // Get participants who haven't submitted all picks
      final incompleteParticipants = <PoolParticipant>[];
      for (final participant in participants) {
        final userPicks = await NFLPoolService.getUserPicksForWeek(participant.userId, weekId);
        if (userPicks.length < pickableGames.length) {
          incompleteParticipants.add(participant);
        }
      }
      
      debugPrint('Sending reminders to ${incompleteParticipants.length} participants');
      
      for (final participant in incompleteParticipants) {
        await _sendPickReminderEmail(
          participant: participant,
          week: week,
          games: pickableGames,
          missedGames: pickableGames.length - (await NFLPoolService.getUserPicksForWeek(participant.userId, weekId)).length,
        );
      }
      
    } catch (e) {
      debugPrint('Error sending weekly pick reminders: $e');
      throw Exception('Failed to send weekly pick reminders: $e');
    }
  }
  
  /// Sends confirmation email after pick submission
  static Future<void> sendPickConfirmation({
    required PoolParticipant participant,
    required List<Pick> submittedPicks,
    required String weekId,
  }) async {
    try {
      debugPrint('Sending pick confirmation to ${participant.displayName}');
      
      final week = await _getCurrentWeek(participant.seasonId, weekId);
      if (week == null) return;
      
      final subject = '🏈 Pick Confirmation - NFL Pool Week ${week.weekNumber}';
      final htmlContent = _generatePickConfirmationHtml(
        participant: participant,
        picks: submittedPicks,
        week: week,
      );
      
      await _sendEmail(
        to: participant.email,
        subject: subject,
        htmlContent: htmlContent,
      );
      
    } catch (e) {
      debugPrint('Error sending pick confirmation: $e');
      throw Exception('Failed to send pick confirmation: $e');
    }
  }
  
  /// Sends Sunday morning reminder if picks not submitted
  static Future<void> sendSundayUrgentReminder(String seasonId, String weekId) async {
    try {
      debugPrint('Sending Sunday urgent reminders for week: $weekId');
      
      final participants = await NFLPoolService.getLeaderboard(seasonId);
      final week = await _getCurrentWeek(seasonId, weekId);
      final games = await NFLPoolService.getGamesByWeek(weekId);
      
      if (week == null || games.isEmpty) return;
      
      // Get games that start today (Sunday) and are still pickable
      final today = DateTime.now();
      final sundayGames = games.where((g) => 
        g.isPickable && 
        g.gameTime.day == today.day &&
        g.gameTime.month == today.month &&
        g.gameTime.year == today.year
      ).toList();
      
      if (sundayGames.isEmpty) return;
      
      // Find participants with missing picks for Sunday games
      for (final participant in participants) {
        final userPicks = await NFLPoolService.getUserPicksForWeek(participant.userId, weekId);
        final userPickGameIds = userPicks.map((p) => p.gameId).toSet();
        
        final missingSundayPicks = sundayGames.where((g) => !userPickGameIds.contains(g.id)).toList();
        
        if (missingSundayPicks.isNotEmpty) {
          await _sendSundayUrgentReminderEmail(
            participant: participant,
            week: week,
            missingSundayGames: missingSundayPicks,
          );
        }
      }
      
    } catch (e) {
      debugPrint('Error sending Sunday urgent reminders: $e');
      throw Exception('Failed to send Sunday urgent reminders: $e');
    }
  }
  
  /// Sends weekly results email with standings
  static Future<void> sendWeeklyResults(String seasonId, String weekId) async {
    try {
      debugPrint('Sending weekly results for week: $weekId');
      
      final participants = await NFLPoolService.getLeaderboard(seasonId);
      final week = await _getCurrentWeek(seasonId, weekId);
      final games = await NFLPoolService.getGamesByWeek(weekId);
      
      if (week == null || participants.isEmpty) return;
      
      final completedGames = games.where((g) => g.isCompleted).toList();
      if (completedGames.isEmpty) {
        debugPrint('No completed games found for weekly results');
        return;
      }
      
      // Calculate week results for each participant
      final weekResults = <WeeklyResult>[];
      for (final participant in participants) {
        final userPicks = await NFLPoolService.getUserPicksForWeek(participant.userId, weekId);
        final correctPicks = userPicks.where((p) => p.isCorrect == true).length;
        final weekScore = participant.weeklyScores[weekId] ?? 0;
        
        weekResults.add(WeeklyResult(
          participant: participant,
          correctPicks: correctPicks,
          totalPicks: userPicks.length,
          weekScore: weekScore,
          picks: userPicks,
        ));
      }
      
      // Sort by week score, then by total season score
      weekResults.sort((a, b) {
        final scoreComparison = b.weekScore.compareTo(a.weekScore);
        if (scoreComparison != 0) return scoreComparison;
        return b.participant.totalScore.compareTo(a.participant.totalScore);
      });
      
      // Send results to all participants
      for (final participant in participants) {
        await _sendWeeklyResultsEmail(
          participant: participant,
          week: week,
          weekResults: weekResults,
          completedGames: completedGames,
        );
      }
      
    } catch (e) {
      debugPrint('Error sending weekly results: $e');
      throw Exception('Failed to send weekly results: $e');
    }
  }
  
  /// Sends custom notification to specific participants
  static Future<void> sendCustomNotification({
    required List<PoolParticipant> participants,
    required String subject,
    required String message,
    String? weekId,
  }) async {
    try {
      debugPrint('Sending custom notification to ${participants.length} participants');
      
      for (final participant in participants) {
        final htmlContent = _generateCustomNotificationHtml(
          participant: participant,
          message: message,
          weekId: weekId,
        );
        
        await _sendEmail(
          to: participant.email,
          subject: '🏈 NFL Pool - $subject',
          htmlContent: htmlContent,
        );
      }
      
    } catch (e) {
      debugPrint('Error sending custom notification: $e');
      throw Exception('Failed to send custom notification: $e');
    }
  }

  /// Enhanced reminder system using picks tracking service
  static Future<int> sendSmartReminders(String weekId, {
    bool avoidDuplicates = true,
    Duration duplicateWindow = const Duration(hours: 24),
  }) async {
    try {
      debugPrint('Sending smart reminders for week: $weekId');
      
      // Get participants needing reminders
      final participantsNeedingReminders = await PicksTrackingService.getParticipantsNeedingReminder(weekId);
      final participantsWithIncomplete = await PicksTrackingService.getParticipantsWithIncompletePicks(weekId);
      
      int remindersSent = 0;
      
      // Send reminders to participants with no picks
      for (final participantStatus in participantsNeedingReminders) {
        if (avoidDuplicates) {
          final alreadySent = await PicksTrackingService.wasReminderSent(
            weekId: weekId,
            participantId: participantStatus.participantId,
            reminderType: 'missing_picks',
            within: duplicateWindow,
          );
          if (alreadySent) {
            debugPrint('Skipping reminder for ${participantStatus.displayName} - already sent recently');
            continue;
          }
        }

        // Find participant data
        final participants = await NFLPoolService.getLeaderboard(
          (await NFLPoolService.getGamesByWeek(weekId)).first.seasonId
        );
        final participant = participants.firstWhere(
          (p) => p.id == participantStatus.participantId,
          orElse: () => participants.first,
        );

        final week = await _getCurrentWeek(participant.seasonId, weekId);
        final games = await NFLPoolService.getGamesByWeek(weekId);
        final pickableGames = games.where((g) => g.isPickable).toList();

        if (week != null && pickableGames.isNotEmpty) {
          await _sendPickReminderEmail(
            participant: participant,
            week: week,
            games: pickableGames,
            missedGames: participantStatus.expectedPicks - participantStatus.picksSubmitted,
          );

          // Log the reminder
          await PicksTrackingService.logReminderSent(
            weekId: weekId,
            participantId: participantStatus.participantId,
            reminderType: 'missing_picks',
            channel: 'email',
          );

          remindersSent++;
        }
      }

      // Send incomplete pick reminders
      for (final participantStatus in participantsWithIncomplete) {
        if (avoidDuplicates) {
          final alreadySent = await PicksTrackingService.wasReminderSent(
            weekId: weekId,
            participantId: participantStatus.participantId,
            reminderType: 'incomplete_picks',
            within: duplicateWindow,
          );
          if (alreadySent) continue;
        }

        // Find participant data
        final participants = await NFLPoolService.getLeaderboard(
          (await NFLPoolService.getGamesByWeek(weekId)).first.seasonId
        );
        final participant = participants.firstWhere(
          (p) => p.id == participantStatus.participantId,
          orElse: () => participants.first,
        );

        final week = await _getCurrentWeek(participant.seasonId, weekId);
        final games = await NFLPoolService.getGamesByWeek(weekId);
        final pickableGames = games.where((g) => g.isPickable).toList();

        if (week != null && pickableGames.isNotEmpty) {
          await _sendPickReminderEmail(
            participant: participant,
            week: week,
            games: pickableGames,
            missedGames: participantStatus.expectedPicks - participantStatus.picksSubmitted,
          );

          // Log the reminder
          await PicksTrackingService.logReminderSent(
            weekId: weekId,
            participantId: participantStatus.participantId,
            reminderType: 'incomplete_picks',
            channel: 'email',
          );

          remindersSent++;
        }
      }

      debugPrint('Sent $remindersSent smart reminders');
      return remindersSent;
      
    } catch (e) {
      debugPrint('Error sending smart reminders: $e');
      throw Exception('Failed to send smart reminders: $e');
    }
  }
  
  // Private helper methods
  
  static Future<Week?> _getCurrentWeek(String seasonId, String weekId) async {
    final weeks = await NFLPoolService.getWeeksBySeason(seasonId);
    return weeks.firstWhere((w) => w.id == weekId, orElse: () => weeks.first);
  }
  
  static Future<void> _sendEmail({
    required String to,
    required String subject,
    required String htmlContent,
  }) async {
    if (_mailgunApiKey.isEmpty || _mailgunDomain.isEmpty) {
      debugPrint('Mailgun credentials not configured - email not sent');
      return;
    }
    
    try {
      final url = '$_mailgunBaseUrl/$_mailgunDomain/messages';
      final auth = 'Basic ${base64Encode(utf8.encode('api:$_mailgunApiKey'))}';
      
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': auth,
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'from': '$_businessName <$_businessEmail>',
          'to': to,
          'subject': subject,
          'html': htmlContent,
        },
      );
      
      if (response.statusCode == 200) {
        debugPrint('Email sent successfully to: $to');
      } else {
        debugPrint('Failed to send email. Status: ${response.statusCode}, Body: ${response.body}');
        throw Exception('Failed to send email: ${response.statusCode}');
      }
      
    } catch (e) {
      debugPrint('Error sending email to $to: $e');
      rethrow;
    }
  }
  
  static Future<void> _sendPickReminderEmail({
    required PoolParticipant participant,
    required Week week,
    required List<Game> games,
    required int missedGames,
  }) async {
    final subject = '⏰ Reminder: Submit Your NFL Pool Picks - Week ${week.weekNumber}';
    final htmlContent = _generatePickReminderHtml(
      participant: participant,
      week: week,
      games: games,
      missedGames: missedGames,
    );
    
    await _sendEmail(
      to: participant.email,
      subject: subject,
      htmlContent: htmlContent,
    );
  }
  
  static Future<void> _sendSundayUrgentReminderEmail({
    required PoolParticipant participant,
    required Week week,
    required List<Game> missingSundayGames,
  }) async {
    final subject = '🚨 URGENT: Submit Your Picks - Games Start Soon!';
    final htmlContent = _generateSundayUrgentReminderHtml(
      participant: participant,
      week: week,
      missingSundayGames: missingSundayGames,
    );
    
    await _sendEmail(
      to: participant.email,
      subject: subject,
      htmlContent: htmlContent,
    );
  }
  
  static Future<void> _sendWeeklyResultsEmail({
    required PoolParticipant participant,
    required Week week,
    required List<WeeklyResult> weekResults,
    required List<Game> completedGames,
  }) async {
    final subject = '📊 Week ${week.weekNumber} Results - NFL Pool Standings';
    final htmlContent = _generateWeeklyResultsHtml(
      participant: participant,
      week: week,
      weekResults: weekResults,
      completedGames: completedGames,
    );
    
    await _sendEmail(
      to: participant.email,
      subject: subject,
      htmlContent: htmlContent,
    );
  }
  
  // HTML Email Templates
  
  static String _generatePickReminderHtml({
    required PoolParticipant participant,
    required Week week,
    required List<Game> games,
    required int missedGames,
  }) {
    final deadline = DateFormat('EEEE, MMMM d \'at\' h:mm a').format(week.pickDeadline);
    
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>NFL Pool Pick Reminder</title>
        <style>
            body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; padding: 20px; }
            .header { background: linear-gradient(135deg, #1E3A8A, #3B82F6); color: white; padding: 30px; text-align: center; border-radius: 10px 10px 0 0; }
            .content { background: white; padding: 30px; border: 1px solid #e0e0e0; }
            .footer { background: #f8f9fa; padding: 20px; text-align: center; border-radius: 0 0 10px 10px; border: 1px solid #e0e0e0; border-top: none; }
            .game-card { background: #f8f9fa; padding: 15px; margin: 10px 0; border-radius: 8px; border-left: 4px solid #FFD700; }
            .deadline-alert { background: #FFF3CD; border: 1px solid #FFEAA7; padding: 15px; border-radius: 8px; margin: 20px 0; }
            .cta-button { background: #FFD700; color: #1E3A8A; padding: 15px 30px; text-decoration: none; border-radius: 8px; font-weight: bold; display: inline-block; margin: 20px 0; }
            .stats { background: #E3F2FD; padding: 20px; border-radius: 8px; margin: 20px 0; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1>🏈 NFL Pool Reminder</h1>
            <h2>Week ${week.weekNumber}</h2>
        </div>
        
        <div class="content">
            <h3>Hi ${participant.displayName}!</h3>
            
            <p>Just a friendly reminder that you have <strong>$missedGames pick${missedGames == 1 ? '' : 's'}</strong> remaining for Week ${week.weekNumber}.</p>
            
            <div class="deadline-alert">
                <strong>⏰ Deadline: $deadline</strong>
            </div>
            
            <div class="stats">
                <h4>Your Season Stats</h4>
                <p><strong>Current Rank:</strong> #${participant.currentRank}</p>
                <p><strong>Total Points:</strong> ${participant.totalScore}</p>
                <p><strong>Weekly Wins:</strong> ${participant.weeklyWins}</p>
            </div>
            
            <h4>This Week's Games:</h4>
            ${games.map((game) => '''
            <div class="game-card">
                <strong>${game.awayTeam} @ ${game.homeTeam}</strong><br>
                <small>${DateFormat('EEEE, MMM d \'at\' h:mm a').format(game.gameTime)}</small>
            </div>
            ''').join('')}
            
            <div style="text-align: center; margin: 30px 0;">
                <a href="https://your-app-url.com/nfl-pool" class="cta-button">
                    Submit Your Picks Now
                </a>
            </div>
            
            <p>Good luck this week!</p>
        </div>
        
        <div class="footer">
            <p><small>$_businessName NFL Pool<br>
            This is an automated reminder. Please don't reply to this email.</small></p>
        </div>
    </body>
    </html>
    ''';
  }
  
  static String _generatePickConfirmationHtml({
    required PoolParticipant participant,
    required List<Pick> picks,
    required Week week,
  }) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Pick Confirmation</title>
        <style>
            body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; padding: 20px; }
            .header { background: linear-gradient(135deg, #10B981, #34D399); color: white; padding: 30px; text-align: center; border-radius: 10px 10px 0 0; }
            .content { background: white; padding: 30px; border: 1px solid #e0e0e0; }
            .footer { background: #f8f9fa; padding: 20px; text-align: center; border-radius: 0 0 10px 10px; border: 1px solid #e0e0e0; border-top: none; }
            .pick-card { background: #f8f9fa; padding: 15px; margin: 10px 0; border-radius: 8px; border-left: 4px solid #10B981; }
            .success-alert { background: #D1FAE5; border: 1px solid #A7F3D0; padding: 15px; border-radius: 8px; margin: 20px 0; text-align: center; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1>✅ Picks Confirmed!</h1>
            <h2>Week ${week.weekNumber}</h2>
        </div>
        
        <div class="content">
            <h3>Thanks ${participant.displayName}!</h3>
            
            <div class="success-alert">
                <strong>Your picks have been successfully submitted!</strong>
            </div>
            
            <h4>Your Picks for Week ${week.weekNumber}:</h4>
            ${picks.map((pick) => '''
            <div class="pick-card">
                <strong>Your Pick:</strong> ${pick.pickedTeam} (${pick.pickedTeamAbbr})<br>
                <small>Submitted: ${DateFormat('MMM d, yyyy \'at\' h:mm a').format(pick.submittedAt)}</small>
            </div>
            ''').join('')}
            
            <p>You can update your picks anytime before the deadline. Good luck!</p>
            
            <div style="text-align: center; margin: 30px 0;">
                <a href="https://your-app-url.com/nfl-pool" style="background: #10B981; color: white; padding: 15px 30px; text-decoration: none; border-radius: 8px; font-weight: bold; display: inline-block;">
                    View Pool Standings
                </a>
            </div>
        </div>
        
        <div class="footer">
            <p><small>$_businessName NFL Pool</small></p>
        </div>
    </body>
    </html>
    ''';
  }
  
  static String _generateSundayUrgentReminderHtml({
    required PoolParticipant participant,
    required Week week,
    required List<Game> missingSundayGames,
  }) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Urgent Pick Reminder</title>
        <style>
            body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; padding: 20px; }
            .header { background: linear-gradient(135deg, #EF4444, #F87171); color: white; padding: 30px; text-align: center; border-radius: 10px 10px 0 0; }
            .content { background: white; padding: 30px; border: 1px solid #e0e0e0; }
            .footer { background: #f8f9fa; padding: 20px; text-align: center; border-radius: 0 0 10px 10px; border: 1px solid #e0e0e0; border-top: none; }
            .urgent-alert { background: #FEE2E2; border: 1px solid #FECACA; padding: 20px; border-radius: 8px; margin: 20px 0; text-align: center; }
            .game-card { background: #FFF3CD; padding: 15px; margin: 10px 0; border-radius: 8px; border-left: 4px solid #EF4444; }
            .cta-button { background: #EF4444; color: white; padding: 15px 30px; text-decoration: none; border-radius: 8px; font-weight: bold; display: inline-block; margin: 20px 0; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1>🚨 URGENT REMINDER</h1>
            <h2>Games Starting Soon!</h2>
        </div>
        
        <div class="content">
            <h3>Hi ${participant.displayName}!</h3>
            
            <div class="urgent-alert">
                <h4>⏰ TIME IS RUNNING OUT!</h4>
                <p>You have missing picks for games that start today!</p>
            </div>
            
            <h4>Games Starting Soon - Submit Your Picks Now:</h4>
            ${missingSundayGames.map((game) => '''
            <div class="game-card">
                <strong>${game.awayTeam} @ ${game.homeTeam}</strong><br>
                <strong>Starts: ${DateFormat('h:mm a').format(game.gameTime)}</strong>
            </div>
            ''').join('')}
            
            <div style="text-align: center; margin: 30px 0;">
                <a href="https://your-app-url.com/nfl-pool" class="cta-button">
                    🏃‍♂️ SUBMIT PICKS NOW!
                </a>
            </div>
            
            <p><strong>Don't miss out on points!</strong> Submit your picks before the games start.</p>
        </div>
        
        <div class="footer">
            <p><small>$_businessName NFL Pool</small></p>
        </div>
    </body>
    </html>
    ''';
  }
  
  static String _generateWeeklyResultsHtml({
    required PoolParticipant participant,
    required Week week,
    required List<WeeklyResult> weekResults,
    required List<Game> completedGames,
  }) {
    final userResult = weekResults.firstWhere((r) => r.participant.id == participant.id);
    final userRank = weekResults.indexOf(userResult) + 1;
    
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Weekly Results</title>
        <style>
            body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; padding: 20px; }
            .header { background: linear-gradient(135deg, #1E3A8A, #3B82F6); color: white; padding: 30px; text-align: center; border-radius: 10px 10px 0 0; }
            .content { background: white; padding: 30px; border: 1px solid #e0e0e0; }
            .footer { background: #f8f9fa; padding: 20px; text-align: center; border-radius: 0 0 10px 10px; border: 1px solid #e0e0e0; border-top: none; }
            .results-card { background: #f8f9fa; padding: 15px; margin: 10px 0; border-radius: 8px; }
            .your-result { background: #E3F2FD; border: 2px solid #1E3A8A; }
            .trophy { color: #FFD700; font-size: 1.2em; }
            .leaderboard { margin: 20px 0; }
            .rank-1 { background: linear-gradient(135deg, #FFD700, #FFA000); color: #1E3A8A; }
            .rank-2 { background: linear-gradient(135deg, #C0C0C0, #9E9E9E); color: white; }
            .rank-3 { background: linear-gradient(135deg, #CD7F32, #8D6E63); color: white; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1>📊 Week ${week.weekNumber} Results</h1>
            <h2>NFL Pool Standings</h2>
        </div>
        
        <div class="content">
            <h3>Hi ${participant.displayName}!</h3>
            
            <div class="results-card your-result">
                <h4>Your Week ${week.weekNumber} Performance</h4>
                <p><strong>Rank This Week:</strong> #$userRank</p>
                <p><strong>Correct Picks:</strong> ${userResult.correctPicks}/${userResult.totalPicks}</p>
                <p><strong>Points Earned:</strong> ${userResult.weekScore}</p>
                <p><strong>Season Total:</strong> ${userResult.participant.totalScore} points (#${userResult.participant.currentRank})</p>
            </div>
            
            <div class="leaderboard">
                <h4>🏆 Top 5 This Week</h4>
                ${weekResults.take(5).map((result) {
                  final rank = weekResults.indexOf(result) + 1;
                  final rankClass = rank == 1 ? 'rank-1' : rank == 2 ? 'rank-2' : rank == 3 ? 'rank-3' : '';
                  final trophy = rank <= 3 ? (rank == 1 ? '🥇' : rank == 2 ? '🥈' : '🥉') : '';
                  
                  return '''
                  <div class="results-card $rankClass">
                      <strong>$trophy #$rank ${result.participant.displayName}</strong><br>
                      ${result.correctPicks}/${result.totalPicks} correct (${result.weekScore} pts)
                  </div>
                  ''';
                }).join('')}
            </div>
            
            <h4>Week ${week.weekNumber} Game Results</h4>
            ${completedGames.take(8).map((game) => '''
            <div class="results-card">
                <strong>${game.winningTeam}</strong> beat ${game.winningTeam == game.homeTeam ? game.awayTeam : game.homeTeam}<br>
                <small>Score: ${game.homeTeam} ${game.homeScore} - ${game.awayTeam} ${game.awayScore}</small>
            </div>
            ''').join('')}
            
            <div style="text-align: center; margin: 30px 0;">
                <a href="https://your-app-url.com/nfl-pool" style="background: #1E3A8A; color: white; padding: 15px 30px; text-decoration: none; border-radius: 8px; font-weight: bold; display: inline-block;">
                    View Full Standings
                </a>
            </div>
        </div>
        
        <div class="footer">
            <p><small>$_businessName NFL Pool<br>
            Great week! Get ready for next week's games.</small></p>
        </div>
    </body>
    </html>
    ''';
  }
  
  static String _generateCustomNotificationHtml({
    required PoolParticipant participant,
    required String message,
    String? weekId,
  }) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>NFL Pool Notification</title>
        <style>
            body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; padding: 20px; }
            .header { background: linear-gradient(135deg, #1E3A8A, #3B82F6); color: white; padding: 30px; text-align: center; border-radius: 10px 10px 0 0; }
            .content { background: white; padding: 30px; border: 1px solid #e0e0e0; }
            .footer { background: #f8f9fa; padding: 20px; text-align: center; border-radius: 0 0 10px 10px; border: 1px solid #e0e0e0; border-top: none; }
            .message { background: #F0F9FF; padding: 20px; border-radius: 8px; border-left: 4px solid #1E3A8A; margin: 20px 0; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1>🏈 NFL Pool Update</h1>
        </div>
        
        <div class="content">
            <h3>Hi ${participant.displayName}!</h3>
            
            <div class="message">
                $message
            </div>
            
            <div style="text-align: center; margin: 30px 0;">
                <a href="https://your-app-url.com/nfl-pool" style="background: #1E3A8A; color: white; padding: 15px 30px; text-decoration: none; border-radius: 8px; font-weight: bold; display: inline-block;">
                    View NFL Pool
                </a>
            </div>
        </div>
        
        <div class="footer">
            <p><small>$_businessName NFL Pool</small></p>
        </div>
    </body>
    </html>
    ''';
  }
  
  /// Validates Mailgun configuration
  static bool isConfigured() {
    return _mailgunApiKey.isNotEmpty && _mailgunDomain.isNotEmpty;
  }
  
  /// Test email functionality
  static Future<void> sendTestEmail(String recipientEmail) async {
    await _sendEmail(
      to: recipientEmail,
      subject: '🏈 NFL Pool Test Email',
      htmlContent: '''
      <h2>Test Email Successful!</h2>
      <p>Your NFL Pool notification system is working correctly.</p>
      <p>Mailgun integration is configured and ready to send notifications.</p>
      ''',
    );
  }
}

// Data models for notifications
class WeeklyResult {
  final PoolParticipant participant;
  final int correctPicks;
  final int totalPicks;
  final int weekScore;
  final List<Pick> picks;

  WeeklyResult({
    required this.participant,
    required this.correctPicks,
    required this.totalPicks,
    required this.weekScore,
    required this.picks,
  });
}
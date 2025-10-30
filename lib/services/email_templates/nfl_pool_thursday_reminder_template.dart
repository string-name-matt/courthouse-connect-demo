import '../email_service.dart';

/// Email template for Thursday reminder to participants who haven't completed their picks
class NFLPoolThursdayReminderTemplate extends EmailTemplate {
  final String participantName;
  final String weekDisplayName;
  final int missingPicksCount;
  final String pickDeadline;

  NFLPoolThursdayReminderTemplate({
    required this.participantName,
    required this.weekDisplayName,
    required this.missingPicksCount,
    required this.pickDeadline,
  });

  @override
  String get subject => '⏰ Reminder: You Have $missingPicksCount Picks Remaining!';

  @override
  String get htmlBody => _buildHtmlBody();

  @override
  String get textBody => _buildTextBody();

  String _buildHtmlBody() {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;
      line-height: 1.6;
      color: #1a1a1a;
      max-width: 650px;
      margin: 0 auto;
      padding: 20px;
      background-color: #f5f5f5;
    }
    .container {
      background-color: white;
      border-radius: 12px;
      overflow: hidden;
      box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    }
    .header {
      background: linear-gradient(135deg, #dc2626 0%, #ef4444 100%);
      color: white;
      padding: 40px 30px;
      text-align: center;
    }
    .header h1 {
      margin: 0 0 10px 0;
      font-size: 32px;
      font-weight: 700;
      color: white;
    }
    .header p {
      margin: 0;
      font-size: 18px;
      opacity: 0.95;
      color: white;
    }
    .content {
      padding: 30px;
    }
    .greeting {
      font-size: 18px;
      color: #1a1a1a;
      margin-bottom: 20px;
    }
    .alert-box {
      background: linear-gradient(135deg, #fef2f2 0%, #fee2e2 100%);
      border-left: 6px solid #dc2626;
      padding: 25px;
      margin: 25px 0;
      border-radius: 8px;
    }
    .alert-box h2 {
      margin: 0 0 15px 0;
      color: #dc2626;
      font-size: 24px;
    }
    .alert-box .picks-count {
      font-size: 48px;
      font-weight: 700;
      color: #dc2626;
      text-align: center;
      margin: 20px 0;
    }
    .alert-box p {
      color: #991b1b;
      font-size: 16px;
      margin: 10px 0;
    }
    .cta-section {
      background: linear-gradient(135deg, #10b981 0%, #059669 100%);
      padding: 30px;
      border-radius: 8px;
      text-align: center;
      margin: 25px 0;
    }
    .cta-section p {
      color: white;
      font-size: 18px;
      font-weight: 600;
      margin: 0 0 15px 0;
    }
    .cta-button {
      display: inline-block;
      padding: 16px 45px;
      background-color: white;
      color: #059669;
      text-decoration: none;
      border-radius: 8px;
      font-weight: 700;
      font-size: 18px;
      box-shadow: 0 4px 6px rgba(0,0,0,0.1);
    }
    .cta-button:hover {
      background-color: #f0fdf4;
      transform: translateY(-2px);
      transition: all 0.2s;
    }
    .info-box {
      background-color: #eff6ff;
      border-left: 4px solid #3b82f6;
      padding: 20px;
      margin: 20px 0;
      border-radius: 6px;
    }
    .info-box h3 {
      margin: 0 0 10px 0;
      color: #1e3a8a;
      font-size: 18px;
    }
    .info-box p {
      margin: 5px 0;
      color: #1e40af;
    }
    .deadline-warning {
      background-color: #fef3c7;
      border: 2px solid #f59e0b;
      padding: 20px;
      margin: 25px 0;
      border-radius: 8px;
      text-align: center;
    }
    .deadline-warning .clock {
      font-size: 48px;
      margin-bottom: 10px;
    }
    .deadline-warning strong {
      color: #92400e;
      font-size: 20px;
    }
    .footer {
      text-align: center;
      margin-top: 30px;
      padding-top: 20px;
      border-top: 2px solid #e5e7eb;
      color: #6b7280;
      font-size: 14px;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>⏰ Don't Forget Your Picks!</h1>
      <p>Thursday Night Football kicks off tonight!</p>
    </div>

    <div class="content">
      <div class="greeting">
        <strong>Hey $participantName,</strong>
      </div>

      <p>This is a friendly reminder that the first game of $weekDisplayName starts <strong>tonight</strong>!</p>

      <div class="alert-box">
        <h2>⚠️ Picks Status</h2>
        <div class="picks-count">$missingPicksCount</div>
        <p style="text-align: center; font-size: 18px;">
          <strong>Pick${missingPicksCount == 1 ? '' : 's'} Still Missing</strong>
        </p>
        <p style="text-align: center; margin-top: 20px;">
          Don't miss out on potential points! Complete your picks before the deadline.
        </p>
      </div>

      <div class="cta-section">
        <p>Submit your picks now before it's too late!</p>
        <a href="https://employees.courthousefit.com/nfl-pool" class="cta-button">
          COMPLETE MY PICKS
        </a>
      </div>

      <div class="deadline-warning">
        <div class="clock">⏰</div>
        <strong>Deadline: $pickDeadline</strong>
        <p style="color: #92400e; margin: 10px 0 0 0;">
          Any games that have already started cannot be picked!
        </p>
      </div>

      <div class="info-box">
        <h3>💡 Quick Tip</h3>
        <p>Even if you're unsure about some games, it's better to make a pick than to leave it blank. You can always update your picks before the deadline!</p>
      </div>

      <p style="text-align: center; margin-top: 30px; color: #6b7280;">
        Good luck this week! 🏈
      </p>

      <div class="footer">
        <p>You're receiving this reminder because you have incomplete picks for $weekDisplayName.</p>
        <p style="margin-top: 10px; font-size: 12px; color: #9ca3af;">
          This is an automated reminder from Courthouse Connect.
        </p>
      </div>
    </div>
  </div>
</body>
</html>
''';
  }

  String _buildTextBody() {
    return '''
⏰ DON'T FORGET YOUR PICKS!

Thursday Night Football kicks off tonight!

Hey $participantName,

This is a friendly reminder that the first game of $weekDisplayName starts TONIGHT!

═══════════════════════════════════════════════════════
⚠️ PICKS STATUS
═══════════════════════════════════════════════════════

$missingPicksCount PICK${missingPicksCount == 1 ? '' : 'S'} STILL MISSING

Don't miss out on potential points! Complete your picks before the deadline.

═══════════════════════════════════════════════════════
⏰ DEADLINE
═══════════════════════════════════════════════════════

$pickDeadline

Any games that have already started cannot be picked!

═══════════════════════════════════════════════════════
💡 QUICK TIP
═══════════════════════════════════════════════════════

Even if you're unsure about some games, it's better to make a pick than to leave it blank. You can always update your picks before the deadline!

═══════════════════════════════════════════════════════

Complete your picks now: https://employees.courthousefit.com/nfl-pool

Good luck this week! 🏈

---
You're receiving this reminder because you have incomplete picks for $weekDisplayName.
This is an automated reminder from Courthouse Connect.
''';
  }
}
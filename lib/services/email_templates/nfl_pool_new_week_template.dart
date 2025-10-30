import '../email_service.dart';

/// Email template for notifying participants when a new NFL pool week is active
class NFLPoolNewWeekTemplate extends EmailTemplate {
  final String weekDisplayName;
  final String pickDeadline;
  final int numberOfGames;
  final List<LeaderboardEntry> topThree;

  NFLPoolNewWeekTemplate({
    required this.weekDisplayName,
    required this.pickDeadline,
    required this.numberOfGames,
    required this.topThree,
  });

  @override
  String get subject => '🏈 $weekDisplayName is Ready - Make Your Picks!';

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
      background: linear-gradient(135deg, #1e3a8a 0%, #3b82f6 100%);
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
    .cta-section {
      background: linear-gradient(135deg, #10b981 0%, #059669 100%);
      padding: 25px;
      border-radius: 8px;
      text-align: center;
      margin: 25px 0;
    }
    .cta-button {
      display: inline-block;
      padding: 15px 40px;
      background-color: white;
      color: #059669;
      text-decoration: none;
      border-radius: 8px;
      font-weight: 700;
      font-size: 18px;
      margin-top: 10px;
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
    .leaderboard {
      background: linear-gradient(135deg, #fef3c7 0%, #fde68a 100%);
      padding: 25px;
      border-radius: 8px;
      margin: 25px 0;
    }
    .leaderboard h2 {
      margin: 0 0 20px 0;
      color: #92400e;
      text-align: center;
      font-size: 22px;
    }
    .leader-entry {
      display: flex;
      justify-content: space-between;
      align-items: center;
      background-color: white;
      padding: 15px 20px;
      margin: 10px 0;
      border-radius: 8px;
      box-shadow: 0 2px 4px rgba(0,0,0,0.1);
    }
    .leader-rank {
      font-size: 24px;
      font-weight: 700;
      color: #92400e;
      min-width: 40px;
    }
    .rank-1 { color: #d97706; }
    .rank-2 { color: #78716c; }
    .rank-3 { color: #cd7f32; }
    .leader-name {
      flex-grow: 1;
      font-size: 18px;
      font-weight: 600;
      color: #1a1a1a;
      margin: 0 15px;
    }
    .leader-score {
      font-size: 20px;
      font-weight: 700;
      color: #059669;
    }
    .trophy {
      font-size: 28px;
      margin-right: 10px;
    }
    .deadline-warning {
      background-color: #fef2f2;
      border-left: 4px solid #ef4444;
      padding: 15px;
      margin: 20px 0;
      border-radius: 6px;
    }
    .deadline-warning strong {
      color: #dc2626;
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
      <h1>🏈 ${weekDisplayName} is Live!</h1>
      <p>It's time to make your picks!</p>
    </div>

    <div class="content">
      <div class="info-box">
        <h3>📅 Week Details</h3>
        <p><strong>Games:</strong> $numberOfGames matchups this week</p>
      </div>

      <div class="cta-section">
        <p style="color: white; font-size: 20px; font-weight: 600; margin: 0 0 10px 0;">
          Ready to dominate the competition?
        </p>
        <a href="https://chconnect.app" class="cta-button">
          MAKE YOUR PICKS NOW
        </a>
      </div>

      ${topThree.isNotEmpty ? '''
      <div class="leaderboard">
        <h2>🏆 Current Leaderboard</h2>
        ${_buildLeaderboardEntries()}
      </div>
      ''' : ''}

      <div class="deadline-warning">
        <strong>⏰ Don't Forget!</strong> All picks must be submitted before each matchup starts.
      </div>

      <p style="text-align: center; margin-top: 30px; color: #6b7280;">
        Good luck this week! 🍀
      </p>

      <div class="footer">
        <p>You're receiving this because you're a participant in the Courthouse NFL Pool.</p>
        <p style="margin-top: 10px; font-size: 12px; color: #9ca3af;">
          This is an automated email from Courthouse Connect.
        </p>
      </div>
    </div>
  </div>
</body>
</html>
''';
  }

  String _buildLeaderboardEntries() {
    final trophies = ['🥇', '🥈', '🥉'];
    final rankClasses = ['rank-1', 'rank-2', 'rank-3'];

    String html = '';
    for (int i = 0; i < topThree.length && i < 3; i++) {
      final entry = topThree[i];
      final rank = i + 1;
      html += '''
      <div class="leader-entry">
        <div class="leader-rank ${rankClasses[i]}">
          <span class="trophy">${trophies[i]}</span>
          #$rank
        </div>
        <div class="leader-name">${entry.displayName}</div>
        <div class="leader-score">${entry.score} pts</div>
      </div>
      ''';
    }
    return html;
  }

  String _buildTextBody() {
    return '''
🏈 ${weekDisplayName.toUpperCase()} IS LIVE!

It's time to make your picks for this week's NFL games!

═══════════════════════════════════════════════════════
WEEK DETAILS
═══════════════════════════════════════════════════════

Games: $numberOfGames matchups this week
Pick Deadline: $pickDeadline

⏰ IMPORTANT: All picks must be submitted before $pickDeadline. Late picks will not be accepted!

${topThree.isNotEmpty ? '''
═══════════════════════════════════════════════════════
🏆 CURRENT LEADERBOARD
═══════════════════════════════════════════════════════

${_buildTextLeaderboard()}
''' : ''}
═══════════════════════════════════════════════════════

Make your picks now: https://chconnect.app

Good luck this week! 🍀

---
You're receiving this because you're a participant in the Courthouse NFL Pool.
This is an automated email from Courthouse Connect.
''';
  }

  String _buildTextLeaderboard() {
    final trophies = ['🥇', '🥈', '🥉'];
    String text = '';
    for (int i = 0; i < topThree.length && i < 3; i++) {
      final entry = topThree[i];
      final rank = i + 1;
      text +=
          '${trophies[i]} #$rank - ${entry.displayName}: ${entry.score} pts\n';
    }
    return text;
  }
}

/// Simple leaderboard entry for email display
class LeaderboardEntry {
  final String displayName;
  final int score;

  LeaderboardEntry({
    required this.displayName,
    required this.score,
  });
}

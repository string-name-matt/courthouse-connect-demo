import '../email_service.dart';

/// Email template for welcoming new employees to Courthouse Connect
class WelcomeEmployeeTemplate extends EmailTemplate {
  final String firstName;
  final String lastName;
  final String email;

  WelcomeEmployeeTemplate({
    required this.firstName,
    required this.lastName,
    required this.email,
  });

  @override
  String get subject =>
      'Welcome to Courthouse Connect - Your Login Information';

  @override
  String get htmlBody => _buildHtmlBody();

  @override
  String get textBody => _buildTextBody();

  String _buildHtmlBody() {
    // Determine if using Gmail/Courthouse email
    final isGmail =
        email.endsWith('@gmail.com') || email.endsWith('@courthousefit.com');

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
      color: #333;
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
      background: linear-gradient(135deg, #2c5f8d 0%, #1e4166 100%);
      color: white;
      padding: 40px 30px;
      text-align: center;
    }
    .header h1 {
      margin: 0 0 10px 0;
      font-size: 28px;
      font-weight: 700;
      color: white;
    }
    .header p {
      margin: 0;
      font-size: 16px;
      opacity: 0.95;
      color: white;
    }
    .content {
      padding: 30px;
    }
    .welcome-message {
      font-size: 18px;
      color: #2c5f8d;
      margin-bottom: 20px;
    }
    .section {
      background: #f8f9fa;
      border-left: 4px solid #2c5f8d;
      padding: 20px;
      margin: 20px 0;
      border-radius: 5px;
    }
    .section h2 {
      margin: 0 0 15px 0;
      font-size: 20px;
      color: #2c5f8d;
      display: flex;
      align-items: center;
    }
    .section h2::before {
      content: "→";
      margin-right: 10px;
      font-weight: bold;
    }
    .info-row {
      margin: 10px 0;
      padding: 8px 0;
    }
    .info-label {
      font-weight: 600;
      color: #495057;
      margin-bottom: 5px;
    }
    .info-value {
      color: #212529;
      background-color: #ffffff;
      padding: 8px 12px;
      border-radius: 4px;
      font-family: 'Courier New', monospace;
      border: 1px solid #dee2e6;
    }
    .highlight {
      background-color: #fff3cd;
      padding: 3px 8px;
      border-radius: 4px;
      font-weight: 600;
    }
    .important-note {
      background-color: #e7f3ff;
      padding: 15px;
      border-radius: 5px;
      border-left: 4px solid #0066cc;
      margin: 20px 0;
    }
    .footer {
      text-align: center;
      margin-top: 30px;
      padding-top: 20px;
      border-top: 2px solid #dee2e6;
      color: #6c757d;
      font-size: 14px;
    }
    .button {
      display: inline-block;
      padding: 12px 24px;
      background-color: #2c5f8d;
      color: white;
      text-decoration: none;
      border-radius: 6px;
      font-weight: 600;
      margin: 10px 0;
    }
    .button:hover {
      background-color: #1e4166;
    }
    .cpr-section {
      background-color: #fff3cd;
      border-left: 4px solid #ffc107;
      padding: 15px;
      margin: 20px 0;
      border-radius: 5px;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>🏋️ Welcome to Courthouse!</h1>
      <p>We're excited to have you on our team, $firstName!</p>
    </div>

    <div class="content">
      <div class="welcome-message">
        <strong>Hello $firstName,</strong>
      </div>

      <p>Welcome to the Courthouse family! Below is your login information for the software systems you'll be using at Courthouse.</p>

      <!-- MotionVibe Section -->
      <div class="section">
        <h2>MotionVibe</h2>
        <div class="info-row">
          <div class="info-label">Website:</div>
          <div class="info-value"><a href="https://www.motionvibe.com/login" style="color: #2c5f8d; text-decoration: none;">www.motionvibe.com/login</a></div>
        </div>
        <div class="info-row">
          <div class="info-label">Username:</div>
          <div class="info-value">$email</div>
        </div>
        <div class="info-row">
          <div class="info-label">Password:</div>
          <div class="info-value">1234</div>
        </div>
        <p style="margin-top: 15px; color: #495057; font-size: 14px;">
          <strong>What it's for:</strong> This is where you will pick up sub shifts and sub out shifts you cannot work to get coverage.
        </p>
      </div>

      <!-- Membership Section -->
      <div class="section">
        <h2>Membership (Trainerize)</h2>
        <div class="important-note">
          <strong>📧 Check your email (including spam folder)</strong><br>
          You should have received an email from Trainerize with setup instructions.
        </div>
        <p style="color: #495057; font-size: 14px; margin-top: 15px;">
          <strong>Setup steps:</strong>
        </p>
        <ol style="color: #495057; font-size: 14px; margin-left: 20px;">
          <li>Find the Trainerize email and follow the setup instructions</li>
          <li>Download the membership app</li>
          <li>Set up your login credentials</li>
        </ol>
        <p style="color: #495057; font-size: 14px; margin-top: 15px;">
          <strong>What it's for:</strong>
        </p>
        <ul style="color: #495057; font-size: 14px; margin-left: 20px;">
          <li>Your barcode for scanning into the gates</li>
          <li>Charging coffeebar drinks or items to your account (add billing in the app)</li>
        </ul>
      </div>

      <!-- Courthouse Connect Section -->
      <div class="section">
        <h2>Courthouse Connect</h2>
        <div class="info-row">
          <div class="info-label">Website:</div>
          <div class="info-value"><a href="https://employees.courthousefit.com" style="color: #2c5f8d; text-decoration: none;">employees.courthousefit.com</a></div>
        </div>
        ${isGmail ? '''
        <div class="info-row">
          <div class="info-label">Login Method:</div>
          <div class="info-value">Click "Sign In With Google"</div>
        </div>
        <div class="info-row">
          <div class="info-label">Account:</div>
          <div class="info-value">Use your personal Gmail account and password</div>
        </div>
        ''' : '''
        <div class="info-row">
          <div class="info-label">Email:</div>
          <div class="info-value">$email</div>
        </div>
        <div class="info-row">
          <div class="info-label">Temporary Password:</div>
          <div class="info-value">CourthouseConnect1977!</div>
        </div>
        <div class="important-note" style="margin-top: 15px;">
          <strong>⚠️ Important:</strong> You will be prompted to change your password on first login.
        </div>
        '''}
        <p style="color: #495057; font-size: 14px; margin-top: 15px;">
          <strong>What it's for:</strong>
        </p>
        <ul style="color: #495057; font-size: 14px; margin-left: 20px;">
          <li>Employee forms (uniform, CPR, benefits, etc.)</li>
          <li>Company news and updates</li>
          <li>Resources and information</li>
        </ul>
      </div>

      <!-- CPR Training Section -->
      <div class="cpr-section">
        <h3 style="margin-top: 0; color: #856404;">📋 Required: New Employee CPR Class</h3>
        <p style="color: #856404; margin-bottom: 10px;">
          You will need to complete the new employee CPR class. Please register using the link below:
        </p>
        <a href="https://employees.courthousefit.com/emp-forms/cpr/" class="button">Register for CPR Class</a>
      </div>

      <div class="footer">
        <p style="font-size: 16px; color: #2c5f8d; font-weight: 600; margin-bottom: 15px;">
          Questions or need help?
        </p>
        <p>Please don't hesitate to reach out to your manager or the HR team.</p>
        <p style="margin-top: 20px; font-size: 12px; color: #adb5bd;">
          This is an automated welcome email from Courthouse Connect.
        </p>
      </div>
    </div>
  </div>
</body>
</html>
''';
  }

  String _buildTextBody() {
    final isGmail =
        email.endsWith('@gmail.com') || email.endsWith('@courthousefit.com');

    return '''
WELCOME TO COURTHOUSE!

Hello $firstName,

Welcome to the Courthouse family! Below is your login information for the software systems you'll be using at Courthouse.

═══════════════════════════════════════════════════════
MOTIONVIBE
═══════════════════════════════════════════════════════

Website: www.motionvibe.com
Username: $email
Password: 1234

What it's for: This is where you will pick up sub shifts and sub out shifts you cannot work to get coverage.

═══════════════════════════════════════════════════════
MEMBERSHIP (TRAINERIZE)
═══════════════════════════════════════════════════════

CHECK YOUR EMAIL (including spam folder) - You should have received an email from Trainerize with setup instructions.

Setup steps:
1. Find the Trainerize email and follow the setup instructions
2. Download the membership app
3. Set up your login credentials

What it's for:
- Your barcode for scanning into the gates
- Charging coffeebar drinks or items to your account (add billing in the app)

═══════════════════════════════════════════════════════
COURTHOUSE CONNECT
═══════════════════════════════════════════════════════

Website: employees.courthousefit.com
${isGmail ? '''
Login Method: Click "Sign In With Google"
Account: Use your personal Gmail account and password
''' : '''
Email: $email
Temporary Password: CourthouseConnect1977!

⚠️ IMPORTANT: You will be prompted to change your password on first login.
'''}
What it's for:
- Employee forms (uniform, CPR, benefits, etc.)
- Company news and updates
- Resources and information

═══════════════════════════════════════════════════════
REQUIRED: NEW EMPLOYEE CPR CLASS
═══════════════════════════════════════════════════════

You will need to complete the new employee CPR class. Please register here:
https://employees.courthousefit.com/emp-forms/cpr/

═══════════════════════════════════════════════════════

Questions or need help?
Please don't hesitate to reach out to your manager or the HR team.

---
This is an automated welcome email from Courthouse Connect.
''';
  }
}

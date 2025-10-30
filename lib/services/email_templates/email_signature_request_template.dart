import '../email_service.dart';

/// Email template for requesting an email signature to be created
class EmailSignatureRequestTemplate extends EmailTemplate {
  final String firstName;
  final String lastName;
  final String email;
  final String? phone;
  final String? jobTitle;

  EmailSignatureRequestTemplate({
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phone,
    this.jobTitle,
  });

  @override
  String get subject => 'Email Signature Request - $firstName $lastName';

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
      color: #333;
      max-width: 600px;
      margin: 0 auto;
      padding: 20px;
    }
    .header {
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
      color: white;
      padding: 30px;
      border-radius: 10px 10px 0 0;
      text-align: center;
    }
    .header h1 {
      margin: 0;
      font-size: 24px;
    }
    .content {
      background: #f8f9fa;
      padding: 30px;
      border-radius: 0 0 10px 10px;
    }
    .info-card {
      background: white;
      border-left: 4px solid #667eea;
      padding: 20px;
      margin: 20px 0;
      border-radius: 5px;
      box-shadow: 0 2px 4px rgba(0,0,0,0.1);
    }
    .info-row {
      display: flex;
      margin: 10px 0;
      padding: 8px 0;
      border-bottom: 1px solid #e9ecef;
    }
    .info-row:last-child {
      border-bottom: none;
    }
    .info-label {
      font-weight: 600;
      color: #495057;
      min-width: 120px;
    }
    .info-value {
      color: #212529;
    }
    .footer {
      text-align: center;
      margin-top: 30px;
      padding-top: 20px;
      border-top: 2px solid #dee2e6;
      color: #6c757d;
      font-size: 14px;
    }
    .highlight {
      background-color: #fff3cd;
      padding: 2px 6px;
      border-radius: 3px;
    }
  </style>
</head>
<body>
  <div class="header">
    <h1>📧 Email Signature Request</h1>
  </div>

  <div class="content">
    <p>Hello,</p>

    <p>A new employee has been added to Courthouse Connect and requires an email signature. Please create an email signature with the following details:</p>

    <div class="info-card">
      <h3 style="margin-top: 0; color: #667eea;">Employee Information</h3>

      <div class="info-row">
        <div class="info-label">Name:</div>
        <div class="info-value"><strong>$firstName $lastName</strong></div>
      </div>

      <div class="info-row">
        <div class="info-label">Email:</div>
        <div class="info-value"><span class="highlight">$email</span></div>
      </div>

      ${phone != null ? '''
      <div class="info-row">
        <div class="info-label">Phone:</div>
        <div class="info-value">$phone</div>
      </div>
      ''' : ''}

      ${jobTitle != null ? '''
      <div class="info-row">
        <div class="info-label">Job Title:</div>
        <div class="info-value">$jobTitle</div>
      </div>
      ''' : ''}
    </div>

    <p style="background-color: #e7f3ff; padding: 15px; border-radius: 5px; border-left: 4px solid #0066cc;">
      <strong>Action Required:</strong> Please design and set up the email signature for this employee following the standard company template.
    </p>

    <div class="footer">
      <p>This is an automated notification from Courthouse Connect.</p>
      <p style="font-size: 12px; color: #adb5bd;">Generated on ${_formatDate(DateTime.now())}</p>
    </div>
  </div>
</body>
</html>
''';
  }

  String _buildTextBody() {
    return '''
EMAIL SIGNATURE REQUEST

A new employee has been added to Courthouse Connect and requires an email signature.

Employee Information:
- Name: $firstName $lastName
- Email: $email
${phone != null ? '- Phone: $phone' : ''}
${jobTitle != null ? '- Job Title: $jobTitle' : ''}

ACTION REQUIRED: Please design and set up the email signature for this employee following the standard company template.

---
This is an automated notification from Courthouse Connect.
Generated on ${_formatDate(DateTime.now())}
''';
  }

  String _formatDate(DateTime date) {
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
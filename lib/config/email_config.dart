/// Email configuration for the application
///
/// SECURITY: API keys are now stored securely in Firebase Secrets
/// Emails are sent via Cloud Functions to prevent exposing credentials in the client app
///
/// Email sending is handled by the following Cloud Functions:
/// - sendWelcomeEmail: Sends welcome email to new employees (with optional CPR section)
/// - sendCPRConfirmationOnRegistration: Auto-sends CPR confirmation emails
///
/// Configuration is managed in Firebase Functions, not in client code
class EmailConfig {
  /// Email address for email signature requests
  static const String emailSignatureRecipient = 'courthousemedia@gmail.com';

  /// Mailgun domain (for reference only, actual sending happens in Cloud Functions)
  static const String domain = 'chconnect.app';

  /// From email address (for reference only)
  static const String fromEmail = 'courtney@chconnect.app';

  /// From name (for reference only)
  static const String fromName = 'Courthouse Connect';

  /// Cloud Functions configuration
  /// Email sending is handled server-side via Firebase Cloud Functions
  /// API keys are stored securely in Firebase Secrets, never exposed to client
  static const bool useCloudFunctions = true;

  /// Check if email service is properly configured
  /// Since we're using Cloud Functions, this always returns true
  static bool get isConfigured => useCloudFunctions;

  /// Get a warning message if not configured
  static String get configurationWarning {
    if (isConfigured) return '';
    return '''
⚠️ Email service is not configured.
Emails are sent via Firebase Cloud Functions.
Contact your system administrator if emails are not being sent.
''';
  }
}

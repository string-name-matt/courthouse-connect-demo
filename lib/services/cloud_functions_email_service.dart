import 'package:cloud_functions/cloud_functions.dart';

/// Email service that uses Firebase Cloud Functions for secure email sending
///
/// This service replaces direct Mailgun API calls to keep API keys secure.
/// All email sending is handled server-side via Firebase Cloud Functions
/// with API keys stored in Firebase Secrets.
class CloudFunctionsEmailService {
  final FirebaseFunctions _functions;

  CloudFunctionsEmailService({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instance;

  /// Sends a welcome email to a new employee
  ///
  /// [firstName]: Employee's first name
  /// [lastName]: Employee's last name
  /// [email]: Employee's email address
  /// [includeCPR]: Whether to include CPR registration section (defaults to true)
  ///
  /// Returns an EmailResult with success status and message
  Future<EmailResult> sendWelcomeEmail({
    required String firstName,
    required String lastName,
    required String email,
    bool includeCPR = true,
  }) async {
    try {
      print('📧 Calling sendWelcomeEmail Cloud Function');
      print('   To: $email');
      print('   Include CPR: $includeCPR');

      final callable = _functions.httpsCallable('sendWelcomeEmail');
      final result = await callable.call({
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'includeCPR': includeCPR,
      });

      final data = result.data as Map<String, dynamic>;
      final success = data['success'] as bool? ?? false;
      final message = data['message'] as String? ?? 'Unknown error';

      if (success) {
        print('✅ Welcome email sent successfully to $email');
        return EmailResult(
          success: true,
          message: message,
          messageId: null,
        );
      } else {
        print('⚠️ Failed to send welcome email: $message');
        return EmailResult(
          success: false,
          message: message,
          errorDetails: 'Cloud Function returned success: false',
        );
      }
    } catch (e, stackTrace) {
      print('❌ Error sending welcome email to $email: $e');
      print('   Stack trace: $stackTrace');

      return EmailResult(
        success: false,
        message: 'Failed to send welcome email: $e',
        errorDetails: e.toString(),
      );
    }
  }

  /// Sends an email using a template (for backward compatibility)
  ///
  /// Currently supports WelcomeEmployeeTemplate
  /// For other templates, consider adding specific Cloud Functions
  Future<EmailResult> sendTemplateEmail({
    required String to,
    required EmailTemplate template,
    List<String>? cc,
    List<String>? bcc,
    String? replyTo,
  }) async {
    // Check if it's a welcome email template
    if (template is WelcomeEmployeeTemplate) {
      return sendWelcomeEmail(
        firstName: template.firstName,
        lastName: template.lastName,
        email: template.email,
        includeCPR: template.includeCPR,
      );
    }

    // For other templates, return an error for now
    return EmailResult(
      success: false,
      message: 'Template type not supported by Cloud Functions email service',
      errorDetails: 'Only WelcomeEmployeeTemplate is currently supported',
    );
  }
}

/// Result of an email send operation
class EmailResult {
  final bool success;
  final String message;
  final String? messageId;
  final String? errorDetails;

  EmailResult({
    required this.success,
    required this.message,
    this.messageId,
    this.errorDetails,
  });
}

/// Base class for email templates
abstract class EmailTemplate {
  String get subject;
  String? get textBody => null;
}

/// Welcome email template for new employees
class WelcomeEmployeeTemplate extends EmailTemplate {
  final String firstName;
  final String lastName;
  final String email;
  final bool includeCPR;

  WelcomeEmployeeTemplate({
    required this.firstName,
    required this.lastName,
    required this.email,
    this.includeCPR = true,
  });

  @override
  String get subject => 'Welcome to Courthouse Connect - Your Login Information';

  @override
  String? get textBody => null; // HTML is generated server-side
}

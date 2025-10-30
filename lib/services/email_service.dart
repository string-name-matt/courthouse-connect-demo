import 'dart:convert';

import 'package:http/http.dart' as http;

/// Configuration for Mailgun email service
class MailgunConfig {
  final String apiKey;
  final String domain;
  final String fromEmail;
  final String fromName;

  const MailgunConfig({
    required this.apiKey,
    required this.domain,
    required this.fromEmail,
    required this.fromName,
  });

  /// Placeholder configuration - DO NOT USE IN PRODUCTION
  /// All emails should be sent via Cloud Functions for security
  /// This service is deprecated and kept only for reference
  @Deprecated('Use CloudFunctionsEmailService instead. API keys should never be in client code.')
  static MailgunConfig get placeholder => const MailgunConfig(
        apiKey: 'DEPRECATED_DO_NOT_USE',
        domain: 'chconnect.app',
        fromEmail: 'courtney@chconnect.app',
        fromName: 'Courthouse Connect',
      );
}

/// Email service using Mailgun
class EmailService {
  final MailgunConfig config;

  EmailService({MailgunConfig? config})
      : config = config ?? MailgunConfig.placeholder;

  /// Sends an email using Mailgun API
  ///
  /// [to]: Recipient email address
  /// [subject]: Email subject line
  /// [htmlBody]: HTML content of the email
  /// [textBody]: Plain text version of the email (optional)
  /// [cc]: CC recipients (optional)
  /// [bcc]: BCC recipients (optional)
  /// [replyTo]: Reply-to email address (optional)
  Future<EmailResult> sendEmail({
    required String to,
    required String subject,
    required String htmlBody,
    String? textBody,
    List<String>? cc,
    List<String>? bcc,
    String? replyTo,
  }) async {
    try {
      // Prepare the request
      final uri =
          Uri.parse('https://api.mailgun.net/v3/${config.domain}/messages');

      final request = http.MultipartRequest('POST', uri);

      // Add authentication
      final credentials = base64Encode(utf8.encode('api:${config.apiKey}'));
      request.headers['Authorization'] = 'Basic $credentials';

      // Add email fields
      request.fields['from'] = '${config.fromName} <${config.fromEmail}>';
      request.fields['to'] = to;
      request.fields['subject'] = subject;
      request.fields['html'] = htmlBody;

      if (textBody != null) {
        request.fields['text'] = textBody;
      }

      if (cc != null && cc.isNotEmpty) {
        request.fields['cc'] = cc.join(',');
      }

      if (bcc != null && bcc.isNotEmpty) {
        request.fields['bcc'] = bcc.join(',');
      }

      if (replyTo != null) {
        request.fields['h:Reply-To'] = replyTo;
      }

      // Send the request
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final responseData = jsonDecode(responseBody);
        print('✅ Email sent successfully to $to');
        print('   Message ID: ${responseData['id']}');

        return EmailResult(
          success: true,
          message: 'Email sent successfully',
          messageId: responseData['id'],
        );
      } else {
        print('❌ Failed to send email to $to');
        print('   Status: ${response.statusCode}');
        print('   Response: $responseBody');

        return EmailResult(
          success: false,
          message: 'Failed to send email: ${response.statusCode}',
          errorDetails: responseBody,
        );
      }
    } catch (e, stackTrace) {
      print('❌ Error sending email to $to: $e');
      print('   Stack trace: $stackTrace');

      return EmailResult(
        success: false,
        message: 'Error sending email: $e',
        errorDetails: e.toString(),
      );
    }
  }

  /// Sends an email using a template
  Future<EmailResult> sendTemplateEmail({
    required String to,
    required EmailTemplate template,
    List<String>? cc,
    List<String>? bcc,
    String? replyTo,
  }) async {
    return sendEmail(
      to: to,
      subject: template.subject,
      htmlBody: template.htmlBody,
      textBody: template.textBody,
      cc: cc,
      bcc: bcc,
      replyTo: replyTo,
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

  String get htmlBody;

  String? get textBody => null;
}

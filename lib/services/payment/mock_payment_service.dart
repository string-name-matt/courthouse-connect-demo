import 'dart:math';
import 'payment_models.dart';
import 'payment_service.dart';

/// Mock Payment Service - Simulates Authorize.net API for testing
///
/// This service provides realistic payment processing simulation without
/// making actual API calls. Perfect for development and testing.
///
/// TEST CARD NUMBERS (Authorize.net standard test cards):
/// ✅ SUCCESS:
///   • 4111 1111 1111 1111 (Visa)
///   • 5424 0000 0000 0015 (Mastercard)
///   • 3782 822463 10005 (Amex)
///   • 6011 1111 1111 1117 (Discover)
///
/// ❌ FAILURES:
///   • 4000 0000 0000 0002 → Card Declined
///   • 4000 0000 0000 0010 → Insufficient Funds
///   • 4000 0000 0000 0028 → Invalid CVV
///   • 4000 0000 0000 0036 → Expired Card
///   • 4000 0000 0000 0044 → Processing Error
class MockPaymentService extends PaymentService {
  /// Network delay to simulate real API call (milliseconds)
  final int networkDelayMs;

  MockPaymentService({this.networkDelayMs = 1500});

  @override
  Future<PaymentResponse> processPayment(PaymentRequest request) async {
    // Simulate realistic network delay
    await Future.delayed(Duration(milliseconds: networkDelayMs));

    // Validate card number format
    if (!validateCardNumber(request.cardNumber)) {
      return PaymentResponse.error(
        message: 'Invalid card number format',
        errorCode: 'E00003',
      );
    }

    // Validate expiration date
    if (!validateExpiration(request.expirationMonth, request.expirationYear)) {
      return PaymentResponse.error(
        message: 'Card has expired or invalid expiration date',
        errorCode: 'E00004',
      );
    }

    // Validate CVV
    if (!validateCVV(request.cvv, request.cardType)) {
      return PaymentResponse.error(
        message: 'Invalid CVV code',
        errorCode: 'E00005',
      );
    }

    // Check for specific test card behaviors
    final testResult = _getTestCardBehavior(request.cleanedCardNumber);
    if (testResult != null) {
      if (testResult['success'] == true) {
        return PaymentResponse.success(
          transactionId: _generateTransactionId(),
          authCode: _generateAuthCode(),
          amount: request.amount,
          last4: request.last4,
          cardType: request.cardType,
        );
      } else {
        return PaymentResponse.error(
          message: testResult['message'] as String,
          errorCode: testResult['errorCode'] as String,
        );
      }
    }

    // Default: Approve other valid card numbers (90% success rate for realism)
    final random = Random();
    if (random.nextDouble() < 0.9) {
      return PaymentResponse.success(
        transactionId: _generateTransactionId(),
        authCode: _generateAuthCode(),
        amount: request.amount,
        last4: request.last4,
        cardType: request.cardType,
      );
    } else {
      return PaymentResponse.error(
        message: 'Transaction declined by issuing bank',
        errorCode: 'DECLINED',
      );
    }
  }

  /// Get predefined behavior for Authorize.net test cards
  Map<String, dynamic>? _getTestCardBehavior(String cardNumber) {
    final testCards = {
      // SUCCESS CARDS
      '4111111111111111': {'success': true},
      '5424000000000015': {'success': true},
      '378282246310005': {'success': true},
      '6011111111111117': {'success': true},

      // ERROR CARDS - Matching Authorize.net test scenarios
      '4000000000000002': {
        'success': false,
        'message': 'This transaction has been declined',
        'errorCode': '2',
      },
      '4000000000000010': {
        'success': false,
        'message': 'Insufficient funds',
        'errorCode': '3',
      },
      '4000000000000028': {
        'success': false,
        'message': 'Invalid CVV code provided',
        'errorCode': '27',
      },
      '4000000000000036': {
        'success': false,
        'message': 'Card has expired',
        'errorCode': '8',
      },
      '4000000000000044': {
        'success': false,
        'message': 'A system error occurred while processing your request',
        'errorCode': 'E00007',
      },
    };

    return testCards[cardNumber];
  }

  /// Generate realistic transaction ID (mimics Authorize.net format)
  String _generateTransactionId() {
    final random = Random();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomPart = random.nextInt(999999).toString().padLeft(6, '0');
    return 'MOCK$timestamp$randomPart';
  }

  /// Generate realistic authorization code (6 alphanumeric characters)
  String _generateAuthCode() {
    final random = Random();
    final chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
  }
}
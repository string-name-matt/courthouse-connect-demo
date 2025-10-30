import 'payment_models.dart';

/// Abstract payment service interface
/// Allows swapping between mock and real payment processors without changing app code
abstract class PaymentService {
  /// Process a payment transaction
  /// Returns PaymentResponse with transaction details or error information
  Future<PaymentResponse> processPayment(PaymentRequest request);

  /// Validate card number using Luhn algorithm
  bool validateCardNumber(String cardNumber) {
    final cleaned = cardNumber.replaceAll(RegExp(r'\s+'), '');

    if (cleaned.isEmpty || cleaned.length < 13 || cleaned.length > 19) {
      return false;
    }

    // Luhn algorithm
    int sum = 0;
    bool alternate = false;

    for (int i = cleaned.length - 1; i >= 0; i--) {
      int digit = int.tryParse(cleaned[i]) ?? 0;

      if (alternate) {
        digit *= 2;
        if (digit > 9) {
          digit -= 9;
        }
      }

      sum += digit;
      alternate = !alternate;
    }

    return sum % 10 == 0;
  }

  /// Format card number with spaces (4 digits at a time)
  String formatCardNumber(String input) {
    final cleaned = input.replaceAll(RegExp(r'\s+'), '');
    final buffer = StringBuffer();

    for (int i = 0; i < cleaned.length; i++) {
      if (i > 0 && i % 4 == 0) {
        buffer.write(' ');
      }
      buffer.write(cleaned[i]);
    }

    return buffer.toString();
  }

  /// Validate CVV (3 or 4 digits)
  bool validateCVV(String cvv, CardType cardType) {
    if (cvv.isEmpty) return false;

    // Amex uses 4 digits, others use 3
    final expectedLength = cardType == CardType.amex ? 4 : 3;
    return cvv.length == expectedLength && int.tryParse(cvv) != null;
  }

  /// Validate expiration date
  bool validateExpiration(String month, String year) {
    final monthInt = int.tryParse(month);
    final yearInt = int.tryParse(year);

    if (monthInt == null || yearInt == null) return false;
    if (monthInt < 1 || monthInt > 12) return false;

    final now = DateTime.now();
    final expDate = DateTime(yearInt, monthInt + 1, 0); // Last day of month

    return expDate.isAfter(now);
  }
}
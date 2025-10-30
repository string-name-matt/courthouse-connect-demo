/// Payment service models and enums
library;

/// Card types supported by the payment processor
enum CardType {
  visa,
  mastercard,
  amex,
  discover,
  unknown;

  String get displayName {
    switch (this) {
      case CardType.visa:
        return 'Visa';
      case CardType.mastercard:
        return 'Mastercard';
      case CardType.amex:
        return 'American Express';
      case CardType.discover:
        return 'Discover';
      case CardType.unknown:
        return 'Unknown';
    }
  }

  /// Detect card type from card number
  static CardType fromCardNumber(String cardNumber) {
    final cleaned = cardNumber.replaceAll(RegExp(r'\s+'), '');

    if (cleaned.startsWith('4')) {
      return CardType.visa;
    } else if (RegExp(r'^5[1-5]').hasMatch(cleaned)) {
      return CardType.mastercard;
    } else if (RegExp(r'^3[47]').hasMatch(cleaned)) {
      return CardType.amex;
    } else if (RegExp(r'^6(?:011|5)').hasMatch(cleaned)) {
      return CardType.discover;
    }

    return CardType.unknown;
  }
}

/// Payment request containing card and billing information
class PaymentRequest {
  final double amount;
  final String cardNumber;
  final String expirationMonth;
  final String expirationYear;
  final String cvv;
  final String cardholderName;
  final BillingAddress billingAddress;
  final String description;
  final Map<String, dynamic>? metadata;

  PaymentRequest({
    required this.amount,
    required this.cardNumber,
    required this.expirationMonth,
    required this.expirationYear,
    required this.cvv,
    required this.cardholderName,
    required this.billingAddress,
    required this.description,
    this.metadata,
  });

  /// Get cleaned card number (no spaces)
  String get cleanedCardNumber => cardNumber.replaceAll(RegExp(r'\s+'), '');

  /// Get card type
  CardType get cardType => CardType.fromCardNumber(cardNumber);

  /// Get last 4 digits of card
  String get last4 => cleanedCardNumber.substring(cleanedCardNumber.length - 4);

  /// Convert to JSON for API calls
  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'cardNumber': cleanedCardNumber,
      'expirationMonth': expirationMonth,
      'expirationYear': expirationYear,
      'cvv': cvv,
      'cardholderName': cardholderName,
      'billingAddress': billingAddress.toJson(),
      'description': description,
      'metadata': metadata,
    };
  }
}

/// Billing address for payment processing
class BillingAddress {
  final String street;
  final String? street2;
  final String city;
  final String state;
  final String zipCode;
  final String country;

  BillingAddress({
    required this.street,
    this.street2,
    required this.city,
    required this.state,
    required this.zipCode,
    this.country = 'US',
  });

  Map<String, dynamic> toJson() {
    return {
      'street': street,
      if (street2 != null) 'street2': street2,
      'city': city,
      'state': state,
      'zipCode': zipCode,
      'country': country,
    };
  }
}

/// Payment response from processor
class PaymentResponse {
  final bool success;
  final String? transactionId;
  final String? authCode;
  final String? message;
  final String? errorCode;
  final DateTime timestamp;
  final double? amount;
  final String? last4;
  final CardType? cardType;

  PaymentResponse({
    required this.success,
    this.transactionId,
    this.authCode,
    this.message,
    this.errorCode,
    required this.timestamp,
    this.amount,
    this.last4,
    this.cardType,
  });

  /// Create success response
  factory PaymentResponse.success({
    required String transactionId,
    required String authCode,
    required double amount,
    required String last4,
    required CardType cardType,
  }) {
    return PaymentResponse(
      success: true,
      transactionId: transactionId,
      authCode: authCode,
      message: 'Payment processed successfully',
      timestamp: DateTime.now(),
      amount: amount,
      last4: last4,
      cardType: cardType,
    );
  }

  /// Create error response
  factory PaymentResponse.error({
    required String message,
    String? errorCode,
  }) {
    return PaymentResponse(
      success: false,
      message: message,
      errorCode: errorCode,
      timestamp: DateTime.now(),
    );
  }

  /// Create from JSON (for API responses)
  factory PaymentResponse.fromJson(Map<String, dynamic> json) {
    return PaymentResponse(
      success: json['success'] as bool,
      transactionId: json['transactionId'] as String?,
      authCode: json['authCode'] as String?,
      message: json['message'] as String?,
      errorCode: json['errorCode'] as String?,
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
      amount: json['amount'] as double?,
      last4: json['last4'] as String?,
      cardType: json['cardType'] != null
          ? CardType.values.firstWhere(
              (e) => e.name == json['cardType'],
              orElse: () => CardType.unknown,
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'transactionId': transactionId,
      'authCode': authCode,
      'message': message,
      'errorCode': errorCode,
      'timestamp': timestamp.toIso8601String(),
      'amount': amount,
      'last4': last4,
      'cardType': cardType?.name,
    };
  }
}

/// Custom exception for payment errors
class PaymentException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  PaymentException(this.message, {this.code, this.originalError});

  @override
  String toString() => 'PaymentException: $message${code != null ? ' (Code: $code)' : ''}';
}
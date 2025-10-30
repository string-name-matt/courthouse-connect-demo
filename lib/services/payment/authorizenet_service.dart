import 'dart:convert';
import 'package:cloud_functions/cloud_functions.dart';
import 'payment_models.dart';
import 'payment_service.dart';

/// Real Authorize.net Payment Service
///
/// Processes payments through Authorize.net API via Firebase Cloud Functions
/// to keep API credentials secure on the server side.

class AuthorizeNetService extends PaymentService {
  final FirebaseFunctions _functions;

  /// Create service with optional region (defaults to us-west1)
  AuthorizeNetService({String? region})
      : _functions = FirebaseFunctions.instanceFor(
          region: region ?? 'us-west1',
        );

  @override
  Future<PaymentResponse> processPayment(PaymentRequest request) async {
    try {
      // Client-side validation before making API call
      if (!validateCardNumber(request.cardNumber)) {
        return PaymentResponse.error(
          message: 'Invalid card number',
          errorCode: 'VALIDATION_ERROR',
        );
      }

      if (!validateExpiration(request.expirationMonth, request.expirationYear)) {
        return PaymentResponse.error(
          message: 'Invalid or expired card',
          errorCode: 'VALIDATION_ERROR',
        );
      }

      if (!validateCVV(request.cvv, request.cardType)) {
        return PaymentResponse.error(
          message: 'Invalid CVV code',
          errorCode: 'VALIDATION_ERROR',
        );
      }

      // Call Firebase Cloud Function to process payment securely
      final callable = _functions.httpsCallable('processAuthorizeNetPayment');
      final result = await callable.call<Map<String, dynamic>>({
        'amount': request.amount,
        'cardNumber': request.cleanedCardNumber,
        'expirationMonth': request.expirationMonth,
        'expirationYear': request.expirationYear,
        'cvv': request.cvv,
        'cardholderName': request.cardholderName,
        'billingAddress': request.billingAddress.toJson(),
        'description': request.description,
        'metadata': request.metadata,
      });

      // Parse response from cloud function
      final data = result.data;
      if (data == null) {
        throw PaymentException(
          'No response from payment processor',
          code: 'NO_RESPONSE',
        );
      }

      return PaymentResponse.fromJson(data);
    } on FirebaseFunctionsException catch (e) {
      // Handle Firebase Functions errors
      return PaymentResponse.error(
        message: e.message ?? 'Payment processing failed',
        errorCode: e.code,
      );
    } catch (e) {
      // Handle unexpected errors
      return PaymentResponse.error(
        message: 'An unexpected error occurred: ${e.toString()}',
        errorCode: 'UNKNOWN_ERROR',
      );
    }
  }

  /// Test the connection to payment processor
  /// Returns true if credentials are configured correctly
  Future<bool> testConnection() async {
    try {
      final callable = _functions.httpsCallable('testAuthorizeNetConnection');
      final result = await callable.call<Map<String, dynamic>>();
      return result.data?['success'] == true;
    } catch (e) {
      return false;
    }
  }
}
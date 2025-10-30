// lib/services/google_auth_service.dart

@JS('google.accounts.oauth2')
library google_auth;

import 'dart:async';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:js/js.dart'; // ✅ REQUIRED for @JS, @anonymous

final _clientId = dotenv.env['GOOGLE_CLIENT_ID'] ?? '';

const _scopes = [
  'https://www.googleapis.com/auth/drive.file',
  'https://www.googleapis.com/auth/drive.metadata.readonly',
];

/// GSI JS interop class for creating the token client
@JS('initTokenClient')
external TokenClient initTokenClient(TokenClientConfig config);

@JS()
@anonymous
class TokenClientConfig {
  external factory TokenClientConfig({
    required String client_id,
    required String scope,
    required void Function(TokenResponse) callback,
  });

  external String get client_id;

  external String get scope;

  external void Function(TokenResponse) get callback;
}

@JS()
@anonymous
class TokenResponse {
  external String? get access_token;

  external String? get error;
}

@JS()
@anonymous
class TokenClient {
  external void requestAccessToken();
}

class GoogleAuthService {
  /// Requests an OAuth2 access token using Google Identity Services.
  static Future<String?> requestAccessToken() {
    final completer = Completer<String?>();

    final client = initTokenClient(
      TokenClientConfig(
        client_id: _clientId,
        scope: _scopes.join(' '),
        callback: allowInterop((TokenResponse resp) {
          if (resp.error != null) {
            completer.completeError(resp.error!);
          } else {
            completer.complete(resp.access_token);
          }
        }),
      ),
    );

    client.requestAccessToken();
    return completer.future;
  }

  /// Returns an HTTP client that injects the token into each request
  static http.Client authClient(String token) => _AccessTokenClient(token);
}

class _AccessTokenClient extends http.BaseClient {
  final String _token;
  final http.Client _inner = http.Client();

  _AccessTokenClient(this._token);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['Authorization'] = 'Bearer $_token';
    return _inner.send(request);
  }
}

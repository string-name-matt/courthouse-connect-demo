import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/google_auth_service.dart';
import '../services/google_drive_service.dart';

final driveServiceProvider = Provider<GoogleDriveService>((ref) {
  // You should already have the accessToken available by now
  final client = GoogleAuthService.authClient('<cached token>');
  return GoogleDriveService(client);
});

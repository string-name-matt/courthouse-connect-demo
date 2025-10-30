import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/providers/user_provider.dart';
import '../models/user_model.dart';

class UserUtils {
  /// Safe way to get the current user
  static Future<UserModel?> getCurrentUser(WidgetRef ref) async {
    try {
      final user = await ref.read(userDataProvider.future);
      return user;
    } catch (e) {
      print('UserUtils.getCurrentUser error: $e');
      return null;
    }
  }
}

import 'package:cloud_functions/cloud_functions.dart';

class AdminUsersApi {
  final _functions = FirebaseFunctions.instance;

  Future<Map<String, dynamic>> provisionOrCreateUser({
    required String email,
    String? displayName,
    Map<String, dynamic>? fields,
  }) async {
    final res = await _functions.httpsCallable('provisionOrCreateUser').call({
      'email': email,
      if (displayName != null) 'displayName': displayName,
      'fields': fields ?? {},
    });
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> adminUpdateUserEmail({
    required String uid,
    required String newEmail,
    List<String> aliasEmails = const [],
  }) async {
    await _functions.httpsCallable('adminUpdateUserEmail').call({
      'uid': uid,
      'newEmail': newEmail,
      'aliasEmails': aliasEmails,
    });
  }
}
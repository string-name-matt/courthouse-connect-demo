import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/authorized_users_repo.dart';

final firebaseUserProvider = StreamProvider<User?>(
  (ref) => FirebaseAuth.instance.authStateChanges(),
);

final userProfileProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  // Wait until auth state stabilizes at least once
  final _ = await ref.watch(firebaseUserProvider.future);
  final repo = AuthorizedUsersRepo();
  return repo.fetchCurrentUserProfile();
});

T? _readField<T>(AsyncValue<Map<String, dynamic>?> val, String key) {
  return val.maybeWhen(
    data: (m) => (m?[key] is T) ? m![key] as T : null,
    orElse: () => null,
  );
}

final jobTitleProvider = Provider<String?>(
  (ref) => _readField<String>(ref.watch(userProfileProvider), 'jobTitle'),
);

final roleProvider = Provider<String?>(
  (ref) => _readField<String>(ref.watch(userProfileProvider), 'role'),
);

final locationsProvider = Provider<List<dynamic>?>(
  (ref) =>
      _readField<List<dynamic>>(ref.watch(userProfileProvider), 'locations'),
);

final isAdminProvider = Provider<bool>(
  (ref) => (ref.watch(roleProvider) ?? '').toLowerCase() == 'admin',
);

final isStaffProvider = Provider<bool>(
  (ref) {
    final r = (ref.watch(roleProvider) ?? '').toLowerCase();
    return r == 'admin' || r == 'staff';
  },
);

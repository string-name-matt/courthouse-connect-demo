import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/providers/user_provider.dart';
import '../models/user_model.dart';

final appUserProvider = Provider<AppUser>((ref) {
  final userAsync = ref.watch(userDataProvider);
  return AppUser(ref, userAsync);
});

class AppUser {
  final Ref ref;
  final AsyncValue<UserModel?> userAsync;

  AppUser(this.ref, this.userAsync);

  bool get isLoaded => userAsync.hasValue && userAsync.value != null;

  UserModel? get user => userAsync.asData?.value;

  String get fullName =>
      user != null ? "${user!.firstName} ${user!.lastName}" : "Unknown";

  bool get isAdmin => user?.isAdmin ?? false;

  bool get isInstructor => user?.isInstructor ?? false;

  bool get isMarketing => user?.isMarketing ?? false;

  bool get isBetaTester => user?.betaTester ?? false;

  bool get canManageForms => user?.managerForms ?? false;

  bool get isDeveloper => user?.developer ?? false;

  bool get isHrUser => user?.isHrUser ?? false;

  bool get requiresPasswordChange => user?.requiresPasswordChange ?? false;

  List<String> get classesTaught => user?.classesTaught ?? [];

  String get profilePicture => user?.profilePicture ?? '';

  String get email => user?.email ?? '';

  String get jobTitle => user?.jobTitle ?? '';

  Future<List<String>> get jobTitles async {
    final snapshot = await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('jobTitles')
        .get();
    return snapshot.docs.map((doc) => doc.data()['name'] as String).toList();
  }
}

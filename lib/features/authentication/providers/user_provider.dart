import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/user_model.dart';
import '../../../services/authorized_users_repo.dart';
import '../../../utils/fcm_utils.dart';
import 'auth_provider.dart';

final userDataProvider = FutureProvider<UserModel?>((ref) async {
  try {
    var user = await ref.watch(authStateProvider.future);

    if (user != null) {
      // Refresh user data
      await user.reload();
      user = FirebaseAuth.instance.currentUser!;
      final email = user.email;

      final repo = AuthorizedUsersRepo();
      final profileData = await repo.fetchCurrentUserProfile();

      if (profileData == null) {
        // ✅ Immediately sign out unauthorized users
        await FirebaseAuth.instance.signOut();
        return null; // Return null since they're unauthorized
      }

      // Create UserModel directly from profile data
      var userData = UserModel(
        id: user.uid,
        firstName: profileData['firstName'] ?? '',
        lastName: profileData['lastName'] ?? '',
        phone: _parsePhoneNumber(profileData['phone']),
        email: profileData['email'] ?? '',
        jobTitle: profileData['jobTitle'] ?? '',
        dob: profileData['dob'],
        businessId: profileData['businessId'] ?? '',
        benefitTier: profileData['benefitTier'] ?? '',
        isActive: profileData['isActive'] ?? false,
        needsUpdate: profileData['needsUpdate'] ?? false,
        isInstructor: profileData['isInstructor'] ?? false,
        employeeNumber: _parseEmployeeNumber(profileData['employeeNumber']),
        profilePictureUrl: profileData['profilePictureUrl'] ?? '',
        club: profileData['club'],
        isAdmin: profileData['isAdmin'] ?? false,
        requiresPasswordChange: profileData['requiresPasswordChange'] ?? false,
        developer: profileData['isDeveloper'] ?? false,
        isClubDirector: profileData['isClubDirector'] ?? false,
        managerForms: profileData['managerForms'] ?? false,
        hireDate: profileData['hireDate'],
        lastActiveTime: _parseLastActiveTime(profileData['lastActiveTime']),
        classesTaught: (profileData['classesTaught'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        fcmToken: profileData['fcmToken'] as String?,
        isMarketing: profileData['isMarketing'] ?? false,
        betaTester: profileData['betaTester'] ?? false,
        elevatePhone: profileData['elevatePhone'] as String?,
        elevateExtension: profileData['elevateExtension'] as String?,
        isFloater: profileData['isFloater'] ?? false,
      );

      // ✅ Ensure profile picture is set correctly
      if ((userData.profilePictureUrl.isEmpty)) {
        String? photoURL = user.photoURL;
        if (photoURL == null || photoURL.isEmpty) {
          for (var userInfo in user.providerData) {
            if (userInfo.photoURL != null && userInfo.photoURL!.isNotEmpty) {
              photoURL = userInfo.photoURL;
              break;
            }
          }
        }

        if (photoURL != null && photoURL.isNotEmpty) {
          // Update userData locally
          userData = UserModel(
            id: userData.id,
            firstName: userData.firstName,
            lastName: userData.lastName,
            dob: userData.dob,
            phone: userData.phone,
            email: userData.email,
            jobTitle: userData.jobTitle,
            profilePictureUrl: photoURL,
            businessId: userData.businessId,
            benefitTier: userData.benefitTier,
            employeeNumber: userData.employeeNumber,
            isActive: userData.isActive,
            needsUpdate: userData.needsUpdate,
            isInstructor: userData.isInstructor,
            isAdmin: userData.isAdmin,
            requiresPasswordChange: userData.requiresPasswordChange,
            developer: userData.developer,
            isClubDirector: userData.isClubDirector,
            club: userData.club,
            managerForms: userData.managerForms,
            hireDate: userData.hireDate,
            lastActiveTime: userData.lastActiveTime,
            classesTaught: userData.classesTaught,
            isMarketing: userData.isMarketing,
            betaTester: userData.betaTester,
          );

          // ✅ Persist the updated profile picture URL to Firestore
          final repo = AuthorizedUsersRepo();
          await repo.upsertUserProfile(
            user.uid,
            {'profilePictureUrl': photoURL},
          );
        }
      }

      // Initialize FCM for the user after confirming they are authorized
      await FCMUtils.initializeFCM(email!.toLowerCase());

      return userData;
    } else {
      print('User is not authenticated.');
      return null; // Return null if no user is authenticated
    }
  } catch (e) {
    print('Error in userDataProvider: $e');
    return null; // Return null in case of any error
  }
});

final allUsersProvider = FutureProvider<List<UserModel>>((ref) async {
  final snapshot = await FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness') // 🔹 Make this dynamic later
      .collection('authorized_users')
      .get();

  return snapshot.docs.map((doc) => UserModel.fromDocument(doc)).toList();
});

// Admin Provider
final isAdminProvider = Provider<bool>((ref) {
  final userData = ref.watch(userDataProvider).value;
  return userData?.isAdmin ?? false;
});

final isClubDirector = Provider<bool>((ref) {
  final userData = ref.watch(userDataProvider).value;
  return userData?.isClubDirector ?? false;
});

// Developer Provider
final isDeveloperProvider = Provider<bool>((ref) {
  final userData = ref.watch(userDataProvider).value;
  return userData?.developer ?? false; // Reads from isDeveloper field in Firestore
});

// Helper methods for parsing user data
int _parseEmployeeNumber(dynamic value) {
  if (value is int) {
    return value;
  } else if (value is String) {
    return int.tryParse(value) ?? 0;
  } else {
    return 0;
  }
}

String _parsePhoneNumber(dynamic value) {
  if (value == null) return '';
  if (value is String) {
    return value;
  } else if (value is int) {
    return value.toString();
  } else {
    return value.toString();
  }
}

DateTime? _parseLastActiveTime(dynamic raw) {
  if (raw == null) return null;
  if (raw is Timestamp) {
    return raw.toDate();
  }
  if (raw is String) {
    try {
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }
  return null;
}

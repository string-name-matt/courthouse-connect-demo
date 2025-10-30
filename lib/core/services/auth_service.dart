import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../services/authorized_users_repo.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final AuthorizedUsersRepo _userRepo = AuthorizedUsersRepo();
  static const String businessId = 'courthouse_club_fitness';

  Stream<User?> get userChanges => _auth.authStateChanges();

  Future<void> signIn(String email, String password) async {
    try {
      print("ℹ️ Attempting sign-in for: $email");

      final userCredential = await _auth.signInWithEmailAndPassword(
          email: email, password: password);

      final user = userCredential.user;
      if (user == null) {
        print("❌ Error: User is null after sign-in.");
        return;
      }

      print("✅ User signed in: ${user.email}");
      
      // Check if the user account is active
      await _validateActiveUser(user);
      
      await _updateLastActiveTime(user);
    } catch (e) {
      print("❌ Error signing in: $e");
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb) {
      await GoogleSignIn().signOut();
    }
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signInWithCredential(AuthCredential credential) async {
    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user;
    if (user != null) {
      // Check if the user account is active
      await _validateActiveUser(user);
      
      await _updateLastActiveTime(user);
    }
  }

  Future<void> _validateActiveUser(User user) async {
    try {
      print("ℹ️ Checking if user account is active for: ${user.email}");

      // First try to get user profile by UID
      final profile = await _userRepo.fetchCurrentUserProfile(businessId: businessId);
      
      if (profile == null) {
        // User not found in authorized users - sign them out and throw error
        await _auth.signOut();
        throw FirebaseAuthException(
          code: 'account-not-found',
          message: 'This account is not authorized to access the system. Please contact your administrator.',
        );
      }

      // Check if the account is active
      final isActive = profile['isActive'] ?? true; // Default to true for legacy records
      
      if (!isActive) {
        // User account is archived - sign them out and throw error
        await _auth.signOut();
        throw FirebaseAuthException(
          code: 'account-disabled',
          message: 'This account has been deactivated. Please contact your administrator if you believe this is a mistake.',
        );
      }
      
      print("✅ User account is active for ${user.email}");
    } catch (e) {
      print("❌ Error validating active user: $e");
      rethrow;
    }
  }

  Future<void> _updateLastActiveTime(User user) async {
    try {
      print("ℹ️ Attempting to update lastActiveTime for: ${user.email} (UID: ${user.uid})");

      final data = {
        'lastActiveTime': FieldValue.serverTimestamp(),
      };
      
      await _userRepo.upsertUserProfile(
        user.uid, 
        data,
        legacyEmailLower: user.email?.toLowerCase(),
        businessId: businessId,
      );

      print("✅ lastActiveTime successfully updated for ${user.email} - both UID (${user.uid}) and legacy email documents updated");
    } catch (e) {
      print("❌ Error updating lastActiveTime: $e");
      // Add more specific error details
      print("❌ Failed for user: ${user.email}, UID: ${user.uid}");
    }
  }

  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
    String businessId = 'courthouse_club_fitness',
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No current user found',
      );
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);

    final data = {'requiresPasswordChange': false};
    await _userRepo.upsertUserProfile(
      user.uid,
      data,
      legacyEmailLower: email.toLowerCase(),
      businessId: businessId,
    );
  }
}

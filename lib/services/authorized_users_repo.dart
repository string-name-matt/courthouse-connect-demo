import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authorizedUsersRepoProvider = Provider<AuthorizedUsersRepo>((ref) {
  return AuthorizedUsersRepo();
});

class AuthorizedUsersRepo {
  static const bool dualWriteDuringMigration = false;
  static const String defaultBusinessId = 'courthouse_club_fitness';
  
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  Future<Map<String, dynamic>?> fetchCurrentUserProfile({
    String businessId = defaultBusinessId,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    
    try {
      final uidDoc = await _userDocByUid(user.uid, businessId).get();
      if (uidDoc.exists) {
        return uidDoc.data() as Map<String, dynamic>?;
      }
      
      if (user.email != null) {
        final legacyDoc = await _userDocByEmail(user.email!.toLowerCase(), businessId).get();
        if (legacyDoc.exists) {
          return legacyDoc.data() as Map<String, dynamic>?;
        }
      }
      
      return null;
    } catch (e) {
      print('Error fetching user profile: $e');
      return null;
    }
  }
  
  Future<void> upsertUserProfile(
    String uid, 
    Map<String, dynamic> data, {
    String? legacyEmailLower,
    String businessId = defaultBusinessId,
  }) async {
    try {
      print('ℹ️ Upserting user profile for UID: $uid, legacyEmail: $legacyEmailLower');
      
      final batch = _firestore.batch();
      
      // Always update UID-based document
      final uidDocRef = _userDocByUid(uid, businessId);
      batch.set(uidDocRef, data, SetOptions(merge: true));
      print('ℹ️ Adding UID document to batch: ${uidDocRef.path}');
      
      // Update legacy email document if provided and dual write is enabled
      if (legacyEmailLower != null && dualWriteDuringMigration) {
        final emailDocRef = _userDocByEmail(legacyEmailLower, businessId);
        batch.set(emailDocRef, data, SetOptions(merge: true));
        print('ℹ️ Adding legacy email document to batch: ${emailDocRef.path}');
      }
      
      await batch.commit();
      print('✅ Successfully committed batch write for user profile update');
    } catch (e) {
      print('❌ Error upserting user profile: $e');
      print('❌ Failed for UID: $uid, legacyEmail: $legacyEmailLower, businessId: $businessId');
      rethrow;
    }
  }
  
  Future<DocumentSnapshot> getUserProfileByUid(
    String uid, {
    String businessId = defaultBusinessId,
  }) async {
    return await _userDocByUid(uid, businessId).get();
  }
  
  Future<DocumentSnapshot> getUserProfileByEmail(
    String email, {
    String businessId = defaultBusinessId,
  }) async {
    return await _userDocByEmail(email.toLowerCase(), businessId).get();
  }
  
  Future<Map<String, dynamic>?> findUserByEmailField(
    String email, {
    String businessId = defaultBusinessId,
  }) async {
    try {
      // First try to find by querying the email field
      final querySnapshot = await _firestore
          .collection('businesses')
          .doc(businessId)
          .collection('authorized_users')
          .where('email', isEqualTo: email.toLowerCase())
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isNotEmpty) {
        return querySnapshot.docs.first.data();
      }
      
      // Fallback to legacy document ID lookup
      final legacyDoc = await _userDocByEmail(email.toLowerCase(), businessId).get();
      if (legacyDoc.exists) {
        return legacyDoc.data() as Map<String, dynamic>?;
      }
      
      return null;
    } catch (e) {
      print('Error finding user by email field: $e');
      return null;
    }
  }
  
  Future<QuerySnapshot> getAllUsers({
    String businessId = defaultBusinessId,
  }) async {
    return await _firestore
        .collection('businesses')
        .doc(businessId)
        .collection('authorized_users')
        .get();
  }
  
  Future<void> deleteUserProfile(
    String uid, {
    String? legacyEmailLower,
    String businessId = defaultBusinessId,
  }) async {
    try {
      final batch = _firestore.batch();
      
      batch.delete(_userDocByUid(uid, businessId));
      
      if (legacyEmailLower != null && dualWriteDuringMigration) {
        batch.delete(_userDocByEmail(legacyEmailLower, businessId));
      }
      
      await batch.commit();
    } catch (e) {
      print('Error deleting user profile: $e');
      rethrow;
    }
  }
  
  DocumentReference _userDocByUid(String uid, String businessId) {
    return _firestore
        .collection('businesses')
        .doc(businessId)
        .collection('authorized_users')
        .doc(uid);
  }
  
  DocumentReference _userDocByEmail(String emailLower, String businessId) {
    return _firestore
        .collection('businesses')
        .doc(businessId)
        .collection('authorized_users')
        .doc(emailLower);
  }
  
  Stream<DocumentSnapshot> streamUserProfileByUid(
    String uid, {
    String businessId = defaultBusinessId,
  }) {
    return _userDocByUid(uid, businessId).snapshots();
  }
  
  Stream<QuerySnapshot> streamAllUsers({
    String businessId = defaultBusinessId,
  }) {
    return _firestore
        .collection('businesses')
        .doc(businessId)
        .collection('authorized_users')
        .snapshots();
  }
}
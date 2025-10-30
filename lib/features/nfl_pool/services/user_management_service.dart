import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../services/email_alias_lookup.dart';

class UserManagementService {
  static const String businessId = 'courthouse_club_fitness';
  static final CollectionReference usersRef = FirebaseFirestore.instance
      .collection('businesses')
      .doc(businessId)
      .collection('authorized_users');

  /// Finds a user by their email address in the authorized_users collection
  static Future<Map<String, dynamic>?> findUserByEmail(String email) async {
    try {
      final lookup = EmailAliasLookup();
      final userDocRef = await lookup.resolveUserDocRefForEmail(email.toLowerCase().trim());
      // TODO: remove legacy fallback once dualWriteDuringMigration=false
      
      final doc = await userDocRef.get();
      if (doc.exists) {
        return {
          'id': doc.id,
          'data': doc.data(),
        };
      }
      return null;
    } catch (e) {
      debugPrint('Error finding user by email: $e');
      throw Exception('Failed to find user by email: $e');
    }
  }

  /// Adds NFL pool participant flag to user's account (optional optimization)
  static Future<void> flagUserAsNFLParticipant(String userId) async {
    try {
      await usersRef.doc(userId).update({
        'isNFLPoolParticipant': true,
        'nflPoolJoinedAt': FieldValue.serverTimestamp(),
      });
      debugPrint('User $userId flagged as NFL pool participant');
    } catch (e) {
      debugPrint('Error flagging user as NFL participant: $e');
      // Don't throw - this is optional functionality
    }
  }

  /// Removes NFL pool participant flag from user's account
  static Future<void> unflagUserAsNFLParticipant(String userId) async {
    try {
      await usersRef.doc(userId).update({
        'isNFLPoolParticipant': false,
        'nflPoolLeftAt': FieldValue.serverTimestamp(),
      });
      debugPrint('User $userId unflagged as NFL pool participant');
    } catch (e) {
      debugPrint('Error unflagging user as NFL participant: $e');
      // Don't throw - this is optional functionality
    }
  }

  /// Gets basic user info by user ID
  static Future<Map<String, dynamic>?> getUserById(String userId) async {
    try {
      final doc = await usersRef.doc(userId).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>?;
      }
      return null;
    } catch (e) {
      debugPrint('Error getting user by ID: $e');
      throw Exception('Failed to get user by ID: $e');
    }
  }

  /// Validates that a user exists and can be added to NFL pool
  static Future<bool> canUserJoinNFLPool(String email) async {
    try {
      final user = await findUserByEmail(email);
      return user != null;
    } catch (e) {
      debugPrint('Error checking if user can join NFL pool: $e');
      return false;
    }
  }
}
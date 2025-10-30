import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/user_model.dart';
import '../services/email_alias_lookup.dart';

final userByIdProvider =
    FutureProvider.family<UserModel?, String>((ref, userId) async {
  final lookup = EmailAliasLookup();
  
  // If userId looks like an email, resolve to UID first
  DocumentReference<Map<String, dynamic>> docRef;
  if (userId.contains('@')) {
    docRef = await lookup.resolveUserDocRefForEmail(userId.toLowerCase());
    // TODO: remove legacy fallback once dualWriteDuringMigration=false
  } else {
    // Assume it's already a UID
    docRef = FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('authorized_users')
        .doc(userId);
  }

  final doc = await docRef.get();
  if (!doc.exists) return null;
  return UserModel.fromDocument(doc);
});

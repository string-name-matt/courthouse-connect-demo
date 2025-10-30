// lib/features/authentication/providers/all_users_provider.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/user_model.dart';

final allUsersProvider = FutureProvider<List<UserModel>>((ref) async {
  const businessId = 'courthouse_club_fitness'; // Will adjust dynamically after adding more

  final querySnapshot = await FirebaseFirestore.instance
      .collection('businesses')
      .doc(businessId)
      .collection('authorized_users')
      .orderBy('lastName')
      .get();

  // Filter out documents with email-based IDs to prevent duplicates
  // Only keep documents with UID-based IDs (which don't contain '@' symbol)
  final filteredDocs = querySnapshot.docs.where((doc) {
    return !doc.id.contains('@');
  }).toList();

  return filteredDocs.map((doc) => UserModel.fromDocument(doc)).toList();
});

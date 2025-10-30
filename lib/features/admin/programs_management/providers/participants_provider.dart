// lib/features/admin/programs_management/providers/participants_provider.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/providers/user_provider.dart';
import '../models/participant_model.dart';

final participantsProvider =
    StreamProvider.family<List<ParticipantModel>, String>(
        (ref, programId) async* {
  final userAsyncValue =
      await ref.watch(userDataProvider.future); // Fetch the current user data
  final businessId =
      userAsyncValue?.businessId; // Get the business ID from the user model

  yield* FirebaseFirestore.instance
      .collection('businesses')
      .doc(businessId)
      .collection('programs')
      .doc(programId)
      .collection('participants')
      .snapshots()
      .map((snapshot) {
    return snapshot.docs
        .map((doc) => ParticipantModel.fromMap(doc.data(), doc.id))
        .toList();
  });
});

// lib/features/admin/programs_management/providers/programs_provider.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/providers/user_provider.dart';
import '../models/program_model.dart';

final programsProvider = StreamProvider<List<ProgramModel>>((ref) async* {
  final userAsyncValue =
      await ref.watch(userDataProvider.future); // Fetch the current user data
  final businessId = userAsyncValue?.businessId; // Get the business ID

  yield* FirebaseFirestore.instance
      .collection('businesses')
      .doc(businessId)
      .collection('programs')
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map((doc) => ProgramModel.fromFirestore(doc)).toList();
  });
});

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/instructor_model.dart';

final instructorProvider =
    StreamProvider.autoDispose<List<InstructorModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('authorized_users')
      .where('isInstructor', isEqualTo: true)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => InstructorModel.fromFirestore(doc))
          .toList());
});

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/class_instance_model.dart';

final completedClassesProvider =
    StreamProvider.autoDispose<List<ClassInstanceModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('completed_classes')
      .orderBy('startTime', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => ClassInstanceModel.fromFirestore(doc))
          .toList());
});

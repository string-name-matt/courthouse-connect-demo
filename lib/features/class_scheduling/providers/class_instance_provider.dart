import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/class_instance_model.dart';

// Provider for all class instances
final classInstancesProvider =
    StreamProvider.autoDispose<List<ClassInstanceModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('class_instances')
      .orderBy('startTime')
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => ClassInstanceModel.fromFirestore(doc))
          .toList());
});

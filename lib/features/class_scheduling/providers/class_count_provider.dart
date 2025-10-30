import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/class_instance_model.dart';

// Provider for all classes needing a count
final classCountsProvider =
    StreamProvider.autoDispose<List<ClassInstanceModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('class_counts')
      .where('startTime', isLessThan: Timestamp.fromDate(DateTime.now()))
      .orderBy('startTime', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => ClassInstanceModel.fromFirestore(doc))
          .toList());
});

// Provider for classes needing a count (classCount is null)
final missingClassCountsProvider =
    StreamProvider.autoDispose<List<ClassInstanceModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('class_counts')
      .where('classCount', isNull: true)
      .where('startTime', isLessThan: Timestamp.fromDate(DateTime.now()))
      .orderBy('startTime', descending: true)
      .snapshots()
      .handleError((error) {
    // Print the error to the console for easier access to the index creation URL
    print('Firestore Error: $error');
    // Rethrow the error so the UI can handle it
    throw error;
  }).map((snapshot) => snapshot.docs
          .map((doc) => ClassInstanceModel.fromFirestore(doc))
          .toList());
});

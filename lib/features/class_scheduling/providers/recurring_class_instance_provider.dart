// lib/providers/recurring_class_instance_provider.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/recurring_class_instance_model.dart';

final recurringClassInstancesProvider =
    StreamProvider.autoDispose<List<RecurringClassInstanceModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('recurring_class_instances')
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => RecurringClassInstanceModel.fromFirestore(doc))
          .toList());
});

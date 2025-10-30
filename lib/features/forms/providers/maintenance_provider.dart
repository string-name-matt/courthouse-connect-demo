// lib/features/forms/providers/maintenance_provider.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final maintenanceRequestsProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final snapshots = FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('form_submissions')
      .where('formName', isEqualTo: 'Maintenance Request')
      .orderBy('submittedAt', descending: true)
      .snapshots();

  return snapshots.map((snapshot) => snapshot.docs
      .map((doc) => {
            ...doc.data(),
            'id': doc.id, // Needed for deletion
          })
      .toList());
});

final maintenanceRequestCountProvider =
    StreamProvider.family<int, ({bool isAdmin, String? club})>((ref, args) {
  final query = FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('form_submissions')
      .where('formName', isEqualTo: 'Maintenance Request');

  final filteredQuery =
      args.isAdmin ? query : query.where('responses.0', isEqualTo: args.club);

  return filteredQuery.snapshots().map((snapshot) => snapshot.docs.length);
});

// This controls the selected club filter (default is "All")
final maintenanceClubFilterProvider = StateProvider<String>((ref) => 'All');

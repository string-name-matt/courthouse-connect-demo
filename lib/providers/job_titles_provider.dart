// lib/features/admin/providers/job_titles_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final jobTitlesProvider = FutureProvider<List<String>>((ref) async {
  final firestore = FirebaseFirestore.instance;

  // Replace 'courthouse_club_fitness' with your dynamic business ID if needed.
  final snapshot = await firestore
      .collection('businesses')
      .doc('courthouse_club_fitness') // Hardcoded for now; update as needed
      .collection('jobTitles')
      .get();

  // Extract department names from documents and remove duplicates
  List<String> jobTitles = snapshot.docs
      .map((doc) => doc.data()['name'] as String)
      .toSet() // Convert to Set to remove duplicates
      .toList(); // Convert back to List

  return jobTitles;
});

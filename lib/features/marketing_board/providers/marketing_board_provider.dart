import 'package:ch_connect/features/marketing_board/services/marketing_project_service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/marketing_project_model.dart';

final marketingProjectsByStatusProvider = StreamProvider.family
    .autoDispose<List<MarketingProject>, String>((ref, status) async* {
  try {
    final snapshots = MarketingProjectService.projectsRef
        .where('status', isEqualTo: status)
        .orderBy('deadline')
        .snapshots();

    await for (final snapshot in snapshots) {
      yield snapshot.docs.map((doc) => MarketingProject.fromDoc(doc)).toList();
    }
  } catch (e, stack) {
    debugPrint('🔥 Firestore query failed: $e');
    debugPrintStack(stackTrace: stack);
    rethrow;
  }
});

final marketingProjectStreamProvider = StreamProvider.family
    .autoDispose<MarketingProject, String>((ref, projectId) {
  return MarketingProjectService.projectsRef
      .doc(projectId)
      .snapshots()
      .map((doc) => MarketingProject.fromDoc(doc));
});

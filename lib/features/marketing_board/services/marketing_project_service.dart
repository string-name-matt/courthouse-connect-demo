import 'package:cloud_firestore/cloud_firestore.dart';

class MarketingProjectService {
  static final CollectionReference projectsRef = FirebaseFirestore.instance
      .collection(
          '/businesses/courthouse_club_fitness/boards/marketing/projects');

  static Future<void> updateProject(String id, Map<String, dynamic> data) {
    return projectsRef.doc(id).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

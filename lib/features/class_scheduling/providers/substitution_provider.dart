import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final classCollection = FirebaseFirestore.instance
    .collection('businesses')
    .doc('courthouse_club_fitness')
    .collection('classes');
final usersCollection = FirebaseFirestore.instance
    .collection('businesses')
    .doc('courthouse_club_fitness')
    .collection('authorized_users');

/// Provider to fetch all pending sub requests within class documents
final subRequestsProvider = StreamProvider.autoDispose((ref) {
  return classCollection
      .where('subRequested', isEqualTo: true)
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map((doc) => doc.data()).toList();
  });
});

/// Function to create a new sub request stored within the class document
Future<void> createSubRequest({
  required String classId,
  required String instructorId,
}) async {
  final classDoc = await classCollection.doc(classId).get();
  if (!classDoc.exists) return;

  final classData = classDoc.data();
  final eligibleInstructors = classData?['eligibleInstructors'] ?? [];
  final locations = classData?['locations'] ?? [];

  await classCollection.doc(classId).update({
    'subRequested': true,
    'subAcceptedBy': null,
    'subRequestedAt': FieldValue.serverTimestamp(),
  });

  // // Notify only instructors eligible to teach this class
  // final instructorDocs =
  //     await usersCollection.where('email', whereIn: eligibleInstructors).get();
  // for (var doc in instructorDocs.docs) {
  //   await sendNotification(
  //     recipientId: doc.id,
  //     message: 'Sub request available for a class at ${locations.join(', ')}.',
  //     type: 'sub_request',
  //   );
  // }
}

/// Function to accept a sub request
Future<void> acceptSubRequest(String classId, String subInstructorId) async {
  await classCollection.doc(classId).update({
    'subAcceptedBy': subInstructorId,
    'subRequested': false,
  });
}

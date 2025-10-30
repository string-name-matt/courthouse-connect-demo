import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> submitAdditionalMaintenanceInfo({
  required String requestId,
  required String club,
  required String room,
  required String userName,
  required String userRole,
  required String message,
}) async {
  final firestore = FirebaseFirestore.instance;
  final ref = firestore
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('boards')
      .doc('maintenance')
      .collection('requests')
      .doc(requestId);

  final requestSnap = await ref.get();
  final data = requestSnap.data();
  if (data == null) return;

  final previousStatus = data['previousStatus'] ?? 'new';

  await ref.update({
    'status': previousStatus,
    'followUps': FieldValue.arrayUnion([
      {
        'message': '$userName ($userRole) added more info: "$message"',
        'timestamp': FieldValue.serverTimestamp(),
      }
    ]),
  });
}

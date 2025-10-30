import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> markRequestAsComplete(
    Map<String, dynamic> request, String docId) async {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  print("Marking request as complete");

  // Grab required values first
  final submittedBy = request['submittedBy'];
  final String? submittedUid = submittedBy?['uid'];
  final String club = request['club'] ?? 'your club';
  final String room = request['room'] ?? 'a room';

  final requestRef = firestore
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('boards')
      .doc('maintenance')
      .collection('requests')
      .doc(docId);

// Get fresh request snapshot to check if it already notified
  final currentData = await requestRef.get();
  final hasNotified =
      currentData.data()?['hasSentCompletionNotification'] == true;

// Always update status
  await requestRef.update({'status': 'complete'});

  if (submittedUid != null && !hasNotified) {
    await firestore
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('notifications')
        .add({
      'message':
          "Your maintenance request for $room at $club has been completed.",
      'type': 'maintenance_completed',
      'timestamp': FieldValue.serverTimestamp(),
      'recipientIds': [submittedBy?['email']],
      'readBy': [],
      'dismissedBy': [],
      'data': {
        'room': room,
        'club': club,
      },
    });

    await requestRef.update({'hasSentCompletionNotification': true});
  }
}

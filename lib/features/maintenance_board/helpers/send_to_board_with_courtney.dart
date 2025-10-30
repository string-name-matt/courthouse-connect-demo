import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../services/ai/ai_maintenance_formatter.dart';
import '../../../services/email_alias_lookup.dart';

Future<void> sendToBoardWithCourtney({
  required String club,
  required String room,
  required String issue,
  required String requestDocId, // <-- This is the original form submission ID
  String? userNote,
  String imageUrl = '',
  List<String> tags = const [],
  String boardType = 'general',
  Map<String, dynamic>? submittedBy,
  Map<String, dynamic>? reportedBy,
}) async {
  final firestore = FirebaseFirestore.instance;
  final businessRef =
      firestore.collection('businesses').doc('courthouse_club_fitness');

  // 🧠 Fetch formatting rules
  final rulesDoc = await businessRef
      .collection('boards')
      .doc('maintenance')
      .collection('settings')
      .doc('postingRules')
      .get();

  final ruleText = rulesDoc.exists && rulesDoc.data() != null
      ? rulesDoc.data()!['text'] ?? ''
      : "Start with the room name. Keep it under 2 sentences. Highlight any operational impact.";

  // 💬 Generate AI Summary
  String getPromptByBoardType({
    required String boardType,
    required String club,
    required String room,
    required String issue,
    required String? userNote,
    required String ruleText,
  }) {
    switch (boardType) {
      case 'it':
        return '''
You are Courtney, a helpful IT support assistant at a multi-location health club company.

A tech support request has been submitted for the "$room" at "$club":
"$issue"

Additional note: ${userNote ?? "None"}

Your task:
- Write a short, professional summary for the IT Support Board
- Use clear, technical language
- Avoid fluff or user blaming
- Focus on system names, error types, or suspected causes when possible
- Respect the following formatting rule: "$ruleText"
''';
      case 'pool':
        return '''
You are Courtney, the facilities assistant for aquatic safety and maintenance.

A pool-related maintenance request has been submitted for "$room" at "$club":
"$issue"

Additional note: ${userNote ?? "None"}

Your task:
- Write a clear and safety-focused summary for the Pool Maintenance Board
- Highlight health/safety concerns, signage needs, or regulatory implications
- Follow this formatting rule: "$ruleText"
''';
      default:
        return '''
You are Courtney, the facilities coordinator at a multi-location health club.

A maintenance request has been submitted for "$room" at "$club":
"$issue"

Additional note: ${userNote ?? "None"}

Your task:
- Write a short, clear summary for the Maintenance Board
- Avoid names or timestamps
- Use this formatting rule: "$ruleText"
''';
    }
  }

  final prompt = getPromptByBoardType(
    boardType: boardType,
    club: club,
    room: room,
    issue: issue,
    userNote: userNote,
    ruleText: ruleText,
  );

  final formattedSummary = await AiMaintenanceFormatter.generateSummary(prompt);

  // 📝 Create maintenance board request
  final requestRef = await businessRef
      .collection('boards')
      .doc('maintenance')
      .collection('requests')
      .add({
    'club': club,
    'room': room,
    'summary': formattedSummary,
    'status': 'new',
    'tags': tags,
    'imageUrl': imageUrl,
    'createdAt': FieldValue.serverTimestamp(),
    'boardType': boardType,
    'hasSentCompletionNotification': false,
    if (submittedBy != null) 'submittedBy': submittedBy,
    if (reportedBy != null)
      'reportedBy': {
        ...reportedBy,
        'formSubmissionId': requestDocId,
        // 🆕 store the original form submission ID
      },
  });

  final boardRequestId = requestRef.id;
  await requestRef.update({'requestId': boardRequestId});

  // 📝 Create a matching entry under /forms/maintenance_requests/entries/
  await businessRef
      .collection('forms')
      .doc('maintenance_requests')
      .collection('entries')
      .doc(requestDocId)
      .set({
    'club': club,
    'room': room,
    'issue': issue,
    'imageUrl': imageUrl,
    'submittedBy': submittedBy,
    'reportedBy': reportedBy,
    'boardType': boardType,
    'boardRequestId': boardRequestId,
    'status': 'new',
    'createdAt': FieldValue.serverTimestamp(),
  });

  // 🛎 Notify maintenance leads
  final leadQuery = await businessRef
      .collection('authorized_users')
      .where('maintenanceLead', isEqualTo: true)
      .get();

  for (final doc in leadQuery.docs) {
    final email = doc.data()['email'] ?? 'unknown';

    await businessRef.collection('notifications').add({
      'message':
          'New maintenance request for $room at $club has been submitted.',
      'recipientIds': [email],
      'type': 'maintenance_new_request',
      'timestamp': FieldValue.serverTimestamp(),
      'data': {
        'requestId': boardRequestId,
        'club': club,
        'room': room,
      }
    });
  }

  // 🛎 Notify Club Director
  if (submittedBy != null) {
    final directorQuery = await businessRef
        .collection('authorized_users')
        .where('isClubDirector', isEqualTo: true)
        .where('club', isEqualTo: club)
        .get();

    final lookup = EmailAliasLookup();
    for (final doc in directorQuery.docs) {
      final email = doc.data()['email'];
      if (email == null) continue;

      final userDocRef = await lookup.resolveUserDocRefForEmail(email.toLowerCase());
      // TODO: remove legacy fallback once dualWriteDuringMigration=false
      await userDocRef.collection('notifications').add({
        'message':
            "A new maintenance request was submitted for $room at $club.",
        'type': 'maintenance_new_request',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
        'data': {
          'club': club,
          'room': room,
          'requestId': boardRequestId,
        }
      });
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../dialogs/maintenance_card_dialog.dart';
import '../helpers/mark_request_complete.dart';
import '../models/maintenance_request_model.dart';
import 'maintenance_card_toolbar.dart';

class MaintenanceBoardColumn extends StatelessWidget {
  final String status; // new, in_progress, complete
  final String title;
  final String boardType;

  const MaintenanceBoardColumn({
    Key? key,
    required this.status,
    required this.title,
    required this.boardType,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('boards')
        .doc('maintenance')
        .collection('requests')
        .where('status', isEqualTo: status)
        .where('boardType', isEqualTo: boardType)
        .orderBy('createdAt', descending: false);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            blurRadius: 10,
            color: Colors.black12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey[800],
                ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: query.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) {
                  return const Center(child: Text('Nothing to put here yet.'));
                }

                final requests = docs
                    .map((doc) => MaintenanceRequest.fromMap(
                        doc.id, doc.data() as Map<String, dynamic>))
                    .toList();

                final hoveredCardId = ValueNotifier<String?>(null);

                return ListView.separated(
                  itemCount: requests.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final req = requests[index];

                    return ValueListenableBuilder<String?>(
                      valueListenable: hoveredCardId,
                      builder: (context, hoveredId, _) {
                        final isHovering = hoveredId == req.id;

                        return MouseRegion(
                          cursor: SystemMouseCursors.click,
                          onEnter: (_) => hoveredCardId.value = req.id,
                          onExit: (_) => hoveredCardId.value = null,
                          child: GestureDetector(
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (_) =>
                                    MaintenanceCardDialog(request: req),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blueGrey.shade50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          req.room,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _statusChip(req.status),
                                      PopupMenuButton<String>(
                                        tooltip: 'Update status',
                                        icon: const Icon(Icons.more_vert),
                                        onSelected: (value) async {
                                          final docRef = FirebaseFirestore
                                              .instance
                                              .collection('businesses')
                                              .doc('courthouse_club_fitness')
                                              .collection('boards')
                                              .doc('maintenance')
                                              .collection('requests')
                                              .doc(req.id);

                                          await docRef
                                              .update({'status': value});

                                          // 🆕 Update the escalated form entry status
                                          if (req.reportedBy != null &&
                                              req.reportedBy!['requestId'] !=
                                                  null) {
                                            final linkedFormDocId =
                                                req.reportedBy!['requestId'];

                                            final formEntryRef = FirebaseFirestore
                                                .instance
                                                .collection('businesses')
                                                .doc('courthouse_club_fitness')
                                                .collection('forms')
                                                .doc('maintenance_requests')
                                                .collection('entries')
                                                .doc(linkedFormDocId);

                                            await formEntryRef
                                                .update({'status': value});
                                          }

                                          // 🆕 Update the original form_submission boardInfo.status
                                          if (req.reportedBy != null &&
                                              req.reportedBy![
                                                      'formSubmissionId'] !=
                                                  null) {
                                            final formSubmissionDocId =
                                                req.reportedBy![
                                                    'formSubmissionId'];

                                            final originalFormSubmissionRef =
                                                FirebaseFirestore.instance
                                                    .collection('businesses')
                                                    .doc(
                                                        'courthouse_club_fitness')
                                                    .collection(
                                                        'form_submissions')
                                                    .doc(formSubmissionDocId);

                                            await originalFormSubmissionRef
                                                .update({
                                              'boardInfo.status': value,
                                            });
                                          }

                                          // ✅ Mark complete actions
                                          if (value == 'complete') {
                                            await markRequestAsComplete(
                                                req.toMap(), req.id);
                                          }

                                          // ✅ Request more info actions
                                          if (value == 'request_info') {
                                            final submittedBy = req.submittedBy;
                                            final submittedUid =
                                                submittedBy?['uid'];

                                            if (submittedUid != null) {
                                              await FirebaseFirestore.instance
                                                  .collection('businesses')
                                                  .doc('courthouse_club_fitness')
                                                  .collection('authorized_users')
                                                  .doc(submittedUid)
                                                  .collection('notifications')
                                                  .add({
                                                'message':
                                                    "Hey! We could use a little more detail about your maintenance request for ${req.room} at ${req.club}. Could you update it?",
                                                'type': 'maintenance_more_info',
                                                'read': false,
                                                'createdAt': FieldValue
                                                    .serverTimestamp(),
                                                'data': {
                                                  'room': req.room,
                                                  'club': req.club,
                                                  'requestId': req.id,
                                                },
                                              });

                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                        "Courtney reached out to the request submitter!"),
                                                  ),
                                                );
                                              }
                                            } else {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                        "Oops — no user found to contact."),
                                                  ),
                                                );
                                              }
                                            }
                                          }
                                        },
                                        itemBuilder: (context) => const [
                                          PopupMenuItem(
                                            value: 'in_progress',
                                            child: Text('Mark In Progress'),
                                          ),
                                          PopupMenuItem(
                                            value: 'complete',
                                            child: Text('Mark Complete'),
                                          ),
                                          PopupMenuItem(
                                            value: 'request_info',
                                            child: Text('Request More Info'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(req.summary),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      _tagChip(req.club),
                                      ...req.tags.map(_tagChip),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  MaintenanceCardToolbar(
                                    request: req,
                                    isVisible: isHovering,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _tagChip(String label) {
    return Chip(
      label: Text(label),
      backgroundColor: Colors.blueGrey.shade100,
      labelStyle: const TextStyle(fontSize: 11),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _statusChip(String status) {
    Color bg;
    switch (status) {
      case 'in_progress':
        bg = Colors.blueAccent;
        break;
      case 'complete':
        bg = Colors.green;
        break;
      default:
        bg = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}

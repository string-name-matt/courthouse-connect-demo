import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../forms/providers/maintenance_provider.dart';

Future<void> showConfirmArchiveDialog({
  required BuildContext context,
  required String docId,
  required Map<String, dynamic> request,
  required WidgetRef ref,
  required String userEmail,
  required bool isAdmin,
  required String? club,
}) async {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("Are you sure?"),
      content: const Text("Are you sure you'd like to delete this request?"),
      actions: [
        TextButton(
          child: const Text("Cancel"),
          onPressed: () => Navigator.pop(context),
        ),
        TextButton(
          child: const Text("Delete", style: TextStyle(color: Colors.red)),
          onPressed: () async {
            Navigator.pop(context);

            final docRef = FirebaseFirestore.instance
                .collection('businesses')
                .doc('courthouse_club_fitness')
                .collection('form_submissions')
                .doc(docId);

            final archiveRef = FirebaseFirestore.instance
                .collection('businesses')
                .doc('courthouse_club_fitness')
                .collection('archived_maintenance_requests')
                .doc(docId);

            await archiveRef.set({
              ...request,
              'archivedAt': FieldValue.serverTimestamp(),
              'archivedBy': userEmail,
            });

            await docRef.delete();

            ref.invalidate(maintenanceRequestCountProvider(
              (isAdmin: isAdmin, club: club),
            ));
          },
        ),
      ],
    ),
  );
}

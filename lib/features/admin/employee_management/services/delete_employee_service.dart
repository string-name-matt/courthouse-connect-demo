import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../../services/authorized_users_repo.dart';
import '../../../../services/email_alias_lookup.dart';

Future<void> archiveEmployee(BuildContext context, String email) async {
  try {
    // Resolve UID first from the provided email
    final lookup = EmailAliasLookup();
    final uid = await lookup.uidForEmail(email.toLowerCase());

    if (uid == null) {
      throw Exception('Employee not found');
    }

    // Update the employee to set isActive: false
    final repo = AuthorizedUsersRepo();
    await repo.upsertUserProfile(uid, {
      'isActive': false,
      'archivedAt': FieldValue.serverTimestamp(),
    }, legacyEmailLower: email.toLowerCase());

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Employee archived successfully! They can be reactivated anytime."),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 4),
      ),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Failed to archive employee: $e"),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

Future<void> deleteEmployee(BuildContext context, String email) async {
  String? action = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete or Archive Employee?'),
          content: const Text(
              'Are you sure you want to delete this employee instead of archive? Deleting is permanent and removes all employee account details.\n\nArchiving preserves all data and allows easy reactivation later.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(null),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop('archive'),
              child: const Text('Archive Instead'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.orange,
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop('delete'),
              child: const Text('Delete Permanently'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
            ),
          ],
        ),
      );

  if (action == 'archive') {
    await archiveEmployee(context, email);
    return;
  }
  
  bool confirmDelete = action == 'delete';

  if (confirmDelete) {
    try {
      // Resolve UID first from the provided email
      final lookup = EmailAliasLookup();
      final uid = await lookup.uidForEmail(email.toLowerCase());

      final base = FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('authorized_users');

      if (uid != null) {
        // Delete UID doc
        await base.doc(uid).delete();
      }

      // Also delete alias doc(s)
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('email_aliases')
          .doc(email.toLowerCase())
          .delete();

      // TEMP (while migrating): remove legacy doc if it exists
      if (AuthorizedUsersRepo.dualWriteDuringMigration) {
        await base.doc(email.toLowerCase()).delete().catchError((_) {
          // Ignore errors for legacy doc deletion
        });
      }

      // Successfully deleted from Firestore
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Employee deleted successfully!"),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );

      // Note: Firebase Auth user will remain but won't be able to access the app
      // since they're not in authorized_users collection anymore
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to delete employee from Firestore: $e"),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }
}

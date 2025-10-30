import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../services/admin_users_api.dart';
import '../../../services/authorized_users_repo.dart';

// Normalize phone number function (unchanged from your original)
String normalizePhoneNumber(String? input) {
  if (input == null) return '';
  final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length == 10) {
    final areaCode = digits.substring(0, 3);
    final prefix = digits.substring(3, 6);
    final lineNumber = digits.substring(6, 10);
    return '($areaCode) $prefix-$lineNumber';
  }
  if (digits.length == 11 && digits.startsWith('1')) {
    final areaCode = digits.substring(1, 4);
    final prefix = digits.substring(4, 7);
    final lineNumber = digits.substring(7, 11);
    return '($areaCode) $prefix-$lineNumber';
  }
  return input;
}

// Expected CSV headers
final List<String> expectedHeaders = [
  "Employee Number",
  "Employee First Name",
  "Employee Last Name",
  "Email Address",
  "Phone Number",
  "Hire Date",
  "Birth Date",
  "Employee Type",
  "Benefit Tier",
];

// Pick and upload CSV file
Future<void> pickAndUploadCsv({required BuildContext context}) async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result != null) {
      if (result.files.single.bytes != null) {
        // Web platform
        final csvData = String.fromCharCodes(result.files.single.bytes!);
        await handleUploadCsvFromData(context, csvData);
      } else if (result.files.single.path != null) {
        // Non-web platforms
        final filePath = result.files.single.path!;
        final csvFile = File(filePath);
        await handleUploadCsvWithProgress(context, csvFile);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No file selected."),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Failed to pick a file: $e"),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

// Handle CSV upload from data (web and core logic)
Future<void> handleUploadCsvFromData(
    BuildContext context, String csvData) async {
  try {
    // Parse CSV
    final rows = const CsvToListConverter().convert(csvData, eol: '\n');
    if (rows.isEmpty) {
      throw const FormatException("The CSV file is empty or invalid.");
    }

    // Validate headers
    final headerRow = rows.first;
    if (headerRow.length != expectedHeaders.length) {
      throw FormatException(
        "CSV header has ${headerRow.length} columns, but expected ${expectedHeaders.length}.\n\n"
        "Expected: ${expectedHeaders.join(', ')}",
      );
    }
    for (int i = 0; i < expectedHeaders.length; i++) {
      if (headerRow[i].toString().trim() != expectedHeaders[i]) {
        throw FormatException(
          "Header mismatch at column ${i + 1}: found '${headerRow[i]}', expected '${expectedHeaders[i]}'",
        );
      }
    }

    // Map CSV rows to employee data
    final csvEmployees = rows.skip(1).map((row) {
      final rawPhone = row[4].toString();
      return {
        "employeeNumber": row[0],
        "firstName": row[1],
        "lastName": row[2],
        "email": row[3].toString().toLowerCase(),
        "phone": normalizePhoneNumber(rawPhone),
        "hireDate": row[5],
        "dob": row[6],
        "jobTitle": row[7],
        "benefitTier": row[8],
        "isAdmin": row[7].toString().toLowerCase() == 'admin',
        "requiresPasswordChange": !(row[3].toString().endsWith("gmail.com") ||
            row[3].toString().endsWith("courthousefit.com")),
      };
    }).toList();

    final csvEmails = csvEmployees.map((e) => e["email"] as String).toSet();

    // Fetch Firestore data
    final firestoreSnapshot = await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('authorized_users')
        .get();
    final firestoreEmails = firestoreSnapshot.docs.map((doc) => doc.id).toSet();

    // Compute changes
    final emailsToAdd = csvEmails.difference(firestoreEmails);
    final emailsToUpdate = csvEmails.intersection(firestoreEmails);
    final emailsToDeactivate = firestoreEmails.difference(csvEmails);

    List<Map<String, dynamic>> changes = [];
    List<String> addedEmployees = [];
    List<String> updatedEmployees = [];
    List<String> inactiveEmployees = [];

    // New employees
    for (final email in emailsToAdd) {
      final employee = csvEmployees.firstWhere((e) => e["email"] == email);
      changes.add({
        'type': 'add',
        'data': employee,
      });
      addedEmployees.add(
          '${employee["firstName"]} ${employee["lastName"]} added as ${employee["jobTitle"]}');
    }

    // Updates for existing employees
    for (final email in emailsToUpdate) {
      final employee = csvEmployees.firstWhere((e) => e["email"] == email);
      final existingData =
          firestoreSnapshot.docs.firstWhere((doc) => doc.id == email).data();
      Map<String, dynamic> diffs = {};
      for (final key in employee.keys) {
        if (existingData[key] != employee[key]) {
          diffs[key] = {'old': existingData[key], 'new': employee[key]};
        }
      }
      if (diffs.isNotEmpty) {
        changes.add({
          'type': 'update',
          'email': email,
          'diffs': diffs,
        });
        updatedEmployees
            .add('${employee["firstName"]} ${employee["lastName"]} ($email)');
      }
    }

    // Deactivations
    for (final email in emailsToDeactivate) {
      changes.add({
        'type': 'deactivate',
        'email': email,
      });
      inactiveEmployees.add(email);
    }

    // Show preview dialog
    final confirmed = await _showPreviewDialog(context, changes);
    if (!confirmed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload cancelled')),
      );
      return;
    }

    // Apply changes with progress dialog
    await _applyChangesWithProgress(
      context,
      changes,
      addedEmployees,
      updatedEmployees,
      inactiveEmployees,
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Error: $e"),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
      ),
    );
  }
}

// Handle CSV upload with progress (non-web)
Future<void> handleUploadCsvWithProgress(
    BuildContext context, File csvFile) async {
  try {
    final csvData = await csvFile.readAsString();
    await handleUploadCsvFromData(context, csvData); // Reuse the core logic
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Error reading file: $e"),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
      ),
    );
  }
}

// Show preview dialog
Future<bool> _showPreviewDialog(
    BuildContext context, List<Map<String, dynamic>> changes) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Preview CSV Changes'),
            backgroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: changes.length,
                itemBuilder: (context, index) {
                  final change = changes[index];
                  if (change['type'] == 'add') {
                    final employee = change['data'];
                    return ListTile(
                      title: Text(
                        'Add: ${employee["firstName"]} ${employee["lastName"]} as ${employee["jobTitle"]}',
                        style: const TextStyle(color: Colors.green),
                      ),
                      subtitle: Text(employee["email"]),
                    );
                  } else if (change['type'] == 'update') {
                    final email = change['email'];
                    final diffs = change['diffs'] as Map<String, dynamic>;
                    return ExpansionTile(
                      title: Text('Update: $email',
                          style: const TextStyle(color: Colors.blue)),
                      children: diffs.entries.map<Widget>((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(left: 16.0),
                          child: Text(
                            '${entry.key}: ${entry.value['old']} → ${entry.value['new']}',
                          ),
                        );
                      }).toList(),
                    );
                  } else if (change['type'] == 'deactivate') {
                    return ListTile(
                      title: Text('Deactivate: ${change['email']}',
                          style: const TextStyle(color: Colors.red)),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child:
                    const Text('Cancel', style: TextStyle(color: Colors.grey)),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child:
                    const Text('Confirm', style: TextStyle(color: Colors.blue)),
              ),
            ],
          );
        },
      ) ??
      false;
}

// Apply changes with progress
Future<void> _applyChangesWithProgress(
  BuildContext context,
  List<Map<String, dynamic>> changes,
  List<String> addedEmployees,
  List<String> updatedEmployees,
  List<String> inactiveEmployees,
) async {
  // Show progress dialog
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return const AlertDialog(
        title: Text('Applying Changes'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Updating database...'),
          ],
        ),
      );
    },
  );

  try {
    final api = AdminUsersApi();
    final repo = AuthorizedUsersRepo();

    for (final change in changes) {
      if (change['type'] == 'add') {
        // Use provisionOrCreateUser callable for new employees
        final employeeData = change['data'];
        final emailLower = employeeData['email'].toLowerCase();
        final displayName =
            '${employeeData['firstName']} ${employeeData['lastName']}';

        final baseFields = {
          'businessId': 'courthouse_club_fitness',
          'firstName': employeeData['firstName'],
          'lastName': employeeData['lastName'],
          'phone': employeeData['phone'],
          'hireDate': employeeData['hireDate'],
          'dob': employeeData['dob'],
          'jobTitle': employeeData['jobTitle'],
          'benefitTier': employeeData['benefitTier'],
          'isAdmin': employeeData['isAdmin'],
          'requiresPasswordChange': employeeData['requiresPasswordChange'],
          'employeeNumber': employeeData['employeeNumber'],
          'isActive': true,
          'importedFromCsv': true,
        };

        final result = await api.provisionOrCreateUser(
          email: emailLower,
          displayName: displayName,
          fields: baseFields,
        );

        final uid = result['uid'] as String;

        // TODO(uid-migration): remove legacyEmailLower after migration
        await repo.upsertUserProfile(
          uid,
          {}, // Empty since callable already wrote the data
          legacyEmailLower: emailLower,
        );
      } else if (change['type'] == 'update') {
        // Handle updates - would need UID resolution here
        final emailLower = change['email'].toLowerCase();
        final updateData =
            change['diffs'].map((key, value) => MapEntry(key, value['new']));
        updateData['isActive'] = true;

        // For updates, we need to resolve the UID first, then use repo
        final docRef = FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('authorized_users')
            .doc(emailLower);

        await docRef.update(updateData);
      } else if (change['type'] == 'deactivate') {
        // Handle deactivation
        final emailLower = change['email'].toLowerCase();
        final docRef = FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('authorized_users')
            .doc(emailLower);

        await docRef.update({'isActive': false});
      }
    }
  } catch (e) {
    Navigator.of(context).pop(); // Close progress dialog
    throw e; // Re-throw to be handled by caller
  }

  Navigator.of(context).pop(); // Close progress dialog

  // Show summary dialog
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Upload Summary'),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (addedEmployees.isNotEmpty) ...[
                const Text('Added:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                ...addedEmployees.map((e) =>
                    Text('• $e', style: const TextStyle(color: Colors.green))),
              ],
              if (updatedEmployees.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Updated:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                ...updatedEmployees.map((e) =>
                    Text('• $e', style: const TextStyle(color: Colors.blue))),
              ],
              if (inactiveEmployees.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Deactivated:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                ...inactiveEmployees.map((e) =>
                    Text('• $e', style: const TextStyle(color: Colors.red))),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK', style: TextStyle(color: Colors.blue)),
          ),
        ],
      );
    },
  );
}

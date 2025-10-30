// lib/features/forms/form_submissions/form_submission_list_widget.dart

import 'package:ch_connect/utils/utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/user_model.dart';
import '../../authentication/providers/user_provider.dart';
import 'models/form_submission_model.dart';

// 1. Define a StateProvider for the selected formName filter
final selectedFormNameProvider = StateProvider<String?>((ref) => null);

// 2. Define a FutureProvider to fetch distinct formNames from Firestore
final formNamesProvider = FutureProvider<List<String>>((ref) async {
  final userData = await ref.watch(userDataProvider.future);
  if (userData == null || userData.businessId.isEmpty) {
    return [];
  }
  // Fetch all form submissions to extract unique formNames
  final querySnapshot = await FirebaseFirestore.instance
      .collection('businesses')
      .doc(userData.businessId)
      .collection('form_submissions')
      .get();
  final formNames = querySnapshot.docs
      .map((doc) => (doc['formName'] ?? '').toString())
      .where((name) => name.isNotEmpty)
      .toSet()
      .toList();
  formNames.sort(); // Sort form names alphabetically
  return formNames;
});

class FormSubmissionListWidget extends ConsumerWidget {
  const FormSubmissionListWidget({Key? key}) : super(key: key);

  // Function to display submission details in a modal dialog
  void _showSubmissionDetails(BuildContext context, FormSubmission submission) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(submission.formName),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Submitted At: ${DateFormat.yMMMd().add_jm().format(submission.submittedAt)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Submitted By: ${submission.submittedBy.firstName} ${submission.submittedBy.lastName} (${submission.submittedBy.email})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const Divider(height: 20, thickness: 2),
                ...submission.responses.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.key}: ',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Expanded(
                          child: Text(entry.value.toString()),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Close'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userDataAsync = ref.watch(userDataProvider);
    final selectedFormName = ref.watch(selectedFormNameProvider);
    final formNamesAsync = ref.watch(formNamesProvider);
    double horizontalPadding = isMobile(context) ? MediaQuery.of(context).size.width * 0 : MediaQuery.of(context).size.width * 0.3;

    return userDataAsync.when(
      data: (userData) {
        if (userData == null) {
          return const Center(
            child: Text('User not found or not logged in.'),
          );
        }

        final businessId = userData.businessId;

        if (businessId.isEmpty) {
          return const Center(
            child: Text('Business ID not found.'),
          );
        }

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Column(
            children: [
              // 3. Add the Dropdown Filter at the top
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: formNamesAsync.when(
                  data: (formNames) {
                    return Row(
                      children: [
                        Text(
                          'Filter by Form: ',
                          style: GoogleFonts.roboto(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 10),
                        DropdownButton<String?>(
                          value: selectedFormName,
                          hint: const Text('All'),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('All'),
                            ),
                            ...formNames.map((formName) => DropdownMenuItem<String?>(
                              value: formName,
                              child: Text(formName),
                            )),
                          ],
                          onChanged: (value) {
                            ref.read(selectedFormNameProvider.notifier).state = value;
                          },
                        ),
                      ],
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (error, stack) => Text('Error loading forms: $error'),
                ),
              ),
              // 4. Expanded List of Form Submissions
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _getSubmissionsStream(
                    businessId: businessId,
                    selectedFormName: selectedFormName,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Text('Error: ${snapshot.error}'),
                      );
                    }

                    final submissions = snapshot.data!.docs
                        .map((doc) => FormSubmission.fromDocument(doc))
                        .toList();

                    if (submissions.isEmpty) {
                      return const Center(
                        child: Text('No form submissions found.'),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: submissions.length,
                      itemBuilder: (context, index) {
                        final submission = submissions[index];
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.symmetric(vertical: 8.0),
                          child: ListTile(
                            title: Text(
                              submission.formName,
                              style: GoogleFonts.roboto(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            subtitle: Text(
                              DateFormat.yMMMd().add_jm().format(submission.submittedAt),
                              style: GoogleFonts.roboto(
                                color: Colors.grey[600],
                              ),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios),
                            onTap: () {
                              _showSubmissionDetails(context, submission);
                            },
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }

  /// Helper method to get the Firestore stream based on the selected filter
  Stream<QuerySnapshot> _getSubmissionsStream({
    required String businessId,
    String? selectedFormName,
  }) {
    CollectionReference submissionsRef = FirebaseFirestore.instance
        .collection('businesses')
        .doc(businessId)
        .collection('form_submissions');

    if (selectedFormName == null) {
      // No filter applied, fetch all submissions
      return submissionsRef.orderBy('submittedAt', descending: true).snapshots();
    } else {
      // Apply filter based on selected formName
      return submissionsRef
          .where('formName', isEqualTo: selectedFormName)
          .orderBy('submittedAt', descending: true)
          .snapshots();
    }
  }
}

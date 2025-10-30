// lib/features/forms/widgets/form_dialog_content.dart

import 'package:ch_connect/features/forms/providers/form_state_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../authentication/providers/user_provider.dart';
import '../forms/providers/maintenance_provider.dart';
import 'models/question.dart';

class FormDialogContent extends ConsumerStatefulWidget {
  final Map<String, dynamic> form;
  final List<Question> questions;

  FormDialogContent({required this.form, required this.questions});

  @override
  _FormDialogContentState createState() => _FormDialogContentState();
}

class _FormDialogContentState extends ConsumerState<FormDialogContent> {
  final _formKey = GlobalKey<FormState>(); // Refers to Flutter's FormState
  late Map<int, dynamic> responses;

  @override
  void initState() {
    super.initState();
    responses = {};
  }

  Future<bool> _onWillPop() async {
    if (responses.isNotEmpty) {
      bool discard = await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Discard Changes?'),
          content: const Text(
              'You have unsaved changes. Do you really want to discard them?'),
          actions: [
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(false),
            ),
            TextButton(
              child: const Text('Discard'),
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      );
      return discard ?? false;
    } else {
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.95,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Header with Close Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.form['name'],
                    style: GoogleFonts.roboto(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey[800],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () async {
                      bool canClose = await _onWillPop();
                      if (canClose) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
              ),
              const Divider(thickness: 1.5),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20.0),
                          ..._buildFormFields(),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _submitForm,
                            child: const Text('Submit',
                                style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFormFields() {
    List<Widget> fields = [];

    String? selectedClub = responses[0]?.toString();

    for (var question in widget.questions) {
      // Handle club selection (question id = 0)
      if (question.id == 0) {
        Widget field = question.buildWidget(
          ref: ref,
          onChanged: (value) {
            setState(() {
              responses[question.id] = value;
            });
          },
          value: responses[question.id],
        );

        fields.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: field,
        ));
        continue;
      }

      // Update selected club
      selectedClub = responses[0]?.toString();

      // **Apply club-specific logic only for certain forms**
      if (widget.form['id'] == 'pool_check') {
        // Apply club-specific logic
        if (!_shouldDisplayQuestionForClub(selectedClub, question.id)) {
          continue; // Skip this question if it doesn't apply to the selected club
        }
      }

      // Apply conditional logic
      if (question.conditional != null) {
        int conditionalQuestionId = question.conditional!.questionId;
        dynamic expectedValue = question.conditional!.value;

        dynamic actualValue = responses[conditionalQuestionId];

        if (actualValue == null ||
            actualValue.toString().toLowerCase() !=
                expectedValue.toString().toLowerCase()) {
          continue; // Skip this question as the condition is not met
        }
      }

      Widget field = question.buildWidget(
        ref: ref,
        onChanged: (value) {
          setState(() {
            responses[question.id] = value;
          });
        },
        value: responses[question.id],
      );

      fields.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: field,
      ));
    }

    return fields;
  }

  bool _shouldDisplayQuestionForClub(String? club, int questionId) {
    if (club == null) return false;

    // Map club names to the IDs of the questions that are specific to that club
    Map<String, List<int>> clubQuestions = {
      'South': [1, 2, 3, 10, 11, 12, 13, 14],
      'Lancaster': [1, 2, 3, 10, 11, 12, 13, 14],
      'Keizer': [1, 2, 3, 7, 8, 9, 10, 11, 12, 13, 14],
      'West Salem': [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14],
      'Battle Creek': [1, 2, 3, 4, 5, 6, 10, 11, 12, 13, 14],
      'Illahe': [7, 8, 9],
      'Creekside': [7, 8, 9],
    };

    // Check if the question is club-specific
    bool isClubSpecific = false;
    for (var questions in clubQuestions.values) {
      if (questions.contains(questionId)) {
        isClubSpecific = true;
        break;
      }
    }

    if (!isClubSpecific) {
      // Question is not club-specific, display it for all clubs
      return true;
    }

    List<int>? relevantQuestions = clubQuestions[club];

    return relevantQuestions?.contains(questionId) ?? false;
  }

  void _submitForm() async {
    try {
      // Validate form
      if (!_formKey.currentState!.validate()) {
        return;
      }

      // Get user data
      final userData = await ref.read(userDataProvider.future);
      if (userData == null) throw Exception('User data not available');
      final reportedBy = {
        'firstName': userData.firstName,
        'lastName': userData.lastName,
        'email': userData.email,
        'jobTitle': userData.jobTitle,
        'uid': userData.id,
      };

      // Clear previous errors
      ref.read(formStateProvider.notifier).clearErrors();

      // Validate required responses
      bool hasErrors = false;
      for (var question in widget.questions) {
        if (question.isRequired) {
          var response = responses[question.id];
          bool isValid = true;

          if (response == null || response == '') {
            isValid = false;
          } else if (response is Map && (response['answer']?.isEmpty ?? true)) {
            isValid = false;
          }

          if (!isValid) {
            hasErrors = true;
            ref.read(formStateProvider.notifier).updateError(
                  question.id,
                  'This field is required',
                );
          } else {
            ref.read(formStateProvider.notifier).updateError(question.id, null);
          }
        }
      }

      if (hasErrors) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill out all required fields'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // Prepare responses
      Map<String, dynamic> responsesAsStringKeys =
          responses.map((key, value) => MapEntry(key.toString(), value));

      // Prepare form data
      Map<String, dynamic> formData = {
        'formId': widget.form['id'],
        'formName': widget.form['name'],
        'submittedAt': Timestamp.now(),
        'responses': responsesAsStringKeys,
        'submittedBy': {
          'userId': userData.id,
          'email': userData.email,
          'firstName': userData.firstName,
          'lastName': userData.lastName,
        },
      };

      // Save to Firestore
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('form_submissions')
          .add(formData);

      // ✅ Invalidate the count so live update happens
      ref.invalidate(maintenanceRequestCountProvider((
        isAdmin: userData.isAdmin,
        club: userData.club,
      )));

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Form submitted successfully!')),
      );

      Navigator.pop(context);
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error submitting form: $error')),
      );
    }
  }
}

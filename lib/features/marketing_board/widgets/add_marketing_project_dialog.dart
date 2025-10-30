import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/marketing_project_service.dart';

class AddMarketingProjectDialog extends StatefulWidget {
  const AddMarketingProjectDialog({super.key});

  @override
  State<AddMarketingProjectDialog> createState() =>
      _AddMarketingProjectDialogState();
}

class _AddMarketingProjectDialogState extends State<AddMarketingProjectDialog> {
  final _formKey = GlobalKey<FormState>();
  String title = '';
  DateTime? deadline;
  bool requiresCopy = false;
  bool requiresDesign = false;
  bool requiresPhoto = false;

  List<String> selectedSections = [];

  final availableSections = [
    'copy',
    'design',
    'website',
    'social',
    'ads',
  ];

  bool isSaving = false;
  String saveStep = 'initial';

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isSaving = true;
      saveStep = 'saving';
    });

    final creatorEmail = FirebaseAuth.instance.currentUser?.email ?? '';
    final projectRef = await MarketingProjectService.projectsRef.add({
      'title': title,
      'deadline': deadline != null ? Timestamp.fromDate(deadline!) : null,
      'status': 'upcoming',
      'requiresCopy': requiresCopy,
      'requiresDesign': requiresDesign,
      'requiresPhoto': requiresPhoto,
      'assignedTo': [],
      'designLinks': [],
      'checklist': [],
      'comments': [],
      'sections': selectedSections,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    setState(() => saveStep = 'creatingFolders');

    final folderMap = <String, String>{};
    final functions = FirebaseFunctions.instance;

    for (final section in selectedSections) {
      try {
        final result =
            await functions.httpsCallable('createSectionFolder').call({
          'projectName': title,
          'sectionName': section,
          'creatorEmail': creatorEmail,
        });

        final folderId = result.data['folderId'];
        folderMap[section] = folderId;
      } catch (e) {
        debugPrint('❌ Failed to create Drive folder for "$section": $e');
      }
    }

    if (folderMap.isNotEmpty) {
      await projectRef.update({'driveFolders': folderMap});
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("New Marketing Project"),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(
                  decoration: const InputDecoration(labelText: "Title"),
                  onChanged: (val) => title = val,
                  validator: (val) =>
                      (val == null || val.isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text("Deadline: "),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2026),
                        );
                        if (picked != null) {
                          setState(() => deadline = picked);
                        }
                      },
                      child: Text(
                        deadline != null
                            ? deadline!.toLocal().toString().split(' ').first
                            : 'Select date',
                      ),
                    ),
                  ],
                ),
                const Divider(),
                CheckboxListTile(
                  title: const Text("Requires Copy"),
                  value: requiresCopy,
                  onChanged: (val) =>
                      setState(() => requiresCopy = val ?? false),
                ),
                CheckboxListTile(
                  title: const Text("Requires Design"),
                  value: requiresDesign,
                  onChanged: (val) =>
                      setState(() => requiresDesign = val ?? false),
                ),
                CheckboxListTile(
                  title: const Text("Requires Photo"),
                  value: requiresPhoto,
                  onChanged: (val) =>
                      setState(() => requiresPhoto = val ?? false),
                ),
                const Divider(),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Project Sections",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Wrap(
                  children: availableSections.map((section) {
                    final pretty =
                        section[0].toUpperCase() + section.substring(1);
                    return CheckboxListTile(
                      title: Text(pretty),
                      value: selectedSections.contains(section),
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            selectedSections.add(section);
                          } else {
                            selectedSections.remove(section);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          child: const Text("Cancel"),
          onPressed: () => Navigator.pop(context),
        ),
        ElevatedButton(
          onPressed: isSaving ? null : _save,
          child: isSaving
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      saveStep == 'saving'
                          ? 'Saving project...'
                          : 'Creating folders...',
                    ),
                  ],
                )
              : const Text("Create"),
        )
      ],
    );
  }
}

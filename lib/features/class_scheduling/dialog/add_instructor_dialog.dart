import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_select_flutter/multi_select_flutter.dart';

import '../../../models/user_model.dart';
import '../../authentication/providers/user_provider.dart';
import '../providers/class_provider.dart';

class AddInstructorDialog extends ConsumerStatefulWidget {
  const AddInstructorDialog({Key? key}) : super(key: key);

  @override
  _AddInstructorDialogState createState() => _AddInstructorDialogState();
}

class _AddInstructorDialogState extends ConsumerState<AddInstructorDialog> {
  List<String> selectedClasses = [];
  List<Map<String, dynamic>> availableEmployees = [];
  List<String> selectedEmployees = [];
  bool isLoadingEmployees = false;

  @override
  Widget build(BuildContext context) {
    final classData = ref.watch(classProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Add Instructor",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              const Text(
                "Choose a class and select employees to assign as instructors.",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              // Step 1: Select Classes
              classData.when(
                data: (classes) {
                  return MultiSelectDialogField(
                    dialogHeight: 300,
                    dialogWidth: 400,
                    items: classes
                        .map((cls) => MultiSelectItem(cls.name, cls.name))
                        .toList(),
                    title: const Text("Select Classes"),
                    buttonText: const Text("Choose Classes"),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    buttonIcon: const Icon(Icons.arrow_drop_down),
                    onConfirm: (values) {
                      setState(() {
                        selectedClasses = values.cast<String>();
                        _fetchAvailableEmployees();
                      });
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) =>
                    Center(child: Text("Error loading classes: $error")),
              ),

              const SizedBox(height: 16),

              // Step 2: Select Employees (Search is built into the dropdown)
              if (selectedClasses.isNotEmpty)
                isLoadingEmployees
                    ? const Center(child: CircularProgressIndicator())
                    : MultiSelectDialogField(
                        searchable: true,
                        searchHint: "Search employees...",
                        dialogHeight: 450,
                        dialogWidth: 450,
                        title: const Text("Select Employees"),
                        buttonText: const Text("Choose Employees"),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        buttonIcon: const Icon(Icons.arrow_drop_down),
                        items: availableEmployees
                            .map(
                              (emp) => MultiSelectItem(
                                emp['email'],
                                "${emp['name']} (${emp['email']})",
                              ),
                            )
                            .toList(),
                        initialValue: selectedEmployees,
                        onConfirm: (values) {
                          setState(() {
                            selectedEmployees = values.cast<String>();
                          });
                        },
                      ),

              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Cancel"),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _submitInstructorAssignment,
                    child: const Text(
                      "Add Instructor",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Fetches employees **not** already assigned to the selected classes.
  Future<void> _fetchAvailableEmployees() async {
    setState(() => isLoadingEmployees = true);

    final allUsersSnapshot =
        await ref.read(allUsersProvider.future); // Fetch all users

    final List<UserModel> allUsers =
        allUsersSnapshot.where((user) => !user.isAdmin).toList();

    final List<UserModel> filteredUsers = allUsers.where((user) {
      return !selectedClasses.any((cls) => user.classesTaught.contains(cls));
    }).toList();

    setState(() {
      availableEmployees = filteredUsers
          .map((user) => {
                "email": user.email,
                "name": "${user.firstName} ${user.lastName}"
              })
          .toList();
      isLoadingEmployees = false;
    });
  }

  /// Assigns selected employees to the selected classes in Firestore.
  Future<void> _submitInstructorAssignment() async {
    if (selectedClasses.isEmpty || selectedEmployees.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();

    for (var employeeEmail in selectedEmployees) {
      // Update the user's classesTaught field
      final employeeRef = FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('authorized_users')
          .doc(employeeEmail);

      batch.update(employeeRef, {
        "classesTaught": FieldValue.arrayUnion(selectedClasses),
        "isInstructor": true,
      });

      // Update the instructors field in the classes collection
      for (var className in selectedClasses) {
        final classQuery = await FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('classes')
            .where("name", isEqualTo: className)
            .get();

        if (classQuery.docs.isNotEmpty) {
          final classRef = classQuery.docs.first.reference;
          batch.update(classRef, {
            "instructors": FieldValue.arrayUnion([employeeEmail])
          });
          print('Updated class $className with instructor $employeeEmail');
        } else {
          print('Class $className not found in Firestore');
        }
      }
    }

    try {
      await batch.commit();
      print('Batch commit successful');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Instructors added successfully!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      print('Error committing batch: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error adding instructors: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

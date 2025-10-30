import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dialog/class_details_dialog.dart';
import '../models/class_model.dart';

/// A widget that builds a popup menu for viewing classes.
class ViewClassesMenu extends ConsumerWidget {
  final String userEmail;
  final AsyncValue<List<ClassModel>> classData;

  const ViewClassesMenu({
    Key? key,
    required this.userEmail,
    required this.classData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Tooltip(
      message: "Classes",
      child: PopupMenuButton<String>(
        icon: CircleAvatar(
          radius: 20,
          backgroundColor: Colors.blueGrey[100],
          child: Icon(Icons.fitness_center, color: Colors.blueGrey[700]),
        ),
        tooltip: "Classes",
        onSelected: (String choice) {
          if (classData is AsyncData) {
            final allClasses = classData.asData!.value;
            if (choice == 'myClasses') {
              // Show only classes that contain the user as an instructor
              final myClasses = allClasses
                  .where((cls) => cls.instructors.contains(userEmail))
                  .toList();
              _showClassesDialog(context, myClasses, userEmail);
            } else if (choice == 'allClasses') {
              _showClassesDialog(context, allClasses, userEmail);
            }
          }
        },
        itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
          const PopupMenuItem<String>(
            value: 'myClasses',
            child: Text('My Classes'),
          ),
          const PopupMenuItem<String>(
            value: 'allClasses',
            child: Text('All Classes'),
          ),
        ],
      ),
    );
  }

  /// Helper method to show the classes in a dialog or popup.
  void _showClassesDialog(
    BuildContext context,
    List<ClassModel> classes, // Updated to accept List<ClassModel>
    String userEmail,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Classes'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: classes.map((cls) {
                  return ListTile(
                    title: Text(cls.name ?? 'Unnamed Class'),
                    // Use cls.name
                    subtitle: Text(cls.description ?? 'No description'),
                    // Use cls.description
                    onTap: () {
                      // Show details
                      Navigator.pop(context); // Dismiss the list dialog
                      showDialog(
                        context: context,
                        builder: (context) => ClassDetailsDialog(
                          classData: cls, // Pass the ClassModel object
                          userEmail: userEmail,
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
          ],
        );
      },
    );
  }
}

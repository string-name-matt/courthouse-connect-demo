import 'package:flutter/material.dart';

import '../dialog/add_instructor_dialog.dart';
import '../dialog/view_instructors_dialog.dart';

/// A widget that builds a popup menu for instructor management.
class InstructorManagementButton extends StatelessWidget {
  const InstructorManagementButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: "Instructor Management",
      child: PopupMenuButton<String>(
        icon: CircleAvatar(
          radius: 20,
          backgroundColor: Colors.blueGrey[100],
          child: Icon(Icons.person_add, color: Colors.blueGrey[700]),
        ),
        tooltip: "Instructor Management",
        onSelected: (String choice) {
          if (choice == 'Add Instructor') {
            showDialog(
              context: context,
              builder: (context) => const AddInstructorDialog(),
            );
          } else if (choice == 'View Instructors') {
            showDialog(
              context: context,
              builder: (context) => const ViewInstructorsDialog(),
            );
          }
        },
        itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
          const PopupMenuItem<String>(
            value: 'Add Instructor',
            child: ListTile(
              leading: Icon(Icons.person_add),
              title: Text('Add Instructor'),
            ),
          ),
          const PopupMenuItem<String>(
            value: 'View Instructors',
            child: ListTile(
              leading: Icon(Icons.people),
              title: Text('View Instructors'),
            ),
          ),
        ],
      ),
    );
  }
}
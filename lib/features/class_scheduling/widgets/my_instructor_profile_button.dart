import 'package:flutter/material.dart';
import 'package:ch_connect/features/class_scheduling/dialog/instructor_profile_dialog.dart'; // Adjust path as needed

/// A widget that builds a popup menu button to open the instructor profile dialog.
class MyInstructorProfileButton extends StatelessWidget {
  const MyInstructorProfileButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: "My Instructor Profile",
      child: PopupMenuButton<String>(
        icon: CircleAvatar(
          radius: 20,
          backgroundColor: Colors.blueGrey[100],
          child: Icon(Icons.person_pin, color: Colors.blueGrey[700]),
        ),
        tooltip: "My Instructor Profile",
        onSelected: (String choice) {
          if (choice == 'View Profile') {
            showDialog(
              context: context,
              builder: (context) => const InstructorProfileDialog(),
            );
          }
        },
        itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
          const PopupMenuItem<String>(
            value: 'View Profile',
            child: ListTile(
              leading: Icon(Icons.person_pin),
              title: Text('View Profile'),
            ),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';

import '../dialog/add_class_dialog.dart';
import '../dialog/schedule_class_time_dialog.dart'; // New import

/// A widget that builds a popup menu for adding a class.
class AddClassMenu extends StatelessWidget {
  const AddClassMenu({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: "Add Class",
      child: PopupMenuButton<String>(
        icon: CircleAvatar(
          radius: 20,
          backgroundColor: Colors.blueGrey[100],
          child: Icon(Icons.add, color: Colors.blueGrey[700]),
        ),
        tooltip: "Add Class",
        onSelected: (String choice) {
          if (choice == 'Create New Class') {
            showDialog(
              context: context,
              builder: (context) => const AddClassDialog(),
            );
          } else if (choice == 'Schedule Class Time') {
            showDialog(
              context: context,
              builder: (context) => const ScheduleClassTimeDialog(), // Updated reference
            );
          }
        },
        itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
          const PopupMenuItem<String>(
            value: 'Create New Class',
            child: ListTile(
              leading: Icon(Icons.add),
              title: Text('Create New Class'),
            ),
          ),
          const PopupMenuItem<String>(
            value: 'Schedule Class Time',
            child: ListTile(
              leading: Icon(Icons.event_available),
              title: Text('Schedule Class Time'),
            ),
          ),
        ],
      ),
    );
  }
}
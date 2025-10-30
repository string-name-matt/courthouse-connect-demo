import 'package:ch_connect/features/class_scheduling/dialog/settings_dialog.dart'; // Adjust path as needed
import 'package:flutter/material.dart';

/// A widget that builds a popup menu button to open the settings dialog.
class SettingsButton extends StatelessWidget {
  const SettingsButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: "Settings",
      child: PopupMenuButton<String>(
        icon: CircleAvatar(
          radius: 20,
          backgroundColor: Colors.blueGrey[100],
          child: Icon(Icons.settings, color: Colors.blueGrey[700]),
        ),
        tooltip: "Settings",
        onSelected: (String choice) {
          if (choice == 'Open Settings') {
            showDialog(
              context: context,
              builder: (context) => const SettingsDialog(),
            );
          }
        },
        itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
          const PopupMenuItem<String>(
            value: 'Open Settings',
            child: ListTile(
              leading: Icon(Icons.settings),
              title: Text('Open Settings'),
            ),
          ),
        ],
      ),
    );
  }
}

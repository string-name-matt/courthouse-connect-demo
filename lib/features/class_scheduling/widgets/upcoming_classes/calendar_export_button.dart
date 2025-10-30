import 'package:flutter/material.dart';

/// Builds the Calendar Export Button with Menu Options
class CalendarExportButton extends StatelessWidget {
  final BuildContext context;

  const CalendarExportButton({
    Key? key,
    required this.context,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.calendar_today_rounded, color: Colors.blueGrey),
      tooltip: "Export to Calendar",
      onSelected: (String choice) {
        ScaffoldMessenger.of(this.context).showSnackBar(
          SnackBar(
            content: Text("$choice export coming soon!"),
            duration: const Duration(seconds: 2),
          ),
        );
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        const PopupMenuItem<String>(
          value: 'Google Calendar',
          child: ListTile(
            leading:
                Icon(Icons.calendar_today_outlined, color: Colors.blueGrey),
            title: Text('Export to Google Calendar'),
          ),
        ),
        PopupMenuItem<String>(
          value: 'iCalendar',
          child: ListTile(
            leading: Icon(Icons.calendar_month, color: Colors.grey[600]),
            title: const Text('Export to iCalendar'),
          ),
        ),
      ],
    );
  }
}

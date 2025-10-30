import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../dialogs/add_day_time_dialog.dart';

class SchedulesListView extends StatelessWidget {
  final String businessId;
  final String programId;

  const SchedulesListView({
    Key? key,
    required this.businessId,
    required this.programId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isMobileDevice = MediaQuery.of(context).size.width < 600;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('businesses')
          .doc(businessId)
          .collection('programs')
          .doc(programId)
          .collection('schedules')
          .orderBy('startTime')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(
                color: Theme.of(context).primaryColor),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'No schedules available. Click "+" to add a schedule.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }

        // Group schedules by title
        final groupedSchedules = <String, List<QueryDocumentSnapshot>>{};
        for (var doc in snapshot.data!.docs) {
          final title = doc['title'] ?? 'Unnamed Class';
          if (!groupedSchedules.containsKey(title)) {
            groupedSchedules[title] = [];
          }
          groupedSchedules[title]!.add(doc);
        }

        return Padding(
          padding: const EdgeInsets.all(30.0),
          child: Wrap(
            spacing: 16.0, // Spacing between cards
            runSpacing: 16.0, // Spacing between rows
            alignment: WrapAlignment.start,
            children: groupedSchedules.keys.map((classTitle) {
              final schedules = groupedSchedules[classTitle]!;

              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isMobileDevice
                      ? double.infinity
                      : 400, // Control card width
                ),
                child: Card(
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.blueGrey.shade50,
                          Colors.blueGrey.shade100,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Class title
                        Text(
                          classTitle,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Colors.blueGrey.shade800,
                              ),
                        ),
                        const SizedBox(height: 8),

                        // List of days and times
                        ...schedules.map((schedule) {
                          final startTime =
                              (schedule['startTime'] as Timestamp).toDate();
                          final endTime =
                              (schedule['endTime'] as Timestamp).toDate();
                          final recurrence = schedule['recurrence'];
                          final weekday = schedule['weekday'];

                          // Determine display for day
                          String dayDisplay = recurrence == 'One-Time'
                              ? DateFormat.yMMMd().format(startTime)
                              : weekday ?? DateFormat.EEEE().format(startTime);

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    '$dayDisplay: ${DateFormat.jm().format(startTime)} - ${DateFormat.jm().format(endTime)}',
                                    style: const TextStyle(
                                        fontSize: 16, color: Colors.blueGrey),
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Colors.blueGrey),
                                      onPressed: () {
                                        // TODO: Implement Edit functionality
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () {
                                        _deleteSchedule(context, schedule.id);
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),

                        // Add new day/time button
                        TextButton.icon(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AddDayTimeDialog(
                                onSave: (recurrence, weekday, startTime,
                                    endTime) async {
                                  try {
                                    // Save the new schedule to Firestore
                                    await FirebaseFirestore.instance
                                        .collection('businesses')
                                        .doc(businessId)
                                        .collection('programs')
                                        .doc(programId)
                                        .collection('schedules')
                                        .add({
                                      'title': classTitle,
                                      'weekday': recurrence == "Weekly"
                                          ? weekday
                                          : null,
                                      'startTime': DateTime(
                                        DateTime.now().year,
                                        DateTime.now().month,
                                        DateTime.now().day,
                                        startTime.hour,
                                        startTime.minute,
                                      ),
                                      'endTime': DateTime(
                                        DateTime.now().year,
                                        DateTime.now().month,
                                        DateTime.now().day,
                                        endTime.hour,
                                        endTime.minute,
                                      ),
                                      'recurrence': recurrence,
                                      'description': '',
                                      'createdAt': Timestamp.now(),
                                    });

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Schedule added successfully')),
                                    );
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              'Failed to add schedule: $e')),
                                    );
                                  }
                                },
                              ),
                            );
                          },
                          icon: const Icon(Icons.access_time_filled_sharp,
                              color: Colors.blueGrey),
                          label: const Text('Add Day/Time',
                              style: TextStyle(color: Colors.blueGrey)),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Future<void> _deleteSchedule(BuildContext context, String scheduleId) async {
    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(businessId)
          .collection('programs')
          .doc(programId)
          .collection('schedules')
          .doc(scheduleId)
          .delete();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Schedule deleted successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete schedule: $e')),
      );
    }
  }
}

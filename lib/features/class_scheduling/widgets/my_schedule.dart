import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/user_provider.dart';

class MyScheduleSection extends ConsumerWidget {
  const MyScheduleSection({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userData = ref.watch(userDataProvider);

    return userData.when(
      data: (user) {
        if (user == null || !user.isInstructor) {
          return const SizedBox(); // Hide if not an instructor
        }

        // Dummy Data (Replace Later with Firestore Data)
        final List<Map<String, dynamic>> dummyMySchedule = [
          {
            'name': 'R30',
            'location': 'South Salem',
            'date': 'Feb 12, 2025',
            'startTime': '6:00 AM',
            'endTime': '7:00 AM',
          },
          {
            'name': 'Power30',
            'location': 'Keizer',
            'date': 'Feb 13, 2025',
            'startTime': '5:30 PM',
            'endTime': '6:00 PM',
          },
          {
            'name': 'Age Strong',
            'location': 'Lancaster',
            'date': 'Feb 14, 2025',
            'startTime': '9:00 AM',
            'endTime': '10:00 AM',
          },
        ];

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1550),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                const Padding(
                  padding: EdgeInsets.only(top: 40.0, bottom: 5.0, left: 60.0),
                  child: Text(
                    'Today\'s Schedule',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey,
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(left: 60, right: 60),
                  child: Divider(
                    color: Colors.blueGrey[200],
                    thickness: 1,
                  ),
                ),
                const SizedBox(height: 5),

                // My Schedule List
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 50),
                  itemCount: dummyMySchedule.length,
                  itemBuilder: (context, index) {
                    final schedule = dummyMySchedule[index];
                    return _buildScheduleCard(schedule);
                  },
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }

  /// Builds a single schedule card
  Widget _buildScheduleCard(Map<String, dynamic> schedule) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      elevation: 4,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          schedule['name'],
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(schedule['location'],
                style: const TextStyle(fontSize: 14, color: Colors.black87)),
            Text(
              '${schedule['date']} | ${schedule['startTime']} - ${schedule['endTime']}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

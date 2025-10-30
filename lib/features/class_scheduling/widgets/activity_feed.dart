import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ActivityFeed extends ConsumerWidget {
  const ActivityFeed({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Dummy Data (Replace with Firestore Data Later)
    final List<Map<String, dynamic>> dummyActivity = [
      {
        'profilePicture': 'assets/images/default_profile.png',
        'name': 'Drew Baker',
        'activity': 'just completed his 400th R30 class!',
        'time': '2 min ago',
      },
      {
        'profilePicture': 'assets/images/default_profile.png',
        'name': 'Jessica Edmiston',
        'activity': 'requested a sub for R30.',
        'time': '10 min ago',
      },
      {
        'profilePicture': 'assets/images/default_profile.png',
        'name': 'Stefanie Groves',
        'activity': 'requested a sub for Age Restore',
        'time': '20 min ago',
      },
    ];

    return Container(
      width: 360, // Fixed width for right-side panel
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: Colors.blueGrey.shade200, width: 1),
        ),
        color: Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: Text(
              'Activity Feed',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey,
              ),
            ),
          ),
          Divider(color: Colors.blueGrey[200]),

          // Activity List
          Expanded(
            child: ListView.builder(
              itemCount: dummyActivity.length,
              itemBuilder: (context, index) {
                final activity = dummyActivity[index];
                return _buildActivityTile(activity);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a single activity tile
  Widget _buildActivityTile(Map<String, dynamic> activity) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 2,
        child: ListTile(
          leading: CircleAvatar(
            radius: 24,
            backgroundImage: AssetImage(activity['profilePicture']),
          ),
          title: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 14, color: Colors.black),
              children: [
                TextSpan(
                  text: '${activity['name']} ',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(text: activity['activity']),
              ],
            ),
          ),
          subtitle: Text(
            activity['time'],
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          trailing: IconButton(
            icon:
                const Icon(Icons.thumb_up_alt_outlined, color: Colors.blueGrey),
            onPressed: () {
              // TODO: Implement like functionality
            },
          ),
        ),
      ),
    );
  }
}

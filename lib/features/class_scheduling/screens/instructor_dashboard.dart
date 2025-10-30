import 'package:ch_connect/features/class_scheduling/widgets/missing_class_count_section/missing_class_count_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/user_provider.dart';
import '../../home/main/main_screen.dart';
import '../widgets/activity_feed.dart';
import '../widgets/instructor_profile_section.dart';
import '../widgets/my_schedule.dart';
import '../widgets/sub_request/sub_requests_section.dart';
import '../widgets/upcoming_classes/upcoming_classes_section.dart';

class InstructorDashboard extends ConsumerWidget {
  const InstructorDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userData = ref.watch(userDataProvider);
    final isClassTabActive = ref.watch(isClassScheduleTabActiveProvider);

    return userData.when(
      data: (user) {
        if (user == null || user.isInstructor == false) {
          return const Center(child: Text('Unauthorized access.'));
        }

        // 🧠 Conditionally load stream widgets only when this tab is visible
        final classWidgets = isClassTabActive
            ? const [
                MissingClassCountsSection(),
                SizedBox(height: 15),
                MyUpcomingClassesSection(),
                SizedBox(height: 15),
                SubRequestsSection(),
                SizedBox(height: 15),
                MyScheduleSection(),
                SizedBox(height: 15),
              ]
            : [
                const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ];

        return Scaffold(
          body: Row(
            children: [
              // Main Content Area (Scrollable with pinned profile)
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return CustomScrollView(
                      slivers: [
                        // Pinned SliverAppBar for InstructorProfileSection
                        SliverAppBar(
                          pinned: true,
                          backgroundColor:
                              Theme.of(context).scaffoldBackgroundColor,
                          expandedHeight: 150.0,
                          flexibleSpace: const FlexibleSpaceBar(
                            background: InstructorProfileSection(),
                          ),
                        ),
                        // Scrollable Content
                        SliverList(
                          delegate: SliverChildListDelegate(classWidgets),
                        ),
                      ],
                    );
                  },
                ),
              ),
              // Right-Side Persistent Activity Feed
              const ActivityFeed(),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }
}

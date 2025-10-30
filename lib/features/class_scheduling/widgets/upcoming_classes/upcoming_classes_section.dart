import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../utils/utils.dart'; // Import for isMobile
import '../../../authentication/providers/user_provider.dart';
import '../../../home/main/main_screen.dart';
import '../../providers/class_instance_provider.dart';
import '../../providers/class_provider.dart';
import 'class_card.dart';

class MyUpcomingClassesSection extends ConsumerStatefulWidget {
  const MyUpcomingClassesSection({Key? key}) : super(key: key);

  @override
  _MyUpcomingClassesSectionState createState() =>
      _MyUpcomingClassesSectionState();
}

class _MyUpcomingClassesSectionState
    extends ConsumerState<MyUpcomingClassesSection> {
  Timer? _timer;
  int _currentPage = 0;
  late PageController _pageController;
  final double _viewportFraction = 0.25; // Show approximately 4 classes at once

  @override
  void initState() {
    super.initState();
    // Initialize the PageController
    _pageController = PageController(
      viewportFraction: _viewportFraction,
      initialPage: 0,
    );
    // Start a timer to update the UI every minute
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      // Force a refresh of the classInstancesProvider to ensure the stream updates
      ref.invalidate(classInstancesProvider);
      setState(() {
        // Trigger a rebuild to re-evaluate the time-based filter
        // print("setState called to rebuild MyUpcomingClassesSection");
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userData = ref.watch(userDataProvider);
    final isClassTabActive = ref.watch(isClassScheduleTabActiveProvider);

// 🛡️ Guard Firestore-based streams
    final classInstances = isClassTabActive
        ? ref.watch(classInstancesProvider)
        : const AsyncValue.loading();

    final classes = isClassTabActive
        ? ref.watch(classProvider)
        : const AsyncValue.loading();

    final mobile = isMobile(context); // Detect if on mobile

    return userData.when(
      data: (user) {
        if (user == null || !user.isInstructor) {
          print("User is null or not an instructor");
          return const SizedBox();
        }

        return classInstances.when(
          data: (instances) {
            final now = DateTime.now();
            print("Current time (local): $now");
            // Convert now to UTC for comparison with Firestore Timestamps
            final nowUtc = now.toUtc();
            print("Current time (UTC): $nowUtc");

            final upcomingClasses = instances.where((instance) {
              if (instance.startTime == null || instance.endTime == null) {
                print("Instance ${instance.id} has null startTime or endTime");
                return false;
              }
              // Convert DateTime to UTC (already a DateTime, no toDate() needed)
              final startTimeUtc = instance.startTime!.toUtc();
              // Compare in UTC
              final isUpcoming = instance.instructor == user.email &&
                  startTimeUtc.isAfter(nowUtc);
              print(
                  "Instance ${instance.id}: startTime (local)=${instance.startTime}, startTime (UTC)=$startTimeUtc, isUpcoming=$isUpcoming");
              return isUpcoming;
            }).toList();

            print("Upcoming classes count: ${upcomingClasses.length}");

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1750),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(
                          top: 10.0, bottom: 5.0, left: 60.0, right: 60),
                      child: Text(
                        'My Upcoming Classes',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ),
                    // CalendarExportButton(context: context),
                    Padding(
                      padding: const EdgeInsets.only(left: 60, right: 60),
                      child: Divider(
                        color: Colors.grey[300],
                        thickness: 1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    SizedBox(
                      height: 240,
                      child: upcomingClasses.isEmpty
                          ? const Center(
                              child: Text(
                                'No upcoming classes',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            )
                          : mobile
                              ? ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 50),
                                  itemCount: upcomingClasses.length,
                                  itemBuilder: (context, index) {
                                    final instance = upcomingClasses[index];
                                    return ClassCard(
                                      key: ValueKey(instance.id),
                                      context: context,
                                      instance: instance,
                                      classes: classes.value ?? [],
                                      ref: ref,
                                    );
                                  },
                                ).animate().fadeIn(duration: 800.ms).slide(
                                    begin: const Offset(-0.1, 0),
                                    duration: 200.ms,
                                  )
                              : Stack(
                                  children: [
                                    PageView.builder(
                                      controller: _pageController,
                                      onPageChanged: (index) {
                                        setState(() {
                                          _currentPage = index;
                                        });
                                      },
                                      padEnds: false,
                                      itemCount: upcomingClasses.length,
                                      itemBuilder: (context, index) {
                                        final instance = upcomingClasses[index];
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8.0),
                                          child: ClassCard(
                                            key: ValueKey(instance.id),
                                            context: context,
                                            instance: instance,
                                            classes: classes.value ?? [],
                                            ref: ref,
                                          ),
                                        );
                                      },
                                    ).animate().fadeIn(duration: 800.ms).slide(
                                          begin: const Offset(-0.1, 0),
                                          duration: 200.ms,
                                        ),
                                    if (_currentPage > 0)
                                      Positioned(
                                        left: 0,
                                        top: 0,
                                        bottom: 0,
                                        child: IconButton(
                                          iconSize: 48,
                                          icon: Icon(
                                            Icons.arrow_back_ios,
                                            color: Colors.blueGrey[700],
                                          ),
                                          onPressed: () {
                                            if (_currentPage > 0) {
                                              final visibleItems =
                                                  (1 / _viewportFraction)
                                                      .round();
                                              final jumpSize = visibleItems
                                                  .clamp(
                                                      1,
                                                      upcomingClasses.length -
                                                          _currentPage)
                                                  .toInt();
                                              final newPage =
                                                  _currentPage - jumpSize;
                                              _pageController.animateToPage(
                                                newPage,
                                                duration: const Duration(
                                                    milliseconds: 400),
                                                curve: Curves.easeInOut,
                                              );
                                              setState(() {
                                                _currentPage = newPage;
                                              });
                                            }
                                          },
                                        ),
                                      ),
                                    if (_currentPage <
                                        upcomingClasses.length -
                                            (1 / _viewportFraction).ceil())
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        bottom: 0,
                                        child: IconButton(
                                          iconSize: 48,
                                          icon: Icon(
                                            Icons.arrow_forward_ios,
                                            color: Colors.blueGrey[700],
                                          ),
                                          onPressed: () {
                                            if (_currentPage <
                                                upcomingClasses.length - 1) {
                                              final visibleItems =
                                                  (1 / _viewportFraction)
                                                      .round();
                                              final remainingItems =
                                                  upcomingClasses.length -
                                                      _currentPage;
                                              final jumpSize = visibleItems
                                                  .clamp(1, remainingItems)
                                                  .toInt();
                                              final newPage =
                                                  _currentPage + jumpSize;
                                              _pageController.animateToPage(
                                                newPage,
                                                duration: const Duration(
                                                    milliseconds: 400),
                                                curve: Curves.easeInOut,
                                              );
                                              setState(() {
                                                _currentPage = newPage;
                                              });
                                            }
                                          },
                                        ),
                                      ),
                                  ],
                                ),
                    ),
                  ],
                ),
              ),
            );
          },
          loading: () => const Center(
            child: SizedBox(
              height: 210,
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
          error: (error, stack) => Center(
            child: SizedBox(
              height: 210,
              child: Text('Error: $error'),
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../utils/utils.dart'; // Import for isMobile
import '../../../authentication/providers/user_provider.dart';
import '../../providers/class_instance_provider.dart';
import '../../providers/class_provider.dart';
import 'missing_class_count_card.dart';

class MissingClassCountsSection extends ConsumerStatefulWidget {
  const MissingClassCountsSection({Key? key}) : super(key: key);

  @override
  _MissingClassCountsSectionState createState() =>
      _MissingClassCountsSectionState();
}

class _MissingClassCountsSectionState
    extends ConsumerState<MissingClassCountsSection> {
  final Map<String, bool> _isFadingOut = {};
  Timer? _timer;
  int _currentPage = 0;
  late PageController _pageController;
  final double _viewportFraction = 0.18; // Show approximately 4 cards at once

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
      print(
          "Timer triggered at ${DateTime.now()} for MissingClassCountsSection");
      // Force a refresh of the classInstancesProvider to ensure the stream updates
      ref.invalidate(classInstancesProvider);
      setState(() {
        print("setState called to rebuild MissingClassCountsSection");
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
    final classInstances = ref.watch(classInstancesProvider);
    final classes = ref.watch(classProvider);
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
            final nowUtc = now.toUtc();
            print("Current time (UTC): $nowUtc");

            final missingCounts = instances.where((instance) {
              if (instance.startTime == null || instance.endTime == null) {
                print("Instance ${instance.id} has null startTime or endTime");
                return false;
              }
              // Convert DateTime to UTC (already a DateTime, no toDate() needed)
              final startTimeUtc = instance.startTime!.toUtc();
              // Include classes where startTime is before now and classCount is null
              final needsClassCount = instance.instructor == user.email &&
                  startTimeUtc.isBefore(nowUtc) &&
                  instance.classCount == null;
              print(
                  "Instance ${instance.id}: startTime (local)=${instance.startTime}, startTime (UTC)=$startTimeUtc, classCount=${instance.classCount}, needsClassCount=$needsClassCount");
              return needsClassCount;
            }).toList();

            print("Missing class counts count: ${missingCounts.length}");

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                return FadeTransition(opacity: animation, child: child);
              },
              child: missingCounts.isEmpty
                  ? const SizedBox() // Collapses when empty
                  : Container(
                      color: Colors.red[50],
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1750),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(
                                    top: 10.0,
                                    bottom: 5.0,
                                    left: 60.0,
                                    right: 60),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Missing Class Counts',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: 60, right: 60),
                                child: Divider(
                                  color: Colors.red[200],
                                  thickness: 1,
                                ),
                              ),
                              const SizedBox(height: 5),
                              SizedBox(
                                height: 220,
                                child: mobile
                                    ? ListView.builder(
                                        scrollDirection: Axis.horizontal,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 50),
                                        itemCount: missingCounts.length,
                                        itemBuilder: (context, index) {
                                          final instance = missingCounts[index];
                                          return AnimatedSwitcher(
                                            duration: const Duration(
                                                milliseconds: 300),
                                            transitionBuilder:
                                                (child, animation) {
                                              return FadeTransition(
                                                opacity: animation,
                                                child: child,
                                              );
                                            },
                                            child: _isFadingOut[instance.id] ??
                                                    false
                                                ? const SizedBox.shrink()
                                                : MissingClassCountCard(
                                                    key: ValueKey(instance.id),
                                                    instance: instance,
                                                    classes:
                                                        classes.value ?? [],
                                                    onCountSubmitted: () {
                                                      setState(() {
                                                        _isFadingOut[
                                                            instance.id] = true;
                                                      });
                                                      Future.delayed(
                                                          const Duration(
                                                              milliseconds:
                                                                  300), () {
                                                        setState(() {
                                                          _isFadingOut.remove(
                                                              instance.id);
                                                        });
                                                      });
                                                    },
                                                  ),
                                          );
                                        },
                                      )
                                        .animate()
                                        .fadeIn(duration: 800.ms)
                                        .slide(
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
                                            itemCount: missingCounts.length,
                                            itemBuilder: (context, index) {
                                              final instance =
                                                  missingCounts[index];
                                              return Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8.0),
                                                child: AnimatedSwitcher(
                                                  duration: const Duration(
                                                      milliseconds: 300),
                                                  transitionBuilder:
                                                      (child, animation) {
                                                    return FadeTransition(
                                                      opacity: animation,
                                                      child: child,
                                                    );
                                                  },
                                                  child: _isFadingOut[
                                                              instance.id] ??
                                                          false
                                                      ? const SizedBox.shrink()
                                                      : MissingClassCountCard(
                                                          key: ValueKey(
                                                              instance.id),
                                                          instance: instance,
                                                          classes:
                                                              classes.value ??
                                                                  [],
                                                          onCountSubmitted: () {
                                                            setState(() {
                                                              _isFadingOut[
                                                                      instance
                                                                          .id] =
                                                                  true;
                                                            });
                                                            Future.delayed(
                                                                const Duration(
                                                                    milliseconds:
                                                                        300),
                                                                () {
                                                              setState(() {
                                                                _isFadingOut
                                                                    .remove(
                                                                        instance
                                                                            .id);
                                                              });
                                                            });
                                                          },
                                                        ),
                                                ),
                                              );
                                            },
                                          )
                                              .animate()
                                              .fadeIn(duration: 800.ms)
                                              .slide(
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
                                                            missingCounts
                                                                    .length -
                                                                _currentPage)
                                                        .toInt();
                                                    final newPage =
                                                        _currentPage - jumpSize;
                                                    _pageController
                                                        .animateToPage(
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
                                              missingCounts.length -
                                                  (1 / _viewportFraction)
                                                      .ceil())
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
                                                      missingCounts.length -
                                                          1) {
                                                    final visibleItems =
                                                        (1 / _viewportFraction)
                                                            .round();
                                                    final remainingItems =
                                                        missingCounts.length -
                                                            _currentPage;
                                                    final jumpSize =
                                                        visibleItems
                                                            .clamp(1,
                                                                remainingItems)
                                                            .toInt();
                                                    final newPage =
                                                        _currentPage + jumpSize;
                                                    _pageController
                                                        .animateToPage(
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
                      ),
                    ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => const Center(
            child: Text(
              'Error loading missing class counts. Please try again later.',
              style: TextStyle(color: Colors.red),
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }
}

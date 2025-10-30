import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/providers/user_provider.dart';
import '../../providers/class_instance_provider.dart';
import '../../providers/class_provider.dart';
import 'missing_class_count_card.dart'; // Import the new card

class MissingClassCountsSection extends ConsumerStatefulWidget {
  const MissingClassCountsSection({Key? key}) : super(key: key);

  @override
  _MissingClassCountsSectionState createState() =>
      _MissingClassCountsSectionState();
}

class _MissingClassCountsSectionState
    extends ConsumerState<MissingClassCountsSection> {
  final Map<String, bool> _isFadingOut =
      {}; // Track fading state per instance ID

  @override
  Widget build(BuildContext context) {
    final userData = ref.watch(userDataProvider);
    final classInstances = ref.watch(classInstancesProvider);
    final classes = ref.watch(classProvider);

    return userData.when(
      data: (user) {
        if (user == null || !user.isInstructor) {
          return const SizedBox();
        }

        return classInstances.when(
          data: (instances) {
            final now = DateTime.now().toUtc(); // Use UTC for consistency
            final missingCounts = instances.where((instance) {
              if (instance.startTime == null || instance.endTime == null) {
                return false;
              }
              final isPastEndTime = instance.endTime!.toUtc().isBefore(now);
              return instance.instructor == user.email &&
                  isPastEndTime &&
                  instance.classCount == null;
            }).toList();

            if (missingCounts.isEmpty) {
              return const SizedBox();
            }

            return Container(
              color: Colors.red[50],
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1750),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(
                            top: 10.0, bottom: 5.0, left: 60.0, right: 60),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                        padding: const EdgeInsets.only(left: 60, right: 60),
                        child: Divider(
                          color: Colors.red[200],
                          thickness: 1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      SizedBox(
                        height: 250, // Adjusted for new card height
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 50),
                          itemCount: missingCounts.length,
                          itemBuilder: (context, index) {
                            final instance = missingCounts[index];
                            return AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              transitionBuilder: (child, animation) {
                                return FadeTransition(
                                  opacity: animation,
                                  child: child,
                                );
                              },
                              child: _isFadingOut[instance.id] ?? false
                                  ? const SizedBox.shrink()
                                  : MissingClassCountCard(
                                      key: ValueKey(instance.id),
                                      instance: instance,
                                      classes: classes.value ?? [],
                                      onCountSubmitted: () {
                                        setState(() {
                                          _isFadingOut[instance.id] = true;
                                        });
                                        Future.delayed(
                                            const Duration(milliseconds: 300),
                                            () {
                                          setState(() {
                                            _isFadingOut.remove(instance.id);
                                          });
                                        });
                                      },
                                    ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          loading: () => const SizedBox(),
          error: (error, stack) => const Center(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Text(
                'Error loading missing class counts. Please try again later.',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ),
        );
      },
      loading: () => const SizedBox(),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }
}

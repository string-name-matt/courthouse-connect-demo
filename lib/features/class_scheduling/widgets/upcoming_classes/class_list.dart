import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart'; // Import shimmer package

import '../../models/class_instance_model.dart';
import '../../models/class_model.dart';
import 'calendar_export_button.dart';
import 'class_card.dart';

/// Builds the upcoming classes list as a horizontal scrollable list
class ClassList extends ConsumerWidget {
  // Changed to ConsumerWidget
  final BuildContext context;
  final List<ClassInstanceModel> upcomingClasses;
  final AsyncValue<List<ClassModel>> classes;

  const ClassList({
    Key? key,
    required this.context,
    required this.upcomingClasses,
    required this.classes,
  }) : super(key: key);

  // Helper method to build a shimmer placeholder for a card
  Widget _buildShimmerCard() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: SizedBox(
        width: 280,
        child: Card(
          clipBehavior: Clip.antiAlias,
          margin: const EdgeInsets.only(top: 10, left: 20.0, bottom: 10.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.blueGrey.withOpacity(0.2), width: 1),
          ),
          elevation: 4,
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  color: Colors.grey[200], // Simulates background image loading
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Placeholder for class name
                    Container(
                      width: 150,
                      height: 20,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    // Placeholder for location
                    Row(
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 100,
                          height: 18,
                          color: Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Placeholder for date
                    Row(
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 120,
                          height: 18,
                          color: Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Placeholder for time
                    Row(
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 80,
                          height: 18,
                          color: Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Placeholder for button or text
                    Container(
                      width: 100,
                      height: 12,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1750),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                  top: 20.0, bottom: 5.0, left: 60.0, right: 60),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text(
                        'My Upcoming Classes',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueGrey,
                        ),
                      ),
                      const SizedBox(width: 8),
                      CalendarExportButton(context: context),
                    ],
                  ),
                ],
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
            SizedBox(
              height: 250,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 50),
                itemCount: upcomingClasses.length,
                itemBuilder: (context, index) {
                  final instance = upcomingClasses[index];
                  return classes.when(
                    data: (classList) => ClassCard(
                        ref: ref,
                        context: context,
                        instance: instance,
                        classes: classList),
                    loading: () => _buildShimmerCard(),
                    error: (error, stack) => _buildShimmerCard(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

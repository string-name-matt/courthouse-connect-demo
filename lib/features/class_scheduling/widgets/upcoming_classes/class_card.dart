import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../notification_system/models/notification_model.dart';
import '../../../../notification_system/services/notification_service.dart';
import '../../models/class_instance_model.dart';
import '../../models/class_model.dart';
import '../../providers/class_instance_provider.dart';

class ClassCard extends ConsumerWidget {
  final BuildContext context;
  final ClassInstanceModel instance;
  final List<ClassModel> classes;
  final WidgetRef ref;

  const ClassCard({
    Key? key,
    required this.context,
    required this.instance,
    required this.classes,
    required this.ref,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateFormat = DateFormat('MMM d, yyyy');
    final shortDateFormat = DateFormat('M/d/yy');
    final dayFormat = DateFormat('EEEE');
    final timeFormat = DateFormat('h:mm a');

    final classModel = classes.firstWhere(
      (cls) => cls.id == instance.classId,
      orElse: () => ClassModel(
        id: '',
        name: 'Unknown Class',
        description: '',
        locations: [],
        instructors: [],
        classLogoUrl: '',
        subRequested: false,
        attendanceTracking: [],
      ),
    );

    final now = DateTime.now().toUtc();
    final thirtyMinutesFromNow = now.add(const Duration(minutes: 30));
    final isSubRequestAvailable = instance.startTime != null &&
        instance.startTime!.toUtc().isAfter(thirtyMinutesFromNow);

    String? timeRemaining;
    if (instance.startTime != null) {
      final difference = instance.startTime!.difference(now);
      if (difference.inMinutes > 0) {
        if (difference.inHours > 0) {
          timeRemaining =
              'Starts in ${difference.inHours}h ${difference.inMinutes.remainder(60)}m';
        } else {
          timeRemaining = 'Starts in ${difference.inMinutes}m';
        }
      }
    }

    print(
        'Debug: subRequested=${instance.subRequested}, subRequestedBy=${instance.subRequestedBy}, instructor=${instance.instructor}, status=${instance.status}, isSubRequestAvailable=$isSubRequestAvailable');

    return SizedBox(
      width: 300,
      height: 300,
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(top: 10, left: 10.0, bottom: 10.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.blueGrey.withOpacity(0.2), width: 1),
        ),
        elevation: 4,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: 0.65,
                child: CachedNetworkImage(
                  imageUrl: classModel.classLogoUrl.isNotEmpty
                      ? classModel.classLogoUrl
                      : 'assets/images/ch_logo_main.png',
                  fit: BoxFit.contain,
                  errorWidget: (context, url, error) {
                    print('Image loading error: $error for URL: $url');
                    return Container(color: Colors.grey[200]);
                  },
                  placeholder: (context, url) => Shimmer.fromColors(
                    baseColor: Colors.grey[300]!,
                    highlightColor: Colors.grey[100]!,
                    child: Container(color: Colors.grey[200]),
                  ),
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.9),
                    Colors.blueGrey[50]!.withOpacity(0.9),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          classModel.name,
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                color: Colors.black26,
                                offset: Offset(1.0, 1.0),
                                blurRadius: 1.0,
                              ),
                            ],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.location_on,
                                size: 14, color: Colors.blueGrey[700]),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                instance.location ?? 'Unknown Location',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.blueGrey[700],
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.calendar_today,
                                size: 14, color: Colors.blueGrey[600]),
                            const SizedBox(width: 4),
                            Text(
                              instance.startTime != null
                                  ? '${dayFormat.format(instance.startTime!)} - ${shortDateFormat.format(instance.startTime!)}'
                                  : 'No Date',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.blueGrey[600],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.access_time,
                                size: 14, color: Colors.blueGrey[600]),
                            const SizedBox(width: 4),
                            Text(
                              instance.startTime != null &&
                                      instance.endTime != null
                                  ? '${timeFormat.format(instance.startTime!)} - ${timeFormat.format(instance.endTime!)}'
                                  : 'No Time',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.blueGrey[600],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(
                      height: 30,
                      child: Center(
                        child: () {
                          if (instance.status == ClassInstanceStatus.upcoming) {
                            if (!instance.subRequested &&
                                isSubRequestAvailable) {
                              return SizedBox(
                                width: 120,
                                child: ElevatedButton(
                                  onPressed: () async {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Request Substitute'),
                                        content: const Text(
                                          'You are requesting a sub. Please note: you are responsible for instructing this class until your sub request has been filled.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () async {
                                              try {
                                                await FirebaseFirestore.instance
                                                    .collection('businesses')
                                                    .doc(
                                                        'courthouse_club_fitness')
                                                    .collection(
                                                        'class_instances')
                                                    .doc(instance.id)
                                                    .update({
                                                  'subRequested': true,
                                                  'subRequestedBy':
                                                      instance.instructor,
                                                  'status': 'sub_pending',
                                                });

                                                final classModel =
                                                    classes.firstWhere(
                                                  (cls) =>
                                                      cls.id ==
                                                      instance.classId,
                                                  orElse: () => ClassModel(
                                                    id: '',
                                                    name: 'Unknown Class',
                                                    description: '',
                                                    locations: [],
                                                    instructors: [],
                                                    classLogoUrl: '',
                                                    subRequested: false,
                                                    attendanceTracking: [],
                                                  ),
                                                );

                                                for (String instructorEmail
                                                    in classModel.instructors) {
                                                  if (instructorEmail !=
                                                      instance.instructor) {
                                                    await NotificationService
                                                        .sendToClassInstructors(
                                                      instructorEmails: classModel
                                                          .instructors
                                                          .where((e) =>
                                                              e !=
                                                              instance
                                                                  .instructor)
                                                          .toList(),
                                                      message:
                                                          "A sub is available for ${classModel.name} on ${dateFormat.format(instance.startTime!)} from ${timeFormat.format(instance.startTime!)} to ${timeFormat.format(instance.endTime!)}",
                                                      type: NotificationType
                                                          .subRequestAvailable,
                                                      data: {
                                                        'instanceId':
                                                            instance.id
                                                      },
                                                    );
                                                  }
                                                }

                                                Navigator.pop(context);
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                        'Sub request submitted successfully!'),
                                                    duration:
                                                        Duration(seconds: 2),
                                                  ),
                                                );
                                                ref.refresh(
                                                    classInstancesProvider);
                                              } catch (e) {
                                                Navigator.pop(context);
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                        'Error requesting sub: $e'),
                                                    duration: const Duration(
                                                        seconds: 2),
                                                  ),
                                                );
                                              }
                                            },
                                            child: const Text('Accept'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isSubRequestAvailable
                                        ? Colors.red[400]
                                        : Colors.grey[400],
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                  ),
                                  child: const Text(
                                    'Request Sub',
                                    style: TextStyle(fontSize: 12),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              );
                            } else if (timeRemaining != null &&
                                !isSubRequestAvailable) {
                              return Text(
                                timeRemaining,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.blueGrey[600],
                                  fontStyle: FontStyle.italic,
                                ),
                                textAlign: TextAlign.center,
                              );
                            }
                          } else if (instance.status ==
                              ClassInstanceStatus.sub_pending) {
                            if (instance.subRequested &&
                                instance.subRequestedBy ==
                                    instance.instructor) {
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Sub Request Pending',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.redAccent,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: isSubRequestAvailable
                                        ? () async {
                                            try {
                                              await FirebaseFirestore.instance
                                                  .collection('businesses')
                                                  .doc(
                                                      'courthouse_club_fitness')
                                                  .collection('class_instances')
                                                  .doc(instance.id)
                                                  .update({
                                                'subRequested': false,
                                                'subRequestedBy': null,
                                                'status': 'upcoming',
                                              });
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                      'Sub request canceled successfully!'),
                                                  duration:
                                                      Duration(seconds: 2),
                                                ),
                                              );
                                              ref.refresh(
                                                  classInstancesProvider);
                                            } catch (e) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                      'Error canceling sub: $e'),
                                                  duration: const Duration(
                                                      seconds: 2),
                                                ),
                                              );
                                            }
                                          }
                                        : null,
                                    child: const Text(
                                      'Cancel',
                                      style: TextStyle(
                                          fontSize: 10, color: Colors.blueGrey),
                                    ),
                                  ),
                                ],
                              );
                            }
                          }
                          return const SizedBox.shrink();
                        }(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

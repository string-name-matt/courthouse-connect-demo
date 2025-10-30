import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../../utils/utils.dart'; // Import for isMobile
import '../../../../notification_system/models/notification_model.dart';
import '../../../../notification_system/services/notification_service.dart';
import '../../../authentication/providers/user_provider.dart';
import '../../models/class_instance_model.dart';
import '../../models/class_model.dart';
import '../../models/instructor_model.dart'; // Import InstructorModel
import '../../providers/class_instance_provider.dart';
import '../../providers/class_provider.dart';
import '../../providers/instructor_provider.dart'; // Import instructorProvider

class SubRequestsSection extends ConsumerStatefulWidget {
  const SubRequestsSection({Key? key}) : super(key: key);

  @override
  _SubRequestsSectionState createState() => _SubRequestsSectionState();
}

class _SubRequestsSectionState extends ConsumerState<SubRequestsSection> {
  final Map<String, bool> _isFadingOut = {};
  Timer? _timer;
  int _currentPage = 0;
  late PageController _pageController;
  final double _viewportFraction =
      0.20; // Show approximately 4 sub requests at once

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      viewportFraction: _viewportFraction,
      initialPage: 0,
    );
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      setState(() {});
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
    final instructors = ref.watch(instructorProvider);
    final mobile = isMobile(context);

    return userData.when(
      data: (user) {
        if (user == null || !user.isInstructor) {
          return const SizedBox();
        }

        return classInstances.when(
          data: (instances) {
            final now = DateTime.now().toUtc();
            final thirtyMinutesFromNow = now.add(const Duration(minutes: 30));

            final subRequests = instances.where((instance) {
              if (!instance.subRequested || instance.instructor == user.email) {
                return false;
              }
              if (instance.startTime == null ||
                  instance.startTime!.toUtc().isBefore(thirtyMinutesFromNow)) {
                return false;
              }
              final classModel = classes.value?.firstWhere(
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
              return classModel != null &&
                  classModel.instructors.contains(user.email);
            }).toList();

            if (subRequests.isEmpty) {
              return const SizedBox();
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1750),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                          top: 40.0, bottom: 5.0, left: 60.0, right: 60),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Sub Requests',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueGrey,
                            ),
                          ),
                          DropdownButton<String>(
                            hint: const Text("Filter by class"),
                            value: null,
                            items: user.classesTaught.map((className) {
                              return DropdownMenuItem<String>(
                                value: className,
                                child: Text(className),
                              );
                            }).toList(),
                            onChanged: (value) {
                              // TODO: Implement filtering logic
                            },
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
                      height: 280,
                      child: mobile
                          ? ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 50),
                              itemCount: subRequests.length,
                              itemBuilder: (context, index) {
                                final instance = subRequests[index];
                                final classModel = classes.value?.firstWhere(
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
                                    ) ??
                                    ClassModel(
                                      id: '',
                                      name: 'Unknown Class',
                                      description: '',
                                      locations: [],
                                      instructors: [],
                                      classLogoUrl: '',
                                      subRequested: false,
                                      attendanceTracking: [],
                                    );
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
                                      : _buildSubRequestCard(
                                          context,
                                          instance,
                                          classModel,
                                          user.email,
                                          instructors,
                                        ),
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
                                  itemCount: subRequests.length,
                                  itemBuilder: (context, index) {
                                    final instance = subRequests[index];
                                    final classModel =
                                        classes.value?.firstWhere(
                                              (cls) =>
                                                  cls.id == instance.classId,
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
                                            ) ??
                                            ClassModel(
                                              id: '',
                                              name: 'Unknown Class',
                                              description: '',
                                              locations: [],
                                              instructors: [],
                                              classLogoUrl: '',
                                              subRequested: false,
                                              attendanceTracking: [],
                                            );
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0),
                                      child: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 300),
                                        transitionBuilder: (child, animation) {
                                          return FadeTransition(
                                            opacity: animation,
                                            child: child,
                                          );
                                        },
                                        child:
                                            _isFadingOut[instance.id] ?? false
                                                ? const SizedBox.shrink()
                                                : _buildSubRequestCard(
                                                    context,
                                                    instance,
                                                    classModel,
                                                    user.email,
                                                    instructors,
                                                  ),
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
                                              (1 / _viewportFraction).round();
                                          final jumpSize = visibleItems
                                              .clamp(
                                                  1,
                                                  subRequests.length -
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
                                    subRequests.length -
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
                                            subRequests.length - 1) {
                                          final visibleItems =
                                              (1 / _viewportFraction).round();
                                          final remainingItems =
                                              subRequests.length - _currentPage;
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
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(child: Text('Error: $error')),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }

  Widget _buildSubRequestCard(
      BuildContext context,
      ClassInstanceModel instance,
      ClassModel classModel,
      String currentUserEmail,
      AsyncValue<List<InstructorModel>> instructorsAsync) {
    final dateFormat = DateFormat('MMM d, yyyy');
    final timeFormat = DateFormat('h:mm a');

    String instructorName = 'Unknown Instructor';
    String? profilePictureUrl;

    instructorsAsync.when(
      data: (instructors) {
        final instructor = instructors.firstWhere(
          (inst) => inst.email == instance.instructor,
          orElse: () => InstructorModel(
            email: instance.instructor ?? '',
            firstName: 'Unknown',
            lastName: 'Instructor',
            classesTaught: [],
            isInstructor: true,
            profilePictureUrl: null,
          ),
        );
        instructorName = '${instructor.firstName} ${instructor.lastName}';
        profilePictureUrl = instructor.profilePictureUrl;
      },
      loading: () {
        instructorName = 'Loading...';
      },
      error: (error, stack) {
        instructorName = 'Error';
      },
    );

    return SizedBox(
      width: 350,
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 4,
        child: Stack(
          children: [
            if (classModel.classLogoUrl.isNotEmpty)
              Positioned.fill(
                child: Image.network(
                  classModel.classLogoUrl!,
                  fit: BoxFit.cover,
                  color: Colors.black.withOpacity(0.5),
                  colorBlendMode: BlendMode.darken,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.grey[300],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(25.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundImage: profilePictureUrl != null
                            ? CachedNetworkImageProvider(profilePictureUrl!)
                            : const AssetImage(
                                    'assets/images/default_profile.png')
                                as ImageProvider,
                        onBackgroundImageError: profilePictureUrl != null
                            ? (exception, stackTrace) {}
                            : null,
                        child: profilePictureUrl == null
                            ? Image.asset('assets/images/default_profile.png')
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$instructorName \nis looking for a sub!',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    classModel.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    instance.location ?? 'Unknown Location',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    instance.startTime != null
                        ? dateFormat.format(instance.startTime!)
                        : 'No Date',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    instance.startTime != null && instance.endTime != null
                        ? '${timeFormat.format(instance.startTime!)} - ${timeFormat.format(instance.endTime!)}'
                        : 'No Time',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: ElevatedButton(
                      onPressed: () {
                        final now = DateTime.now().toUtc();
                        final thirtyMinutesFromNow =
                            now.add(const Duration(minutes: 30));
                        if (instance.startTime == null ||
                            instance.startTime!
                                .toUtc()
                                .isBefore(thirtyMinutesFromNow)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'The sub request for this class is no longer valid.'),
                              backgroundColor: Colors.red,
                              duration: Duration(seconds: 2),
                            ),
                          );
                          return;
                        }
                        _showConfirmationDialog(
                            context, instance, currentUserEmail, classModel);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green[600],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        "Take Sub",
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showConfirmationDialog(
      BuildContext context,
      ClassInstanceModel instance,
      String currentUserEmail,
      ClassModel classModel) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Accept Sub Request'),
        content: const Text(
          'Are you sure you want to take this sub? You will be responsible for instructing this class.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance
                    .collection('businesses')
                    .doc('courthouse_club_fitness')
                    .collection('class_instances')
                    .doc(instance.id)
                    .update({
                  'subRequested': false,
                  'instructor': currentUserEmail,
                  'subAcceptedBy': currentUserEmail,
                  'status': 'upcoming',
                });

                final userDoc = await FirebaseFirestore.instance
                    .collection('businesses')
                    .doc('courthouse_club_fitness')
                    .collection('authorized_users')
                    .doc(currentUserEmail)
                    .get();
                final userData = userDoc.data();
                final userName = userData != null
                    ? '${userData['firstName']} ${userData['lastName']}'
                    : 'Someone';

                await NotificationService.send(
                  recipientId: instance.instructor!,
                  message:
                      "$userName has taken your sub request for ${classModel.name} on ${DateFormat('MMM d, yyyy').format(instance.startTime!)} at ${DateFormat('h:mm a').format(instance.startTime!)}!",
                  type: NotificationType.subRequestAccepted,
                  data: {'instanceId': instance.id},
                );

                await NotificationService.sendToInstructors(
                  message:
                      "A sub is available for ${classModel.name} on ${DateFormat('MMM d, yyyy').format(instance.startTime!)} from ${DateFormat('h:mm a').format(instance.startTime!)} to ${DateFormat('h:mm a').format(instance.endTime!)}",
                  type: NotificationType.subRequestAvailable,
                  data: {'instanceId': instance.id},
                );

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Sub request accepted successfully!'),
                    duration: Duration(seconds: 2),
                  ),
                );
                setState(() {
                  _isFadingOut[instance.id] = true;
                });
                Future.delayed(const Duration(milliseconds: 300), () {
                  setState(() {
                    _isFadingOut.remove(instance.id);
                  });
                });
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error accepting sub: $e'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            child: const Text('Accept'),
          ),
        ],
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/user_provider.dart';
import '../programs_management/models/participant_model.dart';
import '../programs_management/models/program_model.dart';
import '../programs_management/providers/participants_provider.dart';
import '../programs_management/scheduling/dialogs/add_schedule_dialog.dart';
import '../programs_management/widgets/schedules_list_view.dart';

class ProgramDetailsScreen extends ConsumerStatefulWidget {
  final ProgramModel program;
  final String businessId; // Explicitly pass the businessId

  const ProgramDetailsScreen(
      {Key? key, required this.program, required this.businessId})
      : super(key: key);

  @override
  _ProgramDetailsScreenState createState() => _ProgramDetailsScreenState();
}

class _ProgramDetailsScreenState extends ConsumerState<ProgramDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<Map<String, dynamic>> _tabs;
  String? selectedDay;

  @override
  void initState() {
    super.initState();

    _tabs = [
      {'title': 'Overview', 'widget': _buildOverviewTab()},
      {
        'title': 'Teams/Groups',
        'widget': _buildTeamsTab(),
        'feature': 'Teams/Groups'
      },
      {
        'title': 'Schedules',
        'widget': _buildSchedulesTab(),
        'feature': 'Schedules'
      },
      {
        'title': 'Participants',
        'widget': _buildParticipantsTab(),
        'feature': 'Participants'
      },
      {
        'title': 'Instructors',
        'widget': _buildInstructorsTab(),
        'feature': 'Instructors'
      },
      {'title': 'Events', 'widget': _buildEventsTab(), 'feature': 'Events'},
    ]
        .where((tab) =>
            tab['feature'] == null ||
            widget.program.features.contains(tab['feature']))
        .toList();

    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      setState(() {}); // Refresh the FAB visibility when the tab changes
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.program.name),
        bottom: TabBar(
          indicatorColor: Colors.blueGrey,
          dividerColor: Colors.blueGrey,
          labelColor: Colors.blueGrey,
          unselectedLabelColor: Colors.grey[700],
          controller: _tabController,
          isScrollable: true,
          tabs: _tabs.map((tab) => Tab(text: tab['title'])).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _tabs.map((tab) => tab['widget'] as Widget).toList(),
      ),
      // Floating Action Button for Adding Classes
      floatingActionButton: _isClassesTabActive()
          ? FloatingActionButton(
              heroTag: 'program_details_fab',
              tooltip: "Add Class",
              onPressed: () => _showAddScheduleDialog(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

// Helper Method to Check Active Tab
  bool _isClassesTabActive() {
    return _tabController.index ==
        _tabs.indexWhere((tab) => tab['title'] == 'Schedules');
  }

  // Show Add Schedule Dialog
  void _showAddScheduleDialog() {
    showDialog(
      context: context,
      builder: (context) => AddScheduleDialog(
        onSave: (title, startTime, endTime, recurrence, description,
            additionalDays) async {
          final schedulesCollection = FirebaseFirestore.instance
              .collection('businesses')
              .doc(widget.businessId)
              .collection('programs')
              .doc(widget.program.id)
              .collection('schedules');

          // Save the primary schedule
          await schedulesCollection.add({
            'title': title,
            'weekday': recurrence == 'One-Time' ? null : selectedDay,
            'startTime': startTime,
            'endTime': endTime,
            'recurrence': recurrence,
            'description': description,
            'createdAt': Timestamp.now(),
          });

          // Save additional days with their respective times
          for (var day in additionalDays) {
            await schedulesCollection.add({
              'title': title,
              'weekday': day['weekday'],
              'startTime': day['startTime'] != null
                  ? DateTime(
                      startTime.year,
                      startTime.month,
                      startTime.day,
                      day['startTime']!.hour,
                      day['startTime']!.minute,
                    )
                  : startTime,
              'endTime': day['endTime'] != null
                  ? DateTime(
                      endTime.year,
                      endTime.month,
                      endTime.day,
                      day['endTime']!.hour,
                      day['endTime']!.minute,
                    )
                  : endTime,
              'recurrence': recurrence,
              'description': description,
              'createdAt': Timestamp.now(),
            });
          }
        },
      ),
    );
  }

  // Tab: Overview
  Widget _buildOverviewTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.program.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.program.description.isNotEmpty
                ? widget.program.description
                : "No description available.",
            style: const TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  // Tab: Teams/Groups
  Widget _buildTeamsTab() {
    return Center(
      child: Text(
        'Manage teams or groups here.',
        style: TextStyle(fontSize: 16, color: Colors.grey[700]),
      ),
    );
  }

  // Tab: Schedules
  Widget _buildSchedulesTab() {
    return SchedulesListView(
      businessId: widget.businessId,
      programId: widget.program.id,
    );
  }

  // Tab: Participants
  Widget _buildParticipantsTab() {
    return Consumer(
      builder: (context, ref, _) {
        final participantsAsyncValue =
            ref.watch(participantsProvider(widget.program.id));

        return participantsAsyncValue.when(
          data: (participants) {
            if (participants.isEmpty) {
              return const Center(
                child: Text(
                  'No participants added yet.',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              );
            }
            return ListView.builder(
              itemCount: participants.length,
              itemBuilder: (context, index) {
                final participant = participants[index];
                return ListTile(
                  leading: const Icon(Icons.person),
                  title: Text(participant.name),
                  subtitle: Text(participant.email),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _removeParticipant(
                        ref, participant), // Pass ref and participant
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(child: Text('Error: $error')),
        );
      },
    );
  }

  // Method for adding a participant
  Future<void> _addParticipant(
      WidgetRef ref, ParticipantModel participant) async {
    final userAsyncValue = await ref.watch(userDataProvider.future);
    final businessId = userAsyncValue?.businessId;

    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(businessId)
          .collection('programs')
          .doc(widget.program.id)
          .collection('participants')
          .add(participant.toMap());

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Participant added successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add participant: $e')),
      );
    }
  }

// Method for removing a participant
  Future<void> _removeParticipant(
      WidgetRef ref, ParticipantModel participant) async {
    final userAsyncValue = await ref.watch(userDataProvider.future);
    final businessId = userAsyncValue?.businessId;

    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(businessId)
          .collection('programs')
          .doc(widget.program.id)
          .collection('participants')
          .doc(participant.id)
          .delete();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Participant removed successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to remove participant: $e')),
      );
    }
  }

  // Tab: Instructors
  Widget _buildInstructorsTab() {
    return Center(
      child: Text(
        'Manage instructors here.',
        style: TextStyle(fontSize: 16, color: Colors.grey[700]),
      ),
    );
  }

  // Tab: Events
  Widget _buildEventsTab() {
    return Center(
      child: Text(
        'Manage events here.',
        style: TextStyle(fontSize: 16, color: Colors.grey[700]),
      ),
    );
  }
}

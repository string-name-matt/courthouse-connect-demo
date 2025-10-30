import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_select_flutter/multi_select_flutter.dart';

import '../providers/class_provider.dart';
import '../providers/instructor_provider.dart';

class ScheduleClassTimeDialog extends ConsumerStatefulWidget {
  const ScheduleClassTimeDialog({Key? key}) : super(key: key);

  @override
  _ScheduleClassTimeDialogState createState() =>
      _ScheduleClassTimeDialogState();
}

class _ScheduleClassTimeDialogState
    extends ConsumerState<ScheduleClassTimeDialog> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedClass;
  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  String? _selectedLocation;
  String? _selectedInstructor;
  List<String> _availableLocations = [];
  bool _isRecurring = false;
  List<String> _selectedDays = [];
  DateTime? _recurringEndDate;

  static const List<String> _daysOfWeek = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];

  @override
  Widget build(BuildContext context) {
    final classesAsync = ref.watch(classProvider);
    final instructorsAsync = ref.watch(instructorProvider);

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 10,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'Schedule Class Time',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.blueGrey[800],
                          ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  classesAsync.when(
                    data: (classes) => DropdownButtonFormField<String>(
                      decoration: _inputDecoration('Class Name', Icons.class_),
                      items: classes
                          .map((cls) => DropdownMenuItem<String>(
                                value: cls.id,
                                child: Text(cls.name),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedClass = value;
                          final selectedClassData =
                              classes.firstWhere((cls) => cls.id == value);
                          _availableLocations = selectedClassData.locations;
                          _selectedLocation = null;
                          _selectedInstructor = null;
                        });
                      },
                      validator: (value) =>
                          value == null ? 'Please select a class' : null,
                    ),
                    loading: () => const CircularProgressIndicator(),
                    error: (err, stack) => Text('Error: $err'),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    decoration: _inputDecoration('Date', Icons.calendar_today),
                    readOnly: true,
                    controller: TextEditingController(
                      text: _selectedDate != null
                          ? '${_selectedDate!.toLocal()}'.split(' ')[0]
                          : '',
                    ),
                    onTap: () async {
                      _selectedDate = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2101),
                      );
                      setState(() {});
                    },
                    validator: (value) =>
                        _selectedDate == null ? 'Please select a date' : null,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    decoration:
                        _inputDecoration('Start Time', Icons.access_time),
                    readOnly: true,
                    controller: TextEditingController(
                      text:
                          _startTime != null ? _startTime!.format(context) : '',
                    ),
                    onTap: () async {
                      _startTime = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.now(),
                      );
                      setState(() {});
                    },
                    validator: (value) => _startTime == null
                        ? 'Please select a start time'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    decoration: _inputDecoration('End Time', Icons.access_time),
                    readOnly: true,
                    controller: TextEditingController(
                      text: _endTime != null ? _endTime!.format(context) : '',
                    ),
                    onTap: () async {
                      _endTime = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.now(),
                      );
                      setState(() {});
                    },
                    validator: (value) =>
                        _endTime == null ? 'Please select an end time' : null,
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    decoration: _inputDecoration('Location', Icons.location_on),
                    items: _availableLocations
                        .map((loc) =>
                            DropdownMenuItem(value: loc, child: Text(loc)))
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedLocation = value),
                    validator: (value) =>
                        value == null ? 'Please select a location' : null,
                  ),
                  const SizedBox(height: 20),
                  instructorsAsync.when(
                    data: (instructors) {
                      final instructorItems = instructors
                          .map((inst) => MultiSelectItem(
                                inst.email,
                                "${inst.firstName} ${inst.lastName} (${inst.email})",
                              ))
                          .toList();
                      return MultiSelectDialogField(
                        searchable: true,
                        searchHint: "Search instructors...",
                        dialogHeight: 400,
                        dialogWidth: 450,
                        title: const Text("Select Instructor"),
                        buttonText: const Text("Choose Instructor"),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        buttonIcon:
                            const Icon(Icons.person, color: Colors.blueGrey),
                        items: instructorItems,
                        initialValue: _selectedInstructor != null
                            ? [_selectedInstructor]
                            : [],
                        onConfirm: (values) {
                          if (values.isNotEmpty) {
                            setState(() =>
                                _selectedInstructor = values.first as String);
                          }
                        },
                        validator: (values) => values!.isEmpty
                            ? 'Please select an instructor'
                            : null,
                        chipDisplay: MultiSelectChipDisplay(
                          items: _selectedInstructor != null
                              ? [
                                  MultiSelectItem(
                                      _selectedInstructor!,
                                      instructors
                                              .firstWhere((inst) =>
                                                  inst.email ==
                                                  _selectedInstructor)
                                              .firstName +
                                          " " +
                                          instructors
                                              .firstWhere((inst) =>
                                                  inst.email ==
                                                  _selectedInstructor)
                                              .lastName)
                                ]
                              : [],
                          chipColor: Colors.blueGrey.shade50,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: Colors.blueGrey.shade200),
                          ),
                          textStyle: TextStyle(color: Colors.blueGrey[800]),
                        ),
                        selectedColor: Colors.blueGrey,
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (err, stack) => Text('Error: $err'),
                  ),
                  const SizedBox(height: 20),
                  // Recurrence Toggle
                  CheckboxListTile(
                    title: const Text('Recurring Class'),
                    value: _isRecurring,
                    onChanged: (value) => setState(() => _isRecurring = value!),
                    activeColor: Colors.blueGrey,
                  ),
                  if (_isRecurring) ...[
                    MultiSelectDialogField(
                      items: _daysOfWeek
                          .map((day) => MultiSelectItem(day, day))
                          .toList(),
                      title: const Text("Select Days of the Week"),
                      buttonText: const Text("Select Days"),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      buttonIcon: const Icon(Icons.calendar_view_week,
                          color: Colors.blueGrey),
                      onConfirm: (values) =>
                          setState(() => _selectedDays = values.cast<String>()),
                      validator: (values) => _isRecurring && values!.isEmpty
                          ? 'Please select at least one day'
                          : null,
                      chipDisplay: MultiSelectChipDisplay(
                        items: _selectedDays
                            .map((day) => MultiSelectItem(day, day))
                            .toList(),
                        chipColor: Colors.blueGrey.shade50,
                        textStyle: TextStyle(color: Colors.blueGrey[800]),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      decoration: _inputDecoration(
                          'End Date (Optional)', Icons.calendar_today),
                      readOnly: true,
                      controller: TextEditingController(
                        text: _recurringEndDate != null
                            ? '${_recurringEndDate!.toLocal()}'.split(' ')[0]
                            : '',
                      ),
                      onTap: () async {
                        _recurringEndDate = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate ?? DateTime.now(),
                          firstDate: _selectedDate ?? DateTime.now(),
                          lastDate: DateTime(2101),
                        );
                        setState(() {});
                      },
                    ),
                  ],
                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        child: const Text('Cancel',
                            style: TextStyle(color: Colors.blueGrey)),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          backgroundColor: Colors.blueGrey[700],
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _scheduleClass,
                        child: const Text('Schedule'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.blueGrey),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.blueGrey, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      filled: true,
      fillColor: Colors.grey.shade50,
    );
  }

  Future<void> _scheduleClass() async {
    if (_formKey.currentState!.validate()) {
      try {
        final classes = await ref.read(classProvider.future);
        final selectedClassData =
            classes.firstWhere((cls) => cls.id == _selectedClass);
        final className = selectedClassData.name;
        final instructors = await ref.read(instructorProvider.future);
        final selectedInstructorData =
            instructors.firstWhere((inst) => inst.email == _selectedInstructor);

        bool instructorTeachesClass =
            selectedClassData.instructors.contains(_selectedInstructor);
        bool proceed = true;
        bool addInstructorToClass = false;

        if (!instructorTeachesClass) {
          final result = await showDialog<Map<String, bool>>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Confirm Instructor Assignment'),
              content: Text(
                  '${selectedInstructorData.firstName} ${selectedInstructorData.lastName} is not listed as an instructor for $className. How would you like to proceed?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, {'proceed': false}),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(
                      context, {'proceed': true, 'addInstructor': false}),
                  child: const Text('Assign Anyway'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(
                      context, {'proceed': true, 'addInstructor': true}),
                  child: const Text('Assign and Add to Class'),
                ),
              ],
            ),
          );

          if (result == null || !result['proceed']!) return;
          addInstructorToClass = result['addInstructor']!;
        }

        if (addInstructorToClass) {
          final batch = FirebaseFirestore.instance.batch();
          final instructorRef = FirebaseFirestore.instance
              .collection('businesses')
              .doc('courthouse_club_fitness')
              .collection('authorized_users')
              .doc(_selectedInstructor);
          batch.update(instructorRef, {
            "classesTaught": FieldValue.arrayUnion([selectedClassData.name]),
            "isInstructor": true,
          });
          final classRef = FirebaseFirestore.instance
              .collection('businesses')
              .doc('courthouse_club_fitness')
              .collection('classes')
              .doc(_selectedClass);
          batch.update(classRef, {
            "instructors": FieldValue.arrayUnion([_selectedInstructor])
          });
          await batch.commit();
        }

        final startDateTimeBase = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          _startTime!.hour,
          _startTime!.minute,
          0,
          // Zero out seconds
          0, // Zero out milliseconds
        );
        final endDateTimeBase = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          _endTime!.hour,
          _endTime!.minute,
          0,
          // Zero out seconds
          0, // Zero out milliseconds
        );

        final classInstancesRef = FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('class_instances');

        if (_isRecurring) {
          // Save the recurring rule
          final recurringDocRef = await FirebaseFirestore.instance
              .collection('businesses')
              .doc('courthouse_club_fitness')
              .collection('recurring_class_instances')
              .add({
            'classId': _selectedClass,
            'startTime': _startTime!.format(context),
            'endTime': _endTime!.format(context),
            'location': _selectedLocation,
            'instructor': _selectedInstructor,
            'daysOfWeek': _selectedDays,
            'startDate': Timestamp.fromDate(_selectedDate!),
            'endDate': _recurringEndDate != null
                ? Timestamp.fromDate(_recurringEndDate!)
                : null,
          });

          // Generate instances for the next 28 days (to match Cloud Function)
          final batch = FirebaseFirestore.instance.batch();
          final dayIndices = _selectedDays
              .map((day) =>
                  [
                    'Monday',
                    'Tuesday',
                    'Wednesday',
                    'Thursday',
                    'Friday',
                    'Saturday',
                    'Sunday'
                  ].indexOf(day) +
                  1)
              .toList();
          final endGenerationDate =
              _recurringEndDate ?? DateTime.now().add(const Duration(days: 14));
          DateTime currentDate = DateTime(
              _selectedDate!.year, _selectedDate!.month, _selectedDate!.day);

          while (currentDate
              .isBefore(endGenerationDate.add(const Duration(days: 1)))) {
            final dayOfWeek = currentDate.weekday;
            if (dayIndices.contains(dayOfWeek)) {
              final startDateTime = DateTime(
                currentDate.year,
                currentDate.month,
                currentDate.day,
                _startTime!.hour,
                _startTime!.minute,
                0,
                // Zero out seconds
                0, // Zero out milliseconds
              );
              final endDateTime = DateTime(
                currentDate.year,
                currentDate.month,
                currentDate.day,
                _endTime!.hour,
                _endTime!.minute,
                0,
                // Zero out seconds
                0, // Zero out milliseconds
              );

              // Skip if startDateTime is in the past
              if (startDateTime.isBefore(DateTime.now())) {
                currentDate = currentDate.add(const Duration(days: 1));
                continue;
              }

              // Check for existing instance to avoid duplicates (corrected Dart syntax)
              final existingSnapshot = await classInstancesRef
                  .where("classId", isEqualTo: _selectedClass)
                  .where("startTime",
                      isEqualTo: Timestamp.fromDate(startDateTime))
                  .where("location", isEqualTo: _selectedLocation)
                  .where("recurringRuleId", isEqualTo: recurringDocRef.id)
                  .get();

              if (existingSnapshot.docs.isEmpty) {
                final instanceRef = classInstancesRef.doc();
                batch.set(instanceRef, {
                  'classId': _selectedClass,
                  'startTime': Timestamp.fromDate(startDateTime),
                  'endTime': Timestamp.fromDate(endDateTime),
                  'location': _selectedLocation,
                  'instructor': _selectedInstructor,
                  'attendance': [],
                  'subRequested': false,
                  'status': 'upcoming',
                  'classCount': null,
                  'recurringRuleId': recurringDocRef.id,
                });
              }
            }
            currentDate = currentDate.add(const Duration(days: 1));
          }
          await batch.commit();
        } else {
          // Schedule single instance
          await classInstancesRef.add({
            'classId': _selectedClass,
            'startTime': Timestamp.fromDate(startDateTimeBase),
            'endTime': Timestamp.fromDate(endDateTimeBase),
            'location': _selectedLocation,
            'instructor': _selectedInstructor,
            'attendance': [],
            'subRequested': false,
            'status': 'upcoming',
            'classCount': null,
          });
        }

        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Class scheduled successfully!'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error scheduling class: $e'),
            duration: const Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

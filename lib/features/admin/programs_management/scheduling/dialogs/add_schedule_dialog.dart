import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../utils/utils.dart';

class AddScheduleDialog extends StatefulWidget {
  final Function(
    String title,
    DateTime startTime,
    DateTime endTime,
    String recurrence,
    String description,
    List<Map<String, dynamic>> additionalDays,
  ) onSave;

  const AddScheduleDialog({Key? key, required this.onSave}) : super(key: key);

  @override
  _AddScheduleDialogState createState() => _AddScheduleDialogState();
}

class _AddScheduleDialogState extends State<AddScheduleDialog> {
  // FORM / CONTROLLERS
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  // STATE FIELDS
  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  String? _recurrence;
  String? _selectedDay;
  List<Map<String, dynamic>> _additionalDays = [];

  /// Shows an error [SnackBar] with [message].
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  /// Validate that the main time fields are filled and make sense (end after start).
  bool _validateTimeFields() {
    if (_startTime == null || _endTime == null) {
      _showErrorSnackBar('Start time and end time are required.');
      return false;
    }

    final start = _startTime!;
    final end = _endTime!;

    // If end is before or exactly equal to start, show an error.
    if (end.hour < start.hour ||
        (end.hour == start.hour && end.minute <= start.minute)) {
      _showErrorSnackBar('End time must be after the start time.');
      return false;
    }

    return true;
  }

  /// Additional checks on schedule data: recurrence, date, etc.
  bool _validateScheduleFields() {
    // Title is required
    if (_titleController.text.trim().isEmpty) {
      _showErrorSnackBar('Title is required.');
      return false;
    }

    // Recurrence must not be null
    if (_recurrence == null) {
      _showErrorSnackBar('Recurrence is required.');
      return false;
    }

    // One-time schedules must have a selected date
    if (_recurrence == 'One-Time' && _selectedDate == null) {
      _showErrorSnackBar('A date must be selected for one-time schedules.');
      return false;
    }

    // Daily/Weekly/Monthly must have a selected weekday
    if ((_recurrence == 'Daily' ||
            _recurrence == 'Weekly' ||
            _recurrence == 'Monthly') &&
        _selectedDay == null) {
      _showErrorSnackBar('A day must be selected for recurring schedules.');
      return false;
    }

    return true;
  }

  /// Generate the preview for the schedule
  String _generateRecurrencePreview() {
    // Check for missing values before preview
    if (_startTime == null || _endTime == null || _recurrence == null) {
      return 'Fill in all required fields to preview the schedule.';
    }

    // Additional check for a one-time schedule
    if (_recurrence == 'One-Time' && _selectedDate == null) {
      return 'Select a date to preview the schedule.';
    }

    // Check for recurring day selection
    if ((_recurrence == 'Daily' ||
            _recurrence == 'Weekly' ||
            _recurrence == 'Monthly') &&
        _selectedDay == null) {
      return 'Select a day to preview the schedule.';
    }

    final primaryDayPreview = _formatDayTimePreview(
      day: _recurrence == 'One-Time'
          ? DateFormat.yMMMd().format(_selectedDate!)
          : _selectedDay!,
      startTime: _startTime!,
      endTime: _endTime!,
    );

    final additionalDaysPreview = _additionalDays
        .map((dayMap) {
          final startTime = dayMap['startTime'] as TimeOfDay?;
          final endTime = dayMap['endTime'] as TimeOfDay?;
          final weekday = dayMap['weekday'] as String?;
          if (weekday == null || startTime == null || endTime == null) {
            // If any piece of data is missing, skip it.
            return '';
          }
          return _formatDayTimePreview(
            day: weekday,
            startTime: startTime,
            endTime: endTime,
          );
        })
        .where((preview) => preview.isNotEmpty)
        .join('\n');

    return 'Class Schedule:\n$primaryDayPreview'
        '${additionalDaysPreview.isNotEmpty ? '\n$additionalDaysPreview' : ''}';
  }

  /// Format day and time preview
  String _formatDayTimePreview({
    required String day,
    required TimeOfDay startTime,
    required TimeOfDay endTime,
  }) {
    return '- $day: ${startTime.format(context)} - ${endTime.format(context)}';
  }

  /// Prompts user for an additional day, start time, and end time, then adds it.
  Future<void> _addAdditionalDay() async {
    String? tempDay;
    TimeOfDay? tempStart;
    TimeOfDay? tempEnd;

    // 1. Pick a day
    tempDay = await showDialog<String>(
      context: context,
      builder: (context) {
        return SimpleDialog(
          title: const Text('Select a Day'),
          children: [
            ...[
              'Mondays',
              'Tuesdays',
              'Wednesdays',
              'Thursdays',
              'Fridays',
              'Saturdays',
              'Sundays'
            ]
                .map((day) => SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, day),
                      child: Text(day),
                    ))
                .toList(),
          ],
        );
      },
    );

    if (tempDay == null) return;

    // 2. Pick start time
    tempStart =
        await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (tempStart == null) return;

    // 3. Pick end time
    tempEnd =
        await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (tempEnd == null) return;

    // Validate that end time is after start time
    if (tempEnd.hour < tempStart.hour ||
        (tempEnd.hour == tempStart.hour &&
            tempEnd.minute <= tempStart.minute)) {
      _showErrorSnackBar('End time must be after the start time.');
      return;
    }

    // Add the additional day to the list
    setState(() {
      _additionalDays.add({
        'weekday': tempDay,
        'startTime': tempStart,
        'endTime': tempEnd,
      });
    });
  }

  /// Remove an additional day
  void _removeAdditionalDay(int index) {
    setState(() {
      _additionalDays.removeAt(index);
    });
  }

  /// Handle date or day selection based on recurrence
  Future<void> _selectDateOrDay() async {
    if (_recurrence == 'One-Time') {
      // Show date picker for one-time events
      final pickedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime.now(),
        lastDate: DateTime(2100),
      );
      if (pickedDate != null) {
        setState(() {
          _selectedDate = pickedDate;
          _selectedDay = null; // Clear the day selection
        });
      }
    } else {
      // Show weekday selection for recurring events
      final pickedDay = await showDialog<String>(
        context: context,
        builder: (context) {
          return SimpleDialog(
            title: const Text('Select a Day'),
            children: [
              ...[
                'Mondays',
                'Tuesdays',
                'Wednesdays',
                'Thursdays',
                'Fridays',
                'Saturdays',
                'Sundays'
              ].map(
                (day) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, day),
                  child: Text(day),
                ),
              ),
            ],
          );
        },
      );

      if (pickedDay != null) {
        setState(() {
          _selectedDay = pickedDay; // Store the selected day as a string
          _selectedDate = null; // Clear the date selection
        });
      }
    }
  }

  /// Select time (start or end)
  Future<void> _selectTime({required bool isStartTime}) async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (pickedTime != null) {
      setState(() {
        if (isStartTime) {
          _startTime = pickedTime;
        } else {
          _endTime = pickedTime;
        }
      });
    }
  }

  /// Build the Save/Cancel buttons
  Widget _buildSaveCancelButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Cancel',
            style: TextStyle(color: Colors.red),
          ),
        ),
        const SizedBox(width: 16),
        ElevatedButton(
          onPressed: () {
            // Validate the form, time fields, and schedule data
            if (_formKey.currentState!.validate() &&
                _validateTimeFields() &&
                _validateScheduleFields()) {
              final startDateTime = DateTime(
                _selectedDate?.year ?? DateTime.now().year,
                _selectedDate?.month ?? DateTime.now().month,
                _selectedDate?.day ?? DateTime.now().day,
                _startTime!.hour,
                _startTime!.minute,
              );

              final endDateTime = DateTime(
                _selectedDate?.year ?? DateTime.now().year,
                _selectedDate?.month ?? DateTime.now().month,
                _selectedDate?.day ?? DateTime.now().day,
                _endTime!.hour,
                _endTime!.minute,
              );

              widget.onSave(
                _titleController.text,
                startDateTime,
                endDateTime,
                _recurrence!,
                _descriptionController.text,
                _additionalDays,
              );
              Navigator.of(context).pop();
            }
          },
          child: const Text('Save', style: TextStyle(color: Colors.blueGrey)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Responsive width logic for different screen sizes
    final bool isMobileView = isMobile(context);
    final bool isTabletView = isTablet(context);
    final double dialogWidth = isMobileView
        ? MediaQuery.of(context).size.width * 0.9
        : isTabletView
            ? 700
            : 600; // Fixed width for desktop

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: (MediaQuery.of(context).size.width - dialogWidth) / 2,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: dialogWidth,
        padding: const EdgeInsets.all(60.0),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Text(
                  'Add Class Schedule',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.blueGrey,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Divider(),

                // Title Field
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Class Title',
                    floatingLabelStyle: const TextStyle(color: Colors.blueGrey),
                    border: const OutlineInputBorder(),
                    hintText: 'Enter class title (required)',
                    prefixIcon: const Icon(Icons.title, color: Colors.blueGrey),
                    enabledBorder: OutlineInputBorder(
                      borderSide:
                          const BorderSide(color: Colors.blueGrey, width: 1.5),
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide:
                          const BorderSide(color: Colors.blueGrey, width: 2.0),
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a title.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Description Field
                TextFormField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    floatingLabelStyle: const TextStyle(color: Colors.blueGrey),
                    border: const OutlineInputBorder(),
                    hintText: 'Enter a description (optional)',
                    prefixIcon:
                        const Icon(Icons.description, color: Colors.blueGrey),
                    enabledBorder: OutlineInputBorder(
                      borderSide:
                          const BorderSide(color: Colors.blueGrey, width: 1.5),
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide:
                          const BorderSide(color: Colors.blueGrey, width: 2.0),
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),

                // Recurrence Dropdown
                DropdownButtonFormField<String>(
                  value: _recurrence,
                  items: const [
                    DropdownMenuItem(
                        value: 'One-Time',
                        child: Text(
                          'One-Time',
                          style: TextStyle(color: Colors.blueGrey),
                        )),
                    DropdownMenuItem(
                        value: 'Daily',
                        child: Text('Daily',
                            style: TextStyle(color: Colors.blueGrey))),
                    DropdownMenuItem(
                        value: 'Weekly',
                        child: Text('Weekly',
                            style: TextStyle(color: Colors.blueGrey))),
                    DropdownMenuItem(
                        value: 'Monthly',
                        child: Text('Monthly',
                            style: TextStyle(color: Colors.blueGrey))),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _recurrence = value;
                      _selectedDate = null;
                      _selectedDay = null;
                    });
                  },
                  decoration: const InputDecoration(
                    labelText: 'Recurrence',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null) {
                      return 'Please select a recurrence.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Date/Day Picker
                ElevatedButton(
                  onPressed: _recurrence == null ? null : _selectDateOrDay,
                  child: Text(
                      _recurrence == 'One-Time'
                          ? (_selectedDate == null
                              ? 'Select Date'
                              : 'Selected Date: ${DateFormat.yMMMd().format(_selectedDate!)}')
                          : (_selectedDay == null
                              ? 'Select Day'
                              : 'Selected Day: $_selectedDay'),
                      style: const TextStyle(color: Colors.blueGrey)),
                ),
                const SizedBox(height: 16),

                // Start and End Time Pickers
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _selectTime(isStartTime: true),
                        child: Text(
                            _startTime == null
                                ? 'Start Time'
                                : 'Start: ${_startTime!.format(context)}',
                            style: const TextStyle(color: Colors.blueGrey)),
                      ),
                    ),
                    const SizedBox(width: 30),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _selectTime(isStartTime: false),
                        child: Text(
                            _endTime == null
                                ? 'End Time'
                                : 'End: ${_endTime!.format(context)}',
                            style: const TextStyle(color: Colors.blueGrey)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Additional Days
                if (_recurrence == 'Weekly' || _recurrence == 'Monthly') ...[
                  ElevatedButton.icon(
                    onPressed: _addAdditionalDay,
                    icon: const Icon(
                      Icons.add,
                      color: Colors.blueGrey,
                    ),
                    label: const Text('Add Additional Day',
                        style: TextStyle(color: Colors.blueGrey)),
                  ),
                  const SizedBox(height: 8),
                  ..._additionalDays.asMap().entries.map((entry) {
                    final index = entry.key;
                    final day = entry.value;

                    return Card(
                      elevation: 2,
                      child: ListTile(
                        title: Text(day['weekday'] ?? 'No day selected',
                            style: const TextStyle(color: Colors.blueGrey)),
                        subtitle: Text(
                            day['startTime'] == null || day['endTime'] == null
                                ? 'No time selected'
                                : '${day['startTime']!.format(context)} - ${day['endTime']!.format(context)}',
                            style: const TextStyle(color: Colors.blueGrey)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _removeAdditionalDay(index),
                        ),
                      ),
                    );
                  }).toList(),
                ],
                const SizedBox(height: 16),

                // Preview Section
                Card(
                  color: Colors.blueGrey[50],
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      _generateRecurrencePreview(),
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Save/Cancel Buttons
                _buildSaveCancelButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

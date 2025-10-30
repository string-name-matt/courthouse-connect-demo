import 'package:flutter/material.dart';

class AddDayTimeDialog extends StatefulWidget {
  final Function(String recurrence, String? weekday, TimeOfDay startTime, TimeOfDay endTime) onSave;

  const AddDayTimeDialog({Key? key, required this.onSave}) : super(key: key);

  @override
  _AddDayTimeDialogState createState() => _AddDayTimeDialogState();
}

class _AddDayTimeDialogState extends State<AddDayTimeDialog> {
  String _recurrence = "Weekly"; // Default to Weekly
  String? _selectedDay; // For Weekly and Monthly schedules
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  /// Error SnackBar
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  /// Validate Time Fields
  bool _validateFields() {
    // Ensure day is selected for Weekly and Monthly schedules
    if ((_recurrence == "Weekly" || _recurrence == "Monthly") && _selectedDay == null) {
      _showErrorSnackBar("Please select a day for the schedule.");
      return false;
    }
    if (_startTime == null || _endTime == null) {
      _showErrorSnackBar("Please select start and end times.");
      return false;
    }
    if (_endTime!.hour < _startTime!.hour ||
        (_endTime!.hour == _startTime!.hour && _endTime!.minute <= _startTime!.minute)) {
      _showErrorSnackBar("End time must be after the start time.");
      return false;
    }
    return true;
  }

  /// Select Time (Start/End)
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

  /// Build Save/Cancel Buttons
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
            if (_validateFields()) {
              widget.onSave(
                _recurrence,
                _recurrence == "Weekly" || _recurrence == "Monthly" ? _selectedDay : null,
                _startTime!,
                _endTime!,
              );
              Navigator.of(context).pop();
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobileView = MediaQuery.of(context).size.width < 600;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: isMobileView ? double.infinity : 400,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Text(
              'Add Day/Time',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Divider(),

            // Recurrence Dropdown
            DropdownButtonFormField<String>(
              value: _recurrence,
              items: const [
                DropdownMenuItem(value: 'Weekly', child: Text('Weekly')),
                DropdownMenuItem(value: 'Monthly', child: Text('Monthly')),
                DropdownMenuItem(value: 'Daily', child: Text('Daily')),
              ],
              onChanged: (value) => setState(() {
                _recurrence = value!;
                if (_recurrence == "Daily") {
                  _selectedDay = null; // Clear day selection for Daily schedules
                }
              }),
              decoration: const InputDecoration(
                labelText: 'Recurrence',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            // Day Picker (for Weekly and Monthly schedules)
            if (_recurrence == "Weekly" || _recurrence == "Monthly")
              DropdownButtonFormField<String>(
                value: _selectedDay,
                items: const [
                  DropdownMenuItem(value: 'Mondays', child: Text('Mondays')),
                  DropdownMenuItem(value: 'Tuesdays', child: Text('Tuesdays')),
                  DropdownMenuItem(value: 'Wednesdays', child: Text('Wednesdays')),
                  DropdownMenuItem(value: 'Thursdays', child: Text('Thursdays')),
                  DropdownMenuItem(value: 'Fridays', child: Text('Fridays')),
                  DropdownMenuItem(value: 'Saturdays', child: Text('Saturdays')),
                  DropdownMenuItem(value: 'Sundays', child: Text('Sundays')),
                ],
                onChanged: (value) => setState(() {
                  _selectedDay = value;
                }),
                decoration: const InputDecoration(
                  labelText: 'Select Day',
                  border: OutlineInputBorder(),
                ),
              ),
            if (_recurrence == "Weekly" || _recurrence == "Monthly")
              const SizedBox(height: 16),

            // Start and End Time Pickers
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _selectTime(isStartTime: true),
                    child: Text(
                      _startTime == null
                          ? 'Select Start Time'
                          : 'Start: ${_startTime!.format(context)}',
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _selectTime(isStartTime: false),
                    child: Text(
                      _endTime == null
                          ? 'Select End Time'
                          : 'End: ${_endTime!.format(context)}',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Save/Cancel Buttons
            _buildSaveCancelButtons(),
          ],
        ),
      ),
    );
  }
}

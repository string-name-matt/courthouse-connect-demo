// lib/features/class_scheduling/screens/class_schedule_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models/class_type_model.dart';
import '../models/location_model.dart';
import '../models/studio_model.dart';
import '../providers/schedule_provider.dart';
import '../widgets/schedule_grid.dart';

// --- REBUILT: Class Schedule Screen --
class ClassScheduleScreen extends ConsumerStatefulWidget {
  const ClassScheduleScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ClassScheduleScreen> createState() =>
      _ClassScheduleScreenState();
}

class _ClassScheduleScreenState extends ConsumerState<ClassScheduleScreen> {
  int? _selectedLocationId;
  int _selectedStudioId = 0;
  int _selectedClassId = 0;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = _getStartOfWeek(DateTime.now());
  }

  static DateTime _getStartOfWeek(DateTime date) {
    int daysToSubtract = date.weekday % 7;
    return DateTime(date.year, date.month, date.day - daysToSubtract);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text('Courthouse Class Schedules',
            style: GoogleFonts.poppins(
                color: Colors.grey.shade800, fontWeight: FontWeight.w600)),
        toolbarHeight: 110,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [Colors.blueGrey.shade100, Colors.blueGrey.shade100],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50.0),
          child: Consumer(
            builder: (context, ref, child) {
              final filtersAsync = ref.watch(scheduleFiltersProvider);
              return filtersAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, s) => Center(
                    child: Text('Error: $e',
                        style: const TextStyle(color: Colors.white))),
                data: (filterData) {
                  final locations = filterData['locations'] as List<Location>;
                  final studios = filterData['studios'] as List<Studio>;
                  final classTypes =
                      filterData['classTypes'] as List<ClassType>;

                  if (_selectedLocationId == null && locations.isNotEmpty) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() => _selectedLocationId =
                            int.tryParse(locations.first.id));
                      }
                    });
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16.0, vertical: 8.0),
                    child: Row(
                      children: [
                        Expanded(
                            child: _buildDropdown(
                                locations,
                                _selectedLocationId,
                                'Select Location',
                                (val) =>
                                    setState(() => _selectedLocationId = val))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _buildDropdown(
                                studios,
                                _selectedStudioId,
                                'All Studios',
                                (val) => setState(
                                    () => _selectedStudioId = val ?? 0))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _buildDropdown(
                                classTypes,
                                _selectedClassId,
                                'All Classes',
                                (val) => setState(
                                    () => _selectedClassId = val ?? 0))),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
      body: Column(
        children: [
          _buildWeekNavigator(),
          Expanded(
            child: _selectedLocationId == null
                ? const _SchedulePlaceholder()
                : Consumer(
                    builder: (context, ref, child) {
                      final filter = ScheduleFilter(
                          locationId: _selectedLocationId!,
                          studioId: _selectedStudioId,
                          classId: _selectedClassId,
                          date: _selectedDate);
                      final scheduleAsync = ref.watch(scheduleProvider(filter));
                      return AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Container(
                          key: ValueKey(filter),
                          child: scheduleAsync.when(
                            loading: () => const Center(
                                child: CircularProgressIndicator()),
                            error: (err, stack) =>
                                Center(child: Text('Error: $err')),
                            data: (dailySchedule) => ScheduleGrid(
                              dailySchedule: dailySchedule,
                              weekStartDate: _selectedDate,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekNavigator() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Colors.grey.shade300))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
              icon: const Icon(Icons.arrow_back_ios,
                  color: Colors.blueGrey, size: 20),
              onPressed: () => setState(() => _selectedDate =
                  _selectedDate.subtract(const Duration(days: 7)))),
          TextButton(
            style:
                TextButton.styleFrom(foregroundColor: Colors.blueGrey.shade800),
            onPressed: () async {
              final newDate = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030));
              if (newDate != null)
                setState(() => _selectedDate = _getStartOfWeek(newDate));
            },
            child: Text('Week of ${DateFormat.yMMMd().format(_selectedDate)}',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          IconButton(
              icon: const Icon(Icons.arrow_forward_ios,
                  color: Colors.blueGrey, size: 20),
              onPressed: () => setState(() =>
                  _selectedDate = _selectedDate.add(const Duration(days: 7)))),
        ],
      ),
    );
  }

  Widget _buildDropdown<T>(List<T> items, int? selectedValue, String label,
      ValueChanged<int?> onChanged) {
    String getName(item) {
      if (item is Location) return item.name;
      if (item is Studio) return item.name;
      if (item is ClassType) return item.name;
      return '';
    }

    int getId(item) {
      if (item is Location) return int.parse(item.id);
      if (item is Studio) return int.parse(item.id);
      if (item is ClassType) return int.parse(item.id);
      return 0;
    }

    return DropdownButtonFormField<int>(
      value: selectedValue,
      isExpanded: true,
      decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          hintText: label,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12.0)),
      items: items
          .map((item) => DropdownMenuItem(
              value: getId(item),
              child: Text(getName(item), overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: onChanged,
    );
  }
}

class _SchedulePlaceholder extends StatelessWidget {
  const _SchedulePlaceholder({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Opacity(
        opacity: 0.7,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/ch_logo_main.png',
                height: 100, color: Colors.grey.shade300),
            const SizedBox(height: 24),
            Text('Select a Location',
                style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade400)),
            Text('to view the class schedule.',
                style: GoogleFonts.poppins(
                    fontSize: 16, color: Colors.grey.shade400)),
          ],
        ),
      ),
    );
  }
}


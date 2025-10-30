// lib/features/class_scheduling/models/schedule_day_model.dart
import 'class_schedule_item.dart';

class ScheduleDay {
  final String dayName; // e.g., "SUN", "MON"
  final String date; // e.g., "29"
  final List<ClassScheduleItem> classes;

  ScheduleDay({
    required this.dayName,
    required this.date,
    required this.classes,
  });
}

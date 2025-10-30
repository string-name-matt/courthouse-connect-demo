// lib/features/class_scheduling/models/class_schedule_item.dart

class ClassScheduleItem {
  final int eventId;
  final String time;
  final String className;
  final String instructor;
  final String? imageUrl; // The small image for the class

  ClassScheduleItem({
    required this.eventId,
    required this.time,
    required this.className,
    required this.instructor,
    this.imageUrl,
  });
}

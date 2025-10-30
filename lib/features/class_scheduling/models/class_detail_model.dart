// lib/features/class_scheduling/models/class_detail_model.dart
class ClassDetail {
  final String timeRange;
  final String dayOfWeek;
  final String duration;
  final String shortDescription; // CHANGED: Was fullDescription
  final String? fullDescription; // NEW: For the full text, can be null
  final bool
      hasFullDescription; // NEW: To know if we should show the "View Full" button

  ClassDetail({
    required this.timeRange,
    required this.dayOfWeek,
    required this.duration,
    required this.shortDescription,
    this.fullDescription,
    required this.hasFullDescription,
  });
}

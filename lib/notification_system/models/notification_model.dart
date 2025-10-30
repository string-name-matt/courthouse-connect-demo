import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  subRequestAccepted,
  subRequestAvailable,
  newClassScheduled,
  reminder,
  general,
  maintenanceCompleted,
  maintenanceMoreInfo,
  maintenanceNewRequest,
}

extension NotificationTypeExtension on NotificationType {
  static NotificationType fromString(String type) {
    switch (type) {
      case 'subRequestAccepted':
        return NotificationType.subRequestAccepted;
      case 'subRequestAvailable':
        return NotificationType.subRequestAvailable;
      case 'newClassScheduled':
        return NotificationType.newClassScheduled;
      case 'reminder':
        return NotificationType.reminder;
      // Support both camelCase and snake_case for backwards compatibility
      case 'maintenanceCompleted':
      case 'maintenance_completed':
        return NotificationType.maintenanceCompleted;
      case 'maintenanceMoreInfo':
      case 'maintenance_more_info':
        return NotificationType.maintenanceMoreInfo;
      case 'maintenanceNewRequest':
      case 'maintenance_new_request':
        return NotificationType.maintenanceNewRequest;
      default:
        return NotificationType.general;
    }
  }
}

class NotificationModel {
  final String id;
  final String message;
  final NotificationType type;
  final DateTime? timestamp;
  final List<String> recipientIds;
  final List<String> readBy;
  final List<String> dismissedBy;
  final Map<String, dynamic>? data;

  NotificationModel({
    required this.id,
    required this.message,
    required this.type,
    required this.recipientIds,
    required this.readBy,
    required this.dismissedBy,
    this.timestamp,
    this.data,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return NotificationModel(
      id: doc.id,
      message: data['message'] ?? '',
      type: NotificationTypeExtension.fromString(data['type']),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
      recipientIds: List<String>.from(data['recipientIds'] ?? []),
      readBy: List<String>.from(data['readBy'] ?? []),
      dismissedBy: List<String>.from(data['dismissedBy'] ?? []),
      data: Map<String, dynamic>.from(data['data'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'message': message,
      'type': type.toString().split('.').last,
      'timestamp': timestamp != null
          ? Timestamp.fromDate(timestamp!)
          : FieldValue.serverTimestamp(),
      'recipientIds': recipientIds,
      'readBy': readBy,
      'dismissedBy': dismissedBy,
      'data': data,
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

enum WeekType {
  regular,
  wildcard,
  divisional,
  conference,
  superbowl,
}

class Week {
  final String id;
  final String seasonId;
  final int weekNumber;
  final WeekType weekType;
  final String displayName;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime pickDeadline;
  final bool isActive;
  final bool isCompleted;
  final int pointValue;

  Week({
    required this.id,
    required this.seasonId,
    required this.weekNumber,
    required this.weekType,
    required this.displayName,
    required this.startDate,
    required this.endDate,
    required this.pickDeadline,
    this.isActive = false,
    this.isCompleted = false,
    this.pointValue = 1,
  });

  factory Week.fromJson(Map<String, dynamic> json, String id) {
    return Week(
      id: id,
      seasonId: json['seasonId'] ?? '',
      weekNumber: json['weekNumber'] ?? 0,
      weekType: WeekType.values.firstWhere(
        (type) => type.name == json['weekType'],
        orElse: () => WeekType.regular,
      ),
      displayName: json['displayName'] ?? '',
      startDate: (json['startDate'] as Timestamp).toDate(),
      endDate: (json['endDate'] as Timestamp).toDate(),
      pickDeadline: (json['pickDeadline'] as Timestamp).toDate(),
      isActive: json['isActive'] ?? false,
      isCompleted: json['isCompleted'] ?? false,
      pointValue: json['pointValue'] ?? 1,
    );
  }

  factory Week.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Week(
      id: doc.id,
      seasonId: data['seasonId'] ?? '',
      weekNumber: data['weekNumber'] ?? 0,
      weekType: WeekType.values.firstWhere(
        (type) => type.name == data['weekType'],
        orElse: () => WeekType.regular,
      ),
      displayName: data['displayName'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      pickDeadline: (data['pickDeadline'] as Timestamp).toDate(),
      isActive: data['isActive'] ?? false,
      isCompleted: data['isCompleted'] ?? false,
      pointValue: data['pointValue'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'seasonId': seasonId,
      'weekNumber': weekNumber,
      'weekType': weekType.name,
      'displayName': displayName,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'pickDeadline': Timestamp.fromDate(pickDeadline),
      'isActive': isActive,
      'isCompleted': isCompleted,
      'pointValue': pointValue,
    };
  }

  bool get isPickable => DateTime.now().isBefore(pickDeadline) && !isCompleted;
}
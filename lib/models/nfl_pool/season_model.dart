import 'package:cloud_firestore/cloud_firestore.dart';

class Season {
  final String id;
  final int year;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final Map<String, int> playoffWeightings;

  Season({
    required this.id,
    required this.year,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.isActive = false,
    this.playoffWeightings = const {
      'wildcard': 2,
      'divisional': 3,
      'conference': 4,
      'superbowl': 5,
    },
  });

  factory Season.fromJson(Map<String, dynamic> json, String id) {
    return Season(
      id: id,
      year: json['year'] ?? 0,
      name: json['name'] ?? '',
      startDate: (json['startDate'] as Timestamp).toDate(),
      endDate: (json['endDate'] as Timestamp).toDate(),
      isActive: json['isActive'] ?? false,
      playoffWeightings: Map<String, int>.from(json['playoffWeightings'] ?? {
        'wildcard': 2,
        'divisional': 3,
        'conference': 4,
        'superbowl': 5,
      }),
    );
  }

  factory Season.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Season(
      id: doc.id,
      year: data['year'] ?? 0,
      name: data['name'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      isActive: data['isActive'] ?? false,
      playoffWeightings: Map<String, int>.from(data['playoffWeightings'] ?? {
        'wildcard': 2,
        'divisional': 3,
        'conference': 4,
        'superbowl': 5,
      }),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'year': year,
      'name': name,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'isActive': isActive,
      'playoffWeightings': playoffWeightings,
    };
  }
}
import 'package:cloud_firestore/cloud_firestore.dart';

class Pick {
  final String id;
  final String userId;
  final String gameId;
  final String weekId;
  final String seasonId;
  final String pickedTeam;
  final String pickedTeamAbbr;
  final DateTime submittedAt;
  final bool? isCorrect;
  final int pointsEarned;

  Pick({
    required this.id,
    required this.userId,
    required this.gameId,
    required this.weekId,
    required this.seasonId,
    required this.pickedTeam,
    required this.pickedTeamAbbr,
    required this.submittedAt,
    this.isCorrect,
    this.pointsEarned = 0,
  });

  factory Pick.fromJson(Map<String, dynamic> json, String id) {
    return Pick(
      id: id,
      userId: json['userId'] ?? '',
      gameId: json['gameId'] ?? '',
      weekId: json['weekId'] ?? '',
      seasonId: json['seasonId'] ?? '',
      pickedTeam: json['pickedTeam'] ?? '',
      pickedTeamAbbr: json['pickedTeamAbbr'] ?? '',
      submittedAt: (json['submittedAt'] as Timestamp).toDate(),
      isCorrect: json['isCorrect'],
      pointsEarned: json['pointsEarned'] ?? 0,
    );
  }

  factory Pick.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Pick(
      id: doc.id,
      userId: data['userId'] ?? '',
      gameId: data['gameId'] ?? '',
      weekId: data['weekId'] ?? '',
      seasonId: data['seasonId'] ?? '',
      pickedTeam: data['pickedTeam'] ?? '',
      pickedTeamAbbr: data['pickedTeamAbbr'] ?? '',
      submittedAt: (data['submittedAt'] as Timestamp).toDate(),
      isCorrect: data['isCorrect'],
      pointsEarned: data['pointsEarned'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'gameId': gameId,
      'weekId': weekId,
      'seasonId': seasonId,
      'pickedTeam': pickedTeam,
      'pickedTeamAbbr': pickedTeamAbbr,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'isCorrect': isCorrect,
      'pointsEarned': pointsEarned,
    };
  }

  Pick copyWith({
    String? id,
    String? userId,
    String? gameId,
    String? weekId,
    String? seasonId,
    String? pickedTeam,
    String? pickedTeamAbbr,
    DateTime? submittedAt,
    bool? isCorrect,
    int? pointsEarned,
  }) {
    return Pick(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      gameId: gameId ?? this.gameId,
      weekId: weekId ?? this.weekId,
      seasonId: seasonId ?? this.seasonId,
      pickedTeam: pickedTeam ?? this.pickedTeam,
      pickedTeamAbbr: pickedTeamAbbr ?? this.pickedTeamAbbr,
      submittedAt: submittedAt ?? this.submittedAt,
      isCorrect: isCorrect ?? this.isCorrect,
      pointsEarned: pointsEarned ?? this.pointsEarned,
    );
  }
}
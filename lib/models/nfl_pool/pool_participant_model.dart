import 'package:cloud_firestore/cloud_firestore.dart';

class PoolParticipant {
  final String id;
  final String userId;
  final String seasonId;
  final String displayName;
  final String email;
  final DateTime joinedAt;
  final int totalScore;
  final int weeklyWins;
  final int currentRank;
  final Map<String, int> weeklyScores;
  final bool isActive;
  final DateTime? lastPickSubmission;

  PoolParticipant({
    required this.id,
    required this.userId,
    required this.seasonId,
    required this.displayName,
    required this.email,
    required this.joinedAt,
    this.totalScore = 0,
    this.weeklyWins = 0,
    this.currentRank = 0,
    this.weeklyScores = const {},
    this.isActive = true,
    this.lastPickSubmission,
  });

  factory PoolParticipant.fromJson(Map<String, dynamic> json, String id) {
    return PoolParticipant(
      id: id,
      userId: json['userId'] ?? '',
      seasonId: json['seasonId'] ?? '',
      displayName: json['displayName'] ?? '',
      email: json['email'] ?? '',
      joinedAt: (json['joinedAt'] as Timestamp).toDate(),
      totalScore: json['totalScore'] ?? 0,
      weeklyWins: json['weeklyWins'] ?? 0,
      currentRank: json['currentRank'] ?? 0,
      weeklyScores: Map<String, int>.from(json['weeklyScores'] ?? {}),
      isActive: json['isActive'] ?? true,
      lastPickSubmission: json['lastPickSubmission'] != null
          ? (json['lastPickSubmission'] as Timestamp).toDate()
          : null,
    );
  }

  factory PoolParticipant.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PoolParticipant(
      id: doc.id,
      userId: data['userId'] ?? '',
      seasonId: data['seasonId'] ?? '',
      displayName: data['displayName'] ?? '',
      email: data['email'] ?? '',
      joinedAt: (data['joinedAt'] as Timestamp).toDate(),
      totalScore: data['totalScore'] ?? 0,
      weeklyWins: data['weeklyWins'] ?? 0,
      currentRank: data['currentRank'] ?? 0,
      weeklyScores: Map<String, int>.from(data['weeklyScores'] ?? {}),
      isActive: data['isActive'] ?? true,
      lastPickSubmission: data['lastPickSubmission'] != null
          ? (data['lastPickSubmission'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'seasonId': seasonId,
      'displayName': displayName,
      'email': email,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'totalScore': totalScore,
      'weeklyWins': weeklyWins,
      'currentRank': currentRank,
      'weeklyScores': weeklyScores,
      'isActive': isActive,
      'lastPickSubmission': lastPickSubmission != null
          ? Timestamp.fromDate(lastPickSubmission!)
          : null,
    };
  }

  PoolParticipant copyWith({
    String? id,
    String? userId,
    String? seasonId,
    String? displayName,
    String? email,
    DateTime? joinedAt,
    int? totalScore,
    int? weeklyWins,
    int? currentRank,
    Map<String, int>? weeklyScores,
    bool? isActive,
    DateTime? lastPickSubmission,
  }) {
    return PoolParticipant(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      seasonId: seasonId ?? this.seasonId,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      joinedAt: joinedAt ?? this.joinedAt,
      totalScore: totalScore ?? this.totalScore,
      weeklyWins: weeklyWins ?? this.weeklyWins,
      currentRank: currentRank ?? this.currentRank,
      weeklyScores: weeklyScores ?? this.weeklyScores,
      isActive: isActive ?? this.isActive,
      lastPickSubmission: lastPickSubmission ?? this.lastPickSubmission,
    );
  }

  int getWeekScore(String weekId) {
    return weeklyScores[weekId] ?? 0;
  }
}
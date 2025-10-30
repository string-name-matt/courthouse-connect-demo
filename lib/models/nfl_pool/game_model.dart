import 'package:cloud_firestore/cloud_firestore.dart';

enum GameStatus {
  scheduled,
  inProgress,
  completed,
  postponed,
  cancelled,
}

class Game {
  final String id;
  final String weekId;
  final String seasonId;
  final String homeTeam;
  final String awayTeam;
  final String homeTeamAbbr;
  final String awayTeamAbbr;
  final DateTime gameTime;
  final GameStatus status;
  final int? homeScore;
  final int? awayScore;
  final String? winningTeam;
  final bool isMondayNightGame;
  final bool isThursdayNightGame;
  final String? espnGameId;

  Game({
    required this.id,
    required this.weekId,
    required this.seasonId,
    required this.homeTeam,
    required this.awayTeam,
    required this.homeTeamAbbr,
    required this.awayTeamAbbr,
    required this.gameTime,
    this.status = GameStatus.scheduled,
    this.homeScore,
    this.awayScore,
    this.winningTeam,
    this.isMondayNightGame = false,
    this.isThursdayNightGame = false,
    this.espnGameId,
  });

  factory Game.fromJson(Map<String, dynamic> json, String id) {
    return Game(
      id: id,
      weekId: json['weekId'] ?? '',
      seasonId: json['seasonId'] ?? '',
      homeTeam: json['homeTeam'] ?? '',
      awayTeam: json['awayTeam'] ?? '',
      homeTeamAbbr: json['homeTeamAbbr'] ?? '',
      awayTeamAbbr: json['awayTeamAbbr'] ?? '',
      gameTime: (json['gameTime'] as Timestamp).toDate(),
      status: GameStatus.values.firstWhere(
        (status) => status.name == json['status'],
        orElse: () => GameStatus.scheduled,
      ),
      homeScore: json['homeScore'],
      awayScore: json['awayScore'],
      winningTeam: json['winningTeam'],
      isMondayNightGame: json['isMondayNightGame'] ?? false,
      isThursdayNightGame: json['isThursdayNightGame'] ?? false,
      espnGameId: json['espnGameId'],
    );
  }

  factory Game.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Game(
      id: doc.id,
      weekId: data['weekId'] ?? '',
      seasonId: data['seasonId'] ?? '',
      homeTeam: data['homeTeam'] ?? '',
      awayTeam: data['awayTeam'] ?? '',
      homeTeamAbbr: data['homeTeamAbbr'] ?? '',
      awayTeamAbbr: data['awayTeamAbbr'] ?? '',
      gameTime: (data['gameTime'] as Timestamp).toDate(),
      status: GameStatus.values.firstWhere(
        (status) => status.name == data['status'],
        orElse: () => GameStatus.scheduled,
      ),
      homeScore: data['homeScore'],
      awayScore: data['awayScore'],
      winningTeam: data['winningTeam'],
      isMondayNightGame: data['isMondayNightGame'] ?? false,
      isThursdayNightGame: data['isThursdayNightGame'] ?? false,
      espnGameId: data['espnGameId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'weekId': weekId,
      'seasonId': seasonId,
      'homeTeam': homeTeam,
      'awayTeam': awayTeam,
      'homeTeamAbbr': homeTeamAbbr,
      'awayTeamAbbr': awayTeamAbbr,
      'gameTime': Timestamp.fromDate(gameTime),
      'status': status.name,
      'homeScore': homeScore,
      'awayScore': awayScore,
      'winningTeam': winningTeam,
      'isMondayNightGame': isMondayNightGame,
      'isThursdayNightGame': isThursdayNightGame,
      'espnGameId': espnGameId,
    };
  }

  bool get isCompleted => status == GameStatus.completed;
  bool get isInProgress => status == GameStatus.inProgress;
  bool get isScheduled => status == GameStatus.scheduled;
  bool get isPickable => DateTime.now().isBefore(gameTime) && !isCompleted;
  
  String get displayScore {
    if (homeScore != null && awayScore != null) {
      return '$awayTeamAbbr $awayScore - $homeScore $homeTeamAbbr';
    }
    return '$awayTeamAbbr @ $homeTeamAbbr';
  }
}
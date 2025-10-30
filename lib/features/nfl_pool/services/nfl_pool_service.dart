import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/nfl_pool/season_model.dart';
import '../../../models/nfl_pool/week_model.dart';
import '../../../models/nfl_pool/game_model.dart';
import '../../../models/nfl_pool/pick_model.dart';
import '../../../models/nfl_pool/pool_participant_model.dart';
import 'nfl_email_service.dart';

class NFLPoolService {
  static final String businessId = 'courthouse_club_fitness';
  static final CollectionReference seasonsRef = FirebaseFirestore.instance
      .collection('businesses')
      .doc(businessId)
      .collection('nfl_pool')
      .doc('data')
      .collection('seasons');
  
  static final CollectionReference weeksRef = FirebaseFirestore.instance
      .collection('businesses')
      .doc(businessId)
      .collection('nfl_pool')
      .doc('data')
      .collection('weeks');
      
  static final CollectionReference gamesRef = FirebaseFirestore.instance
      .collection('businesses')
      .doc(businessId)
      .collection('nfl_pool')
      .doc('data')
      .collection('games');
      
  static final CollectionReference picksRef = FirebaseFirestore.instance
      .collection('businesses')
      .doc(businessId)
      .collection('nfl_pool')
      .doc('data')
      .collection('picks');
      
  static final CollectionReference participantsRef = FirebaseFirestore.instance
      .collection('businesses')
      .doc(businessId)
      .collection('nfl_pool')
      .doc('data')
      .collection('participants');

  // Season operations
  static Future<String> createSeason(Season season) async {
    try {
      final docRef = await seasonsRef.add(season.toJson());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create season: $e');
    }
  }

  static Future<Season?> getActiveSeason() async {
    try {
      final snapshot = await seasonsRef
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();
      
      if (snapshot.docs.isNotEmpty) {
        return Season.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get active season: $e');
    }
  }

  static Future<List<Season>> getAllSeasons() async {
    try {
      final snapshot = await seasonsRef.orderBy('year', descending: true).get();
      return snapshot.docs.map((doc) => Season.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get seasons: $e');
    }
  }

  static Future<void> updateSeason(String seasonId, Map<String, dynamic> data) async {
    try {
      await seasonsRef.doc(seasonId).update(data);
    } catch (e) {
      throw Exception('Failed to update season: $e');
    }
  }

  static Future<void> updateWeek(String weekId, Map<String, dynamic> data) async {
    try {
      await weeksRef.doc(weekId).update(data);
    } catch (e) {
      throw Exception('Failed to update week: $e');
    }
  }

  static Future<void> activateWeek(String seasonId, String weekId) async {
    try {
      // First, deactivate all weeks in the season
      final currentWeeks = await getWeeksBySeason(seasonId);
      for (final week in currentWeeks) {
        if (week.isActive) {
          await updateWeek(week.id, {'isActive': false});
        }
      }

      // Then activate the selected week
      await updateWeek(weekId, {'isActive': true});

      // Get the activated week for email notification
      final weekDoc = await weeksRef.doc(weekId).get();
      if (weekDoc.exists) {
        final week = Week.fromFirestore(weekDoc);

        // Send new week notification to all participants
        try {
          await NFLEmailService.sendNewWeekNotification(
            seasonId: seasonId,
            week: week,
          );
        } catch (emailError) {
          // Log error but don't fail the week activation
          print('⚠️ Week activated but email notification failed: $emailError');
        }
      }
    } catch (e) {
      throw Exception('Failed to activate week: $e');
    }
  }

  // Week operations
  static Future<String> createWeek(Week week) async {
    try {
      final docRef = await weeksRef.add(week.toJson());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create week: $e');
    }
  }

  static Future<List<Week>> getWeeksBySeason(String seasonId) async {
    try {
      final snapshot = await weeksRef
          .where('seasonId', isEqualTo: seasonId)
          .orderBy('weekNumber')
          .get();
      return snapshot.docs.map((doc) => Week.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get weeks: $e');
    }
  }

  static Future<Week?> getCurrentWeek(String seasonId) async {
    try {
      final snapshot = await weeksRef
          .where('seasonId', isEqualTo: seasonId)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();
      
      if (snapshot.docs.isNotEmpty) {
        return Week.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get current week: $e');
    }
  }

  // Game operations
  static Future<String> createGame(Game game) async {
    try {
      final docRef = await gamesRef.add(game.toJson());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create game: $e');
    }
  }

  static Future<List<Game>> getGamesByWeek(String weekId) async {
    try {
      final snapshot = await gamesRef
          .where('weekId', isEqualTo: weekId)
          .orderBy('gameTime')
          .get();
      return snapshot.docs.map((doc) => Game.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get games: $e');
    }
  }

  static Future<void> updateGameResult(String gameId, String winningTeam, int homeScore, int awayScore) async {
    try {
      await gamesRef.doc(gameId).update({
        'winningTeam': winningTeam,
        'homeScore': homeScore,
        'awayScore': awayScore,
        'status': GameStatus.completed.name,
      });
    } catch (e) {
      throw Exception('Failed to update game result: $e');
    }
  }

  static Future<void> deleteGame(String gameId) async {
    try {
      // First delete any picks for this game
      final picksSnapshot = await picksRef
          .where('gameId', isEqualTo: gameId)
          .get();
      
      for (final pickDoc in picksSnapshot.docs) {
        await pickDoc.reference.delete();
      }
      
      // Then delete the game
      await gamesRef.doc(gameId).delete();
    } catch (e) {
      throw Exception('Failed to delete game: $e');
    }
  }

  // Pick operations
  static Future<String> submitPick(Pick pick) async {
    try {
      final existingPickQuery = await picksRef
          .where('userId', isEqualTo: pick.userId)
          .where('gameId', isEqualTo: pick.gameId)
          .limit(1)
          .get();

      if (existingPickQuery.docs.isNotEmpty) {
        await picksRef.doc(existingPickQuery.docs.first.id).update(pick.toJson());
        return existingPickQuery.docs.first.id;
      } else {
        final docRef = await picksRef.add(pick.toJson());
        return docRef.id;
      }
    } catch (e) {
      throw Exception('Failed to submit pick: $e');
    }
  }

  static Future<List<Pick>> getUserPicksForWeek(String userId, String weekId) async {
    try {
      final snapshot = await picksRef
          .where('userId', isEqualTo: userId)
          .where('weekId', isEqualTo: weekId)
          .get();
      return snapshot.docs.map((doc) => Pick.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get user picks: $e');
    }
  }

  static Future<List<Pick>> getAllPicksForWeek(String weekId) async {
    try {
      final snapshot = await picksRef
          .where('weekId', isEqualTo: weekId)
          .get();
      return snapshot.docs.map((doc) => Pick.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get all picks for week: $e');
    }
  }

  static Future<List<Pick>> getPicksByUser(String userId, String seasonId) async {
    try {
      final snapshot = await picksRef
          .where('userId', isEqualTo: userId)
          .where('seasonId', isEqualTo: seasonId)
          .orderBy('submittedAt', descending: true)
          .get();
      return snapshot.docs.map((doc) => Pick.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get picks by user: $e');
    }
  }

  // Participant operations
  static Future<String> joinPool(PoolParticipant participant) async {
    try {
      final existingParticipantQuery = await participantsRef
          .where('userId', isEqualTo: participant.userId)
          .where('seasonId', isEqualTo: participant.seasonId)
          .limit(1)
          .get();

      if (existingParticipantQuery.docs.isNotEmpty) {
        throw Exception('User is already participating in this season');
      }

      final docRef = await participantsRef.add(participant.toJson());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to join pool: $e');
    }
  }

  static Future<PoolParticipant?> getParticipant(String userId, String seasonId) async {
    try {
      final snapshot = await participantsRef
          .where('userId', isEqualTo: userId)
          .where('seasonId', isEqualTo: seasonId)
          .limit(1)
          .get();
      
      if (snapshot.docs.isNotEmpty) {
        return PoolParticipant.fromFirestore(snapshot.docs.first);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get participant: $e');
    }
  }

  static Future<List<PoolParticipant>> getLeaderboard(String seasonId) async {
    try {
      final snapshot = await participantsRef
          .where('seasonId', isEqualTo: seasonId)
          .where('isActive', isEqualTo: true)
          .orderBy('totalScore', descending: true)
          .get();
      return snapshot.docs.map((doc) => PoolParticipant.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get leaderboard: $e');
    }
  }

  static Future<void> updateParticipantScore(String participantId, int totalScore, Map<String, int> weeklyScores) async {
    try {
      await participantsRef.doc(participantId).update({
        'totalScore': totalScore,
        'weeklyScores': weeklyScores,
        'lastPickSubmission': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update participant score: $e');
    }
  }

  static Future<void> updateParticipantStatus(String participantId, bool isActive) async {
    try {
      await participantsRef.doc(participantId).update({
        'isActive': isActive,
        'statusUpdatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update participant status: $e');
    }
  }

  static Future<void> deleteParticipant(String participantId) async {
    try {
      // Get the participant to find their userId
      final participantDoc = await participantsRef.doc(participantId).get();
      if (participantDoc.exists) {
        final participant = PoolParticipant.fromFirestore(participantDoc);
        
        // Delete any picks for this participant's userId
        final picksSnapshot = await picksRef
            .where('userId', isEqualTo: participant.userId)
            .get();
        
        for (final pickDoc in picksSnapshot.docs) {
          await pickDoc.reference.delete();
        }
      }
      
      // Then delete the participant
      await participantsRef.doc(participantId).delete();
    } catch (e) {
      throw Exception('Failed to delete participant: $e');
    }
  }

  // Scoring operations
  static Future<void> calculateWeeklyScores(String weekId) async {
    try {
      final games = await getGamesByWeek(weekId);
      final completedGames = games.where((game) => game.isCompleted).toList();
      
      if (completedGames.isEmpty) return;

      final allPicks = await getAllPicksForWeek(weekId);
      final Map<String, List<Pick>> userPicks = {};
      
      for (final pick in allPicks) {
        userPicks.putIfAbsent(pick.userId, () => []).add(pick);
      }

      for (final userId in userPicks.keys) {
        int weekScore = 0;
        final picks = userPicks[userId]!;
        
        for (final pick in picks) {
          final game = completedGames.firstWhere(
            (g) => g.id == pick.gameId,
            orElse: () => games.first,
          );
          
          if (game.isCompleted && pick.pickedTeam == game.winningTeam) {
            weekScore += 1;
            await picksRef.doc(pick.id).update({
              'isCorrect': true,
              'pointsEarned': 1,
            });
          }
        }

        final participant = await getParticipant(userId, picks.first.seasonId);
        if (participant != null) {
          final updatedWeeklyScores = Map<String, int>.from(participant.weeklyScores);
          updatedWeeklyScores[weekId] = weekScore;
          final newTotalScore = updatedWeeklyScores.values.fold(0, (sum, score) => sum + score);
          
          await updateParticipantScore(participant.id, newTotalScore, updatedWeeklyScores);
        }
      }
    } catch (e) {
      throw Exception('Failed to calculate weekly scores: $e');
    }
  }
}
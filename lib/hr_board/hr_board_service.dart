import 'package:cloud_firestore/cloud_firestore.dart';
import 'hr_card_model.dart';

class HrBoardService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references - matches marketing board structure
  CollectionReference get _cardsCollection =>
      _firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('boards')
          .doc('hr')
          .collection('cards');

  CollectionReference _commentsCollection(String cardId) =>
      _cardsCollection.doc(cardId).collection('comments');

  /// Watch HR cards from the last N days, ordered by creation date (newest first)
  Stream<List<HrCard>> watchCards({int daysBack = 90}) {
    final cutoffDate = DateTime.now().subtract(Duration(days: daysBack));

    return _cardsCollection
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoffDate))
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return HrCard.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  /// Create a new HR card
  Future<String> createCard(HrCard card) async {
    final docRef = await _cardsCollection.add(card.toMap());
    return docRef.id;
  }

  /// Update an existing HR card
  Future<void> updateCard(HrCard card) async {
    await _cardsCollection.doc(card.id).update(card.toMap());
  }

  /// Update just the status of a card (also increments activity count and updates timestamp)
  Future<void> updateStatus({
    required String cardId,
    required String status,
  }) async {
    await _cardsCollection.doc(cardId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
      'activityCount': FieldValue.increment(1),
    });
  }

  /// Add a comment to a card
  Future<void> addComment(HrComment comment) async {
    // Add the comment
    await _commentsCollection(comment.cardId).add(comment.toMap());

    // Increment comment count on the card
    await _cardsCollection.doc(comment.cardId).update({
      'commentCount': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Watch comments for a specific card
  Stream<List<HrComment>> watchComments(String cardId) {
    return _commentsCollection(cardId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return HrComment.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  /// Get a single card by ID
  Future<HrCard?> getCard(String cardId) async {
    final doc = await _cardsCollection.doc(cardId).get();
    if (!doc.exists) return null;
    return HrCard.fromMap(doc.id, doc.data() as Map<String, dynamic>);
  }
}
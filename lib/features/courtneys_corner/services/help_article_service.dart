import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/help_article_model.dart';

class HelpArticleService {
  static final _firestore = FirebaseFirestore.instance;

  /// Create or Update Article
  static Future<void> upsertArticle({
    required String businessId,
    required HelpArticle article,
  }) async {
    final docRef = _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_articles")
        .doc(article.id);

    await docRef.set(article.toJson(), SetOptions(merge: true));
  }

  /// Fetch all articles
  static Future<List<HelpArticle>> getAllHelpArticles({
    required String businessId,
  }) async {
    final snapshot = await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_articles")
        .get();

    return snapshot.docs.map((doc) => HelpArticle.fromFirestore(doc)).toList();
  }

  /// Fetch articles with optional expiration filtering
  static Future<List<HelpArticle>> getVisibleArticles({
    required String businessId,
  }) async {
    final snapshot = await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_articles")
        .where("isHidden", isEqualTo: false)
        .get();

    final now = Timestamp.now();
    return snapshot.docs
        .map((doc) => HelpArticle.fromFirestore(doc))
        .where((article) =>
            article.expirationDate == null ||
            article.expirationDate!.compareTo(DateTime.now()) > 0)
        .toList();
  }

  /// Delete Article
  static Future<void> deleteArticle({
    required String businessId,
    required String articleId,
  }) async {
    await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_articles")
        .doc(articleId)
        .delete();
  }

  /// Move Article (for drag & drop)
  static Future<void> moveArticle({
    required String businessId,
    required String articleId,
    required String newCategoryId,
    String? newSubcategoryId,
    String? newSubSubcategoryId,
  }) async {
    final docRef = _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_articles")
        .doc(articleId);

    await docRef.update({
      "categoryId": newCategoryId,
      "subcategoryId": newSubcategoryId,
      "subSubcategoryId": newSubSubcategoryId,
      "updatedAt": Timestamp.now(),
    });
  }

  /// Toggle Article Visibility
  static Future<void> toggleVisibility({
    required String businessId,
    required String articleId,
    required bool hide,
  }) async {
    await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_articles")
        .doc(articleId)
        .update({
      "isHidden": hide,
      "updatedAt": Timestamp.now(),
    });
  }

  /// Update Article with specific fields
  static Future<void> updateArticle({
    required String businessId,
    required String articleId,
    required Map<String, dynamic> updates,
  }) async {
    final docRef = _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_articles")
        .doc(articleId);

    // Always update the updatedAt timestamp
    final updatesWithTimestamp = {
      ...updates,
      'updatedAt': Timestamp.now(),
    };

    await docRef.update(updatesWithTimestamp);
  }

  /// Duplicate Article
  static Future<String> duplicateArticle({
    required String businessId,
    required String articleId,
  }) async {
    // Fetch the original article
    final originalDoc = await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_articles")
        .doc(articleId)
        .get();

    if (!originalDoc.exists) {
      throw Exception('Article not found');
    }

    final originalArticle = HelpArticle.fromFirestore(originalDoc);

    // Create a new document reference
    final newDocRef = _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_articles")
        .doc();

    // Create the duplicate with a modified title
    final duplicateData = originalArticle.toJson();
    duplicateData['title'] = '${originalArticle.title} (Copy)';
    duplicateData['createdAt'] = Timestamp.now();
    duplicateData['updatedAt'] = Timestamp.now();

    await newDocRef.set(duplicateData);

    return newDocRef.id;
  }
}

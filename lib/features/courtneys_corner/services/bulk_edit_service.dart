import 'package:cloud_firestore/cloud_firestore.dart';

class BulkEditService {
  static final _firestore = FirebaseFirestore.instance;
  static const String _businessId = 'courthouse_club_fitness';

  /// Moves multiple articles to a new category
  static Future<void> moveArticlesToCategory({
    required List<String> articleIds,
    required String newCategoryId,
    String? newSubcategoryId,
    String? newSubSubcategoryId,
  }) async {
    final batch = _firestore.batch();
    
    for (final articleId in articleIds) {
      final docRef = _firestore
          .collection('businesses/$_businessId/help_articles')
          .doc(articleId);
      
      batch.update(docRef, {
        'categoryId': newCategoryId,
        'subcategoryId': newSubcategoryId,
        'subSubcategoryId': newSubSubcategoryId,
        'updatedAt': Timestamp.now(),
      });
    }

    await batch.commit();
  }

  /// Updates job title restrictions for multiple articles
  static Future<void> updateJobTitleRestrictions({
    required List<String> articleIds,
    required List<String> jobTitles,
  }) async {
    final batch = _firestore.batch();
    
    for (final articleId in articleIds) {
      final docRef = _firestore
          .collection('businesses/$_businessId/help_articles')
          .doc(articleId);
      
      batch.update(docRef, {
        'restrictedToRoles': jobTitles.isEmpty ? ['All'] : jobTitles,
        'updatedAt': Timestamp.now(),
      });
    }

    await batch.commit();
  }

  /// Sets expiration date for multiple articles
  static Future<void> setExpirationDate({
    required List<String> articleIds,
    DateTime? expirationDate,
  }) async {
    final batch = _firestore.batch();
    
    for (final articleId in articleIds) {
      final docRef = _firestore
          .collection('businesses/$_businessId/help_articles')
          .doc(articleId);
      
      batch.update(docRef, {
        'expirationDate': expirationDate != null 
            ? Timestamp.fromDate(expirationDate) 
            : null,
        'updatedAt': Timestamp.now(),
      });
    }

    await batch.commit();
  }

  /// Deletes multiple articles
  static Future<void> deleteArticles({
    required List<String> articleIds,
  }) async {
    final batch = _firestore.batch();
    
    for (final articleId in articleIds) {
      final docRef = _firestore
          .collection('businesses/$_businessId/help_articles')
          .doc(articleId);
      
      batch.delete(docRef);
    }

    await batch.commit();
  }
}
// lib/services/help_category_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/help_category_model.dart';

class HelpCategoryService {
  static final _firestore = FirebaseFirestore.instance;

  /// Real-time stream of all help categories
  static Stream<List<HelpCategory>> streamCategories(String businessId) {
    return _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .orderBy("order")
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => HelpCategory.fromFirestore(doc))
            .toList());
  }

  /// Update the name of a category
  static Future<void> updateCategoryName({
    required String businessId,
    required String categoryId,
    required String newName,
  }) async {
    await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc(categoryId)
        .update({
      "name": newName,
      "updatedAt": Timestamp.now(),
    });
  }

  /// Update category order (drag & drop)
  static Future<void> updateCategoryOrder({
    required String businessId,
    required List<String> orderedIds,
  }) async {
    WriteBatch batch = _firestore.batch();

    for (int i = 0; i < orderedIds.length; i++) {
      final docRef = _firestore
          .collection("businesses")
          .doc(businessId)
          .collection("help_categories")
          .doc(orderedIds[i]);

      batch.update(docRef, {"order": i});
    }

    await batch.commit();
  }

  /// Delete a category (does NOT yet delete its articles)
  static Future<void> deleteCategory({
    required String businessId,
    required String categoryId,
  }) async {
    await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc(categoryId)
        .delete();
  }
}

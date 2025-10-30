import 'package:cloud_firestore/cloud_firestore.dart';

class CategoryAdminService {
  static final _firestore = FirebaseFirestore.instance;

  /// ---- CATEGORY ----

  static Future<String> createCategory(String businessId, String name) async {
    final docRef = _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc();

    await docRef.set({
      "name": name,
      "order": 999,
      "createdAt": Timestamp.now(),
      "updatedAt": Timestamp.now(),
    });

    return docRef.id;
  }

  static Future<void> updateCategoryName(
      String businessId, String categoryId, String name) async {
    await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc(categoryId)
        .update({
      "name": name,
      "updatedAt": Timestamp.now(),
    });
  }

  static Future<void> deleteCategory(
      String businessId, String categoryId) async {
    await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc(categoryId)
        .delete();
  }

  static Future<void> updateCategoryOrder(
      String businessId, List<String> orderedIds) async {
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

  /// ---- SUBCATEGORY ----

  static Future<void> addSubcategory(
      String businessId, String categoryId, String subcategoryName) async {
    final docRef = _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc(categoryId)
        .collection("subcategories")
        .doc(subcategoryName);

    await docRef.set({
      "name": subcategoryName,
      "order": 999,
      "createdAt": Timestamp.now(),
      "updatedAt": Timestamp.now(),
    });
  }

  static Future<void> updateSubcategoryName(String businessId,
      String categoryId, String subcategoryId, String newName) async {
    await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc(categoryId)
        .collection("subcategories")
        .doc(subcategoryId)
        .update({
      "name": newName,
      "updatedAt": Timestamp.now(),
    });
  }

  static Future<void> deleteSubcategory(
      String businessId, String categoryId, String subcategoryId) async {
    await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc(categoryId)
        .collection("subcategories")
        .doc(subcategoryId)
        .delete();
  }

  static Future<void> updateSubcategoryOrder(
      String businessId, String categoryId, List<String> orderedIds) async {
    WriteBatch batch = _firestore.batch();
    for (int i = 0; i < orderedIds.length; i++) {
      final docRef = _firestore
          .collection("businesses")
          .doc(businessId)
          .collection("help_categories")
          .doc(categoryId)
          .collection("subcategories")
          .doc(orderedIds[i]);
      batch.update(docRef, {"order": i});
    }
    await batch.commit();
  }

  /// ---- SUB-SUBCATEGORY ----

  static Future<void> addSubSubcategory(String businessId, String categoryId,
      String subcategoryId, String subSubName) async {
    final docRef = _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc(categoryId)
        .collection("subcategories")
        .doc(subcategoryId)
        .collection("subsubcategories")
        .doc(subSubName);

    await docRef.set({
      "name": subSubName,
      "order": 999,
      "createdAt": Timestamp.now(),
      "updatedAt": Timestamp.now(),
    });
  }

  static Future<void> updateSubSubcategoryName(
      String businessId,
      String categoryId,
      String subcategoryId,
      String subSubId,
      String newName) async {
    await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc(categoryId)
        .collection("subcategories")
        .doc(subcategoryId)
        .collection("subsubcategories")
        .doc(subSubId)
        .update({
      "name": newName,
      "updatedAt": Timestamp.now(),
    });
  }

  static Future<void> deleteSubSubcategory(String businessId, String categoryId,
      String subcategoryId, String subSubId) async {
    await _firestore
        .collection("businesses")
        .doc(businessId)
        .collection("help_categories")
        .doc(categoryId)
        .collection("subcategories")
        .doc(subcategoryId)
        .collection("subsubcategories")
        .doc(subSubId)
        .delete();
  }

  static Future<void> updateSubSubcategoryOrder(String businessId,
      String categoryId, String subcategoryId, List<String> orderedIds) async {
    WriteBatch batch = _firestore.batch();
    for (int i = 0; i < orderedIds.length; i++) {
      final docRef = _firestore
          .collection("businesses")
          .doc(businessId)
          .collection("help_categories")
          .doc(categoryId)
          .collection("subcategories")
          .doc(subcategoryId)
          .collection("subsubcategories")
          .doc(orderedIds[i]);
      batch.update(docRef, {"order": i});
    }
    await batch.commit();
  }
}

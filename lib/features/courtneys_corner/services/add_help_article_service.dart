import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;

import 'article_embedding_service.dart';

class AddHelpArticleService {
  static Future<String> saveArticle({
    required String title,
    required String description,
    required String? selectedCategory,
    required String? selectedSubcategory,
    required String? selectedSubSubcategory,
    required String newCategoryName,
    required String newSubcategoryName,
    required String newSubSubcategoryName,
    required bool isAddingNewCategory,
    required bool isAddingNewSubcategory,
    required bool isAddingNewSubSubcategory,
    required List<String> selectedKeywords,
    required List<String> selectedRoles,
    required List<String> selectedJobTitles,
    required DateTime? expirationDate,
    required quill.QuillController quillController,
    required List<Map<String, String>> attachments,
  }) async {
    if (title.isEmpty ||
        description.isEmpty ||
        (selectedCategory == null && newCategoryName.isEmpty) ||
        selectedKeywords.isEmpty) {
      throw Exception(
          "Title, Description, Category, and at least one keyword are required!");
    }

    final categoryName =
        isAddingNewCategory ? newCategoryName.trim() : selectedCategory ?? "";
    final subSubcategoryName = isAddingNewSubSubcategory
        ? newSubSubcategoryName.trim()
        : selectedSubSubcategory ?? "";

    String categoryId = categoryName;

    if (isAddingNewCategory && categoryName.isNotEmpty) {
      final newCategoryRef = FirebaseFirestore.instance
          .collection("businesses")
          .doc("courthouse_club_fitness")
          .collection("help_categories")
          .doc();
      await newCategoryRef.set({"name": categoryName, "order": 0});
      categoryId = newCategoryRef.id;
    }

    final subcategoryName = isAddingNewSubcategory
        ? newSubcategoryName.trim()
        : selectedSubcategory ?? "";
    final subcategoryId = subcategoryName.isEmpty ? null : subcategoryName;

    final content = quillController.document.toDelta().toJson();

    final newArticleRef = FirebaseFirestore.instance
        .collection("businesses")
        .doc("courthouse_club_fitness")
        .collection("help_articles")
        .doc();

    await newArticleRef.set({
      "id": newArticleRef.id,
      "title": title,
      "description": description,
      "categoryId": categoryId,
      "subcategoryId": subcategoryId,
      "subSubcategoryId":
          subSubcategoryName.isEmpty ? null : subSubcategoryName,
      "keywords": selectedKeywords,
      "restrictedToRoles": selectedJobTitles.isEmpty ? ["All"] : selectedJobTitles,
      "content": content,
      "attachments": attachments,
      "createdAt": Timestamp.now(),
      "updatedAt": Timestamp.now(),
      "expirationDate":
          expirationDate != null ? Timestamp.fromDate(expirationDate) : null,
    });

    final embeddingService = ArticleEmbeddingService(
      openAiApiKey: dotenv.get('OPENAI_API_KEY'),
    );

    await embeddingService
        .generateAndStoreEmbeddingForArticle(newArticleRef.id);

    return categoryId;
  }
}

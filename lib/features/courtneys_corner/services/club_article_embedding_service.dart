import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';

import 'article_embedding_service.dart';

/// Service to generate and store embeddings for club news articles.
class ClubArticleEmbeddingService {
  final Dio _dio = Dio();
  final String openAiApiKey;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  ClubArticleEmbeddingService({required this.openAiApiKey});

  /// Generates an embedding for the given [text] using OpenAI.
  Future<List<double>> generateEmbedding(String text) async {
    try {
      final response = await _dio.post(
        'https://api.openai.com/v1/embeddings',
        options: Options(headers: {
          'Authorization': 'Bearer $openAiApiKey',
        }),
        data: {
          'input': text,
          'model': 'text-embedding-ada-002',
        },
      );

      return List<double>.from(
        response.data['data'][0]['embedding'] as List<dynamic>,
      );
    } catch (e) {
      print('❌ Error generating embedding: $e');
      return [];
    }
  }

  /// Generates and stores the embedding for a single article by its [articleId].
  Future<void> generateAndStoreEmbeddingForArticle(String articleId) async {
    try {
      final docRef = firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('articles')
          .doc(articleId);

      final docSnap = await docRef.get();
      if (!docSnap.exists) {
        print('❌ Article $articleId not found in Firestore.');
        return;
      }

      final data = docSnap.data() as Map<String, dynamic>;
      final title = data['title'] ?? '';
      final description = data['description'] ?? '';

      final text = '$title\n\n${_extractPlainText(description)}';
      final embedding = await generateEmbedding(text);
      if (embedding.isEmpty) {
        print('❌ Failed to generate embedding for $articleId.');
        return;
      }

      await docRef.update({'embedding': embedding});
      print('✅ Embedding stored for article $articleId');
    } catch (e) {
      print('❌ Error in generateAndStoreEmbeddingForArticle: $e');
    }
  }

  /// Generates embeddings for all articles in the collection.
  Future<void> generateAndStoreAllEmbeddings({bool overwrite = false}) async {
    try {
      final collectionRef = firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('articles');

      final querySnapshot = await collectionRef.get();
      print('Found ${querySnapshot.size} club articles. Processing...');

      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final alreadyHas = data['embedding'] != null;
        if (alreadyHas && !overwrite) {
          print('Skipping ${doc.id}, already has embedding.');
          continue;
        }

        final title = data['title'] ?? '';
        final description = data['description'] ?? '';
        final text = '$title\n\n${_extractPlainText(description)}';

        final embedding = await generateEmbedding(text);
        if (embedding.isEmpty) {
          print('❌ Failed to generate embedding for ${doc.id}. Skipping...');
          continue;
        }

        await doc.reference.update({'embedding': embedding});
        print('✅ Embedded doc ${doc.id}');
      }

      print('✅ Done embedding all club articles!');
    } catch (e) {
      print('❌ Error in generateAndStoreAllEmbeddings: $e');
    }
  }

  String _extractPlainText(dynamic quillJson) {
    if (quillJson is String) {
      try {
        quillJson = quillJson.isEmpty ? [] : jsonDecode(quillJson);
      } catch (_) {
        return quillJson;
      }
    }
    return ArticleEmbeddingService.extractPlainTextFromContent(quillJson);
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';

class ArticleEmbeddingService {
  final Dio _dio = Dio();
  final String openAiApiKey; // We'll pass the key via constructor
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  ArticleEmbeddingService({required this.openAiApiKey});

  /// Generates an embedding for the given [text] using text-embedding-ada-002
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

      List<double> embedding = List<double>.from(
        response.data['data'][0]['embedding'] as List<dynamic>,
      );
      return embedding;
    } catch (e) {
      print('❌ Error generating embedding: $e');
      return [];
    }
  }

  /// Generates and stores the embedding for a single Help Article by its [articleId].
  Future<void> generateAndStoreEmbeddingForArticle(String articleId) async {
    try {
      // 1) Get the article document
      final docRef = firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('help_articles')
          .doc(articleId);

      final docSnap = await docRef.get();
      if (!docSnap.exists) {
        print('❌ Article $articleId not found in Firestore.');
        return;
      }

      // 2) Extract relevant fields
      final data = docSnap.data() as Map<String, dynamic>;
      final title = data['title'] ?? '';
      final description = data['description'] ?? '';
      final content = data['content'] ?? [];

      // 3) Convert the Quill content into plain text (or partial text)
      final contentString = extractPlainTextFromContent(content);

      // 4) Combine it all into one text block
      final combinedText = '$title\n\n$description\n\n$contentString';

      // 5) Generate the embedding
      final embedding = await generateEmbedding(combinedText);
      if (embedding.isEmpty) {
        print('❌ Failed to generate embedding for $articleId.');
        return;
      }

      // 6) Store the embedding in the Firestore doc
      await docRef.update({
        'embedding': embedding,
      });
      print('✅ Embedding stored for article $articleId');
    } catch (e) {
      print('❌ Error in generateAndStoreEmbeddingForArticle: $e');
    }
  }

  /// Converts Quill delta content to plain text
  static String extractPlainTextFromContent(dynamic content) {
    if (content is List) {
      final buffer = StringBuffer();
      for (var block in content) {
        if (block is Map && block.containsKey('insert')) {
          final insertedText = block['insert'];
          if (insertedText is String) {
            buffer.write(insertedText);
          }
        }
      }
      return buffer.toString();
    }
    return '';
  }

  /// Loops over all articles in `help_articles` and stores an embedding for each.
  /// By default, if an article already has `embedding`, we skip it.
  Future<void> generateAndStoreAllEmbeddings({bool overwrite = false}) async {
    try {
      final collectionRef = firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('help_articles');

      final querySnapshot = await collectionRef.get();
      print('Found ${querySnapshot.size} articles. Processing...');

      for (var doc in querySnapshot.docs) {
        final docData = doc.data() as Map<String, dynamic>;

        final alreadyHasEmbedding = docData['embedding'] != null;
        if (alreadyHasEmbedding && !overwrite) {
          // Skip this doc to avoid regenerating
          print('Skipping ${doc.id}, already has embedding.');
          continue;
        }

        // Combine fields
        final title = docData['title'] ?? '';
        final description = docData['description'] ?? '';
        final content = docData['content'] ?? [];
        final combinedText =
            '$title\n\n$description\n\n${extractPlainTextFromContent(content)}';

        // Generate embedding
        final embedding = await generateEmbedding(combinedText);
        if (embedding.isEmpty) {
          print('❌ Failed to generate embedding for ${doc.id}. Skipping...');
          continue;
        }

        // Update doc with embedding
        await doc.reference.update({'embedding': embedding});
        print('✅ Embedded doc ${doc.id}');
      }

      print('✅ Done embedding all articles!');
    } catch (e) {
      print('❌ Error in generateAndStoreAllEmbeddings: $e');
    }
  }
}

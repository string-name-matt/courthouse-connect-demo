import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';

/// A simple service for AI-based help article search
class AiHelpArticleSearchService {
  final Dio _dio = Dio();
  final String openAiApiKey;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  AiHelpArticleSearchService({required this.openAiApiKey});

  /// Given a [query], returns a list of { docId, score, title, description }
  /// for the top matching articles based on cosine similarity.
  Future<List<Map<String, dynamic>>> searchArticles(String query) async {
    // 1) Compute embedding for the user's query
    final queryEmbedding = await _computeQueryEmbedding(query);
    if (queryEmbedding.isEmpty) {
      print('❌ Could not compute query embedding');
      return [];
    }

    // 2) Fetch all articles with embeddings
    final articlesSnapshot = await firestore
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('help_articles')
        .get();

    List<Map<String, dynamic>> scoredResults = [];

    // 3) For each article, compute similarity
    for (var doc in articlesSnapshot.docs) {
      final data = doc.data();
      final embedding = data['embedding'];
      if (embedding == null) {
        // skip articles with no embedding
        continue;
      }

      // Convert Firestore array (List<dynamic>) to List<double>
      final embeddingList = embedding.map<double>((e) => e as double).toList();
      final score = _cosineSimilarity(queryEmbedding, embeddingList);

      // We'll store info needed for your UI (id, title, description, score)
      scoredResults.add({
        'docId': doc.id,
        'title': data['title'] ?? '',
        'description': data['description'] ?? '',
        'score': score,
      });
    }

    // 4) Sort results by descending score
    scoredResults.sort(
      (a, b) => (b['score'] as double).compareTo(a['score'] as double),
    );

    // 5) Apply adaptive relevance filtering
    final relevantResults = _filterByRelevance(scoredResults);

    // (Optional) Print them out for debugging
    print('🔎 Query: "$query"');
    print('📊 Found ${relevantResults.length} relevant results');
    for (var r in relevantResults) {
      print('Doc: ${r['docId']} | Score: ${r['score']?.toStringAsFixed(3)} | Title: ${r['title']}');
    }

    return relevantResults;
  }

  /// Filters search results using relative scoring from top result
  /// Only returns results that are truly similar to the best match
  List<Map<String, dynamic>> _filterByRelevance(List<Map<String, dynamic>> sortedResults) {
    if (sortedResults.isEmpty) return [];

    final topScore = sortedResults.first['score'] as double;
    
    // High minimum threshold - if top result isn't good, return nothing or just top
    const minimumViableScore = 0.8;
    
    if (topScore < minimumViableScore) {
      // Low confidence - only return top result if it's decent
      return topScore >= 0.6 ? [sortedResults.first] : [];
    }
    
    // High confidence top result - use very strict relative scoring
    final results = <Map<String, dynamic>>[sortedResults.first];
    
    // Only include additional results if they're within 5% of top score
    const relativeThreshold = 0.95; // Must be 95% of top score
    final scoreThreshold = topScore * relativeThreshold;
    
    for (int i = 1; i < sortedResults.length && results.length < 3; i++) {
      final currentScore = sortedResults[i]['score'] as double;
      
      // Must be very close to top score AND above minimum threshold
      if (currentScore >= scoreThreshold && currentScore >= minimumViableScore) {
        results.add(sortedResults[i]);
      } else {
        // First significant drop-off, stop here
        break;
      }
    }
    
    return results;
  }

  /// Private helper to compute query embedding
  Future<List<double>> _computeQueryEmbedding(String query) async {
    try {
      final response = await _dio.post(
        'https://api.openai.com/v1/embeddings',
        options: Options(headers: {
          'Authorization': 'Bearer $openAiApiKey',
        }),
        data: {
          'input': query,
          'model': 'text-embedding-ada-002',
        },
      );

      return List<double>.from(
        response.data['data'][0]['embedding'] as List<dynamic>,
      );
    } catch (e) {
      print('❌ Error computing query embedding: $e');
      return [];
    }
  }

  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) {
      return 0.0;
    }
    double dotProduct = 0;
    double normA = 0;
    double normB = 0;

    for (int i = 0; i < a.length; i++) {
      dotProduct += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }

    if (normA == 0 || normB == 0) {
      return 0.0;
    }
    return dotProduct / (sqrt(normA) * sqrt(normB));
  }
}

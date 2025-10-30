// lib/features/chat/services/chatbot_service.dart

import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../../courtneys_corner/services/article_embedding_service.dart';

// REVISED for more robust matching
bool isWorkRelatedQuery(String input) {
  final keywords = [
    'membership',
    'employee',
    'policy',
    'benefit',
    'vacation',
    'sick',
    'schedule',
    'payroll',
    'gym',
    'access',
    'supervisor',
    'manager',
    'courthouse',
    'club',
    'training',
    'procedure',
    'incident',
    'maintenance',
    'hours',
    'location',
    'class',
    'fitness',
    'wellness',
    'onboarding',
    'hr',
    'it',
    'equipment',
    'cleanliness',
    'safety',
    'protocol',
    'event',
    'promotion',
    'announcement',
    'monday motivation',
    'monday',
    'motivation',
    'week',
    'weeks',
    'weekly',
    'update',
    'news',
    'article',
    'information',
    'help',
    'question',
    'how',
    'what',
    'when',
    'where',
    'why',
    'who',
    'camp',
    'summer',
    'training',
    'ems',
    'sticker',
    'coffebar',
    'special',
    'master class',
    'p30',
    'about'
  ];
  final normalized = input.toLowerCase();
  return keywords.any((keyword) => normalized.contains(keyword));
}

// REVISED for more robust matching
bool isMondayMotivationQuery(String input) {
  final normalized = input.toLowerCase();
  final hasMotivation = normalized.contains('motivation');
  final hasMonday = normalized.contains('monday');
  // Triggers if the query contains both "motivation" and "monday" OR the specific phrase "monday motivation".
  return (hasMotivation && hasMonday) ||
      normalized.contains('monday motivation');
}

class ChatbotService {
  final Dio _dio = Dio();
  final String apiKey = dotenv.get('OPENAI_API_KEY');
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Helper function to extract links from rich text content
  String _extractAndFormatLinks(dynamic content) {
    if (content == null) return '';

    List<dynamic> contentList;
    if (content is String && content.startsWith('[')) {
      try {
        contentList = jsonDecode(content);
      } catch (e) {
        return '';
      }
    } else if (content is List) {
      contentList = content;
    } else {
      return '';
    }

    final List<String> links = [];
    for (var item in contentList) {
      if (item is Map &&
          item.containsKey('attributes') &&
          item['attributes'] is Map &&
          item['attributes'].containsKey('link')) {
        final linkText = item['insert'] ?? 'link';
        final linkUrl = item['attributes']['link'];
        // This new format is easier for the AI to parse in a sentence.
        links.add("[Link for '$linkText': $linkUrl]");
      }
    }

    if (links.isNotEmpty) {
      return "IMPORTANT LINKS FROM ARTICLE: ${links.join(" ")}";
    }
    return '';
  }

  Future<List<Map<String, dynamic>>> getRelevantArticles(
      String userPrompt) async {
    final embedding = await _computeEmbedding(userPrompt);
    if (embedding.isEmpty) return [];

    final snapshot = await _firestore
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('help_articles')
        .get();

    final now = DateTime.now();

    final articles = snapshot.docs
        .map((doc) {
          try {
            final data = doc.data();

            // 👇 Skip expired articles
            final exp = data['expirationDate'];
            if (exp is Timestamp && exp.toDate().isBefore(now)) {
              return null;
            }

            final embed = List<double>.from(data['embedding'] ?? []);
            if (embed.isEmpty) return null;

            final title = data['title'] ?? '';
            final description = data['description'] ?? '';
            final plain = ArticleEmbeddingService.extractPlainTextFromContent(
                data['content'] ?? []);

            final extractedLinks = _extractAndFormatLinks(data['content']);
            final excerpt = '$title\n$description\n$plain\n\n$extractedLinks';

            return {
              'title': title,
              'excerpt': excerpt,
              'score': _cosineSimilarity(embedding, embed),
              'sourceLink': data['sourceLink'] as String?,
            };
          } catch (_) {
            return null;
          }
        })
        .whereType<Map<String, dynamic>>() // keep only valid maps
        .toList();

    articles
        .sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));

    return articles
        .take(5)
        .map((a) => {
              'title': a['title'],
              'excerpt': a['excerpt'],
              'sourceLink': a['sourceLink'],
            })
        .toList();
  }

  Future<List<Map<String, dynamic>>> getKnownClasses() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('classes')
        .get();

    return snapshot.docs
        .map((doc) {
          final data = doc.data();
          final name = data['name']?.toString();
          if (name == null || name.isEmpty) return null;

          final aliases = List<String>.from(data['aliases'] ?? []);
          return {
            'name': name,
            'description': data['description'],
            'aliases': aliases.map((a) => a.toLowerCase()).toList(),
          };
        })
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  Future<List<Map<String, Object?>>> getRelevantClubArticles(
      String userPrompt) async {
    final isMondayAsk = isMondayMotivationQuery(userPrompt);

    // --- HIGH-ACCURACY MONDAY MOTIVATION FETCH ---
    if (isMondayAsk) {
      final mondayQuerySnapshot = await _firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('articles')
          .where('category', isEqualTo: 'monday_motivation')
          .orderBy('startDateTime', descending: true)
          .limit(1)
          .get();

      if (mondayQuerySnapshot.docs.isNotEmpty) {
        final articleDoc = mondayQuerySnapshot.docs.first;
        final data = articleDoc.data();
        final title = data['title'] as String? ?? '';
        final desc = data['description'] as String? ?? '';
        final plain = ArticleEmbeddingService.extractPlainTextFromContent(
            data['content'] ?? []);

        // CHANGED HERE: Added link extraction for Monday Motivation articles
        final extractedLinks = _extractAndFormatLinks(data['content']);
        final excerpt = '$title\n$desc\n$plain\n\n$extractedLinks';

        final start = (data['startDateTime'] as Timestamp).toDate();
        final sourceLink = data['sourceLink'] as String?;

        print("Debug: Found the most recent Monday Motivation article: $title");

        return [
          {
            'title': title,
            'excerpt': excerpt,
            'date': start.toIso8601String(),
            'type': 'monday_motivation',
            'articleId': articleDoc.id,
            'thumbnailUrl': data['thumbnailUrl'] as String? ?? '',
            'sourceLink': sourceLink,
          }
        ];
      } else {
        print(
            "Debug: No 'monday_motivation' category articles found in the database.");
        return [];
      }
    }

    // --- GENERAL-PURPOSE ARTICLE FETCH ---
    final now = DateTime.now();
    final querySnapshot = await _firestore
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('articles')
        // .where('isArchived', isEqualTo: false) // User commented this out
        .where('startDateTime',
            isGreaterThanOrEqualTo:
                Timestamp.fromDate(now.subtract(const Duration(days: 30))))
        .orderBy('startDateTime', descending: true)
        .get();

    final docs = querySnapshot.docs.map((doc) {
      final data = doc.data();
      final title = data['title'] ?? '';
      final desc = data['description'] ?? '';
      final plain = ArticleEmbeddingService.extractPlainTextFromContent(
          data['content'] ?? []);

      // CHANGED HERE: Added link extraction for general club articles
      final extractedLinks = _extractAndFormatLinks(data['content']);
      final excerpt = '$title\n$desc\n$plain\n\n$extractedLinks';

      final start = (data['startDateTime'] as Timestamp).toDate();
      final embed = List<double>.from(data['embedding'] ?? []);
      final sourceLink = data['sourceLink'] as String?;
      return _Article(title, excerpt, start, embed, sourceLink);
    }).toList();

    final userEmbed = await _computeEmbedding(userPrompt);
    if (userEmbed.isEmpty) return [];

    final scored = docs.map((a) {
      double score = a.embedding.isNotEmpty
          ? _cosineSimilarity(userEmbed, a.embedding)
          : 0;
      return {
        'title': a.title,
        'excerpt': a.excerpt,
        'score': score,
        'sourceLink': a.sourceLink,
      };
    }).toList();

    scored
        .sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));

    return scored
        .take(3)
        .map((a) => {
              'title': a['title'],
              'excerpt': a['excerpt'],
              'sourceLink': a['sourceLink']
            })
        .toList();
  }

  // --- The rest of the functions (findEmployeeInfo, getChatbotResponse, etc.) are unchanged ---

  Future<Map<String, String>?> findEmployeeInfo(String userPrompt) async {
    final snapshot = await _firestore
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('authorized_users')
        .get();

    final norm = userPrompt.toLowerCase();
    for (var doc in snapshot.docs) {
      final d = doc.data();
      final first = (d['firstName'] ?? '').toString();
      final last = (d['lastName'] ?? '').toString();
      final full = '$first $last'.trim();
      if (full.isNotEmpty && norm.contains(full.toLowerCase())) {
        return {'name': full, 'jobTitle': d['jobTitle'] ?? ''};
      }
    }
    return null;
  }

  Future<String> getChatbotResponse(String prompt) async {
    try {
      final response = await _dio.post(
        'https://api.openai.com/v1/chat/completions',
        options: Options(headers: {
          'Authorization': 'Bearer $apiKey',
        }),
        data: {
          'model': 'gpt-4o-mini-2024-07-18',
          'messages': [
            {'role': 'user', 'content': prompt},
          ],
          'max_tokens': 300,
          'temperature': 0.6,
        },
      );

      return response.data['choices'][0]['message']['content'].trim();
    } catch (e) {
      print('Error in getChatbotResponse: $e');
      return 'Oops! Something went wrong. Please try again.';
    }
  }

  Future<List<double>> _computeEmbedding(String text) async {
    try {
      final res = await _dio.post(
        'https://api.openai.com/v1/embeddings',
        options: Options(headers: {'Authorization': 'Bearer $apiKey'}),
        data: {'input': text, 'model': 'text-embedding-ada-002'},
      );
      return List<double>.from(res.data['data'][0]['embedding']);
    } catch (_) {
      return [];
    }
  }

  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0;
    double dot = 0, normA = 0, normB = 0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    return normA > 0 && normB > 0 ? dot / (sqrt(normA) * sqrt(normB)) : 0;
  }
}

class _Article {
  final String title;
  final String excerpt;
  final DateTime start;
  final List<double> embedding;
  final String? sourceLink;

  _Article(
      this.title, this.excerpt, this.start, this.embedding, this.sourceLink);
}

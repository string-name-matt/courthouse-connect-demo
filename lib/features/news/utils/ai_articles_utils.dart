import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AiArticleGenerator {
  static final Dio _dio = Dio();

  static Future<(String title, String description)> generate({
    required String club,
    required String room,
    required String issue,
  }) async {
    final prompt = '''
You're a helpful assistant creating club news articles for a fitness center.

Based on the following request:
Club: $club
Room: $room
Issue: $issue

Generate:
1. A clear, professional title for an internal news post (max 10 words).
2. A short paragraph (2–3 sentences) that explains the issue to staff.
''';

    try {
      final apiKey = dotenv.env['OPENAI_API_KEY'];
      final response = await _dio.post(
        'https://api.openai.com/v1/chat/completions',
        options: Options(headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        }),
        data: {
          'model': 'gpt-3.5-turbo',
          'messages': [
            {'role': 'user', 'content': prompt}
          ],
          'temperature': 0.7,
        },
      );

      final content =
          response.data['choices'][0]['message']['content'] as String;
      final lines = content.trim().split('\n');

      final title = lines
          .firstWhere(
            (l) => l.toLowerCase().contains('title:'),
            orElse: () => lines.first,
          )
          .replaceFirst(RegExp(r'Title:\s*', caseSensitive: false), '')
          .trim();

      final description = lines
          .skipWhile((l) => !l.toLowerCase().contains('description:'))
          .skip(1)
          .join('\n')
          .trim();

      return (title, description);
    } catch (e) {
      if (kDebugMode) print('❌ AI Generation Failed: $e');
      return (
        'Maintenance Notice – $room',
        'An issue has been reported in the $room at $club. Further updates will follow.'
      );
    }
  }
}

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AiMaintenanceFormatter {
  static final Dio _dio = Dio();

  static Future<String> generateSummary(String prompt) async {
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

      return content.trim();
    } catch (e) {
      if (kDebugMode) print('❌ AI Summary Generation Failed: $e');
      return 'Issue reported in $prompt — awaiting maintenance review.';
    }
  }
}

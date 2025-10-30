import 'package:dio/dio.dart';

class AiArticleGeneratorService {
  final Dio _dio = Dio();
  final String openAiApiKey;

  AiArticleGeneratorService({required this.openAiApiKey});

  /// Generates a suggested article title and description using OpenAI
  Future<Map<String, String>> generateTitleAndDescription({
    required String club,
    required String room,
    required String issue,
  }) async {
    final prompt = '''
You are Courtney, a helpful assistant for a health club team. A maintenance request has been submitted for the following area:

Club: $club  
Room: $room  
Issue: $issue

Please generate:
- A short, clear **title** suitable for a staff-facing article (NO quotation marks)
- A brief **description** that sounds like it was written by a club director for internal communication

Style:
- Keep it direct, clear, and informative
- Do not repeat the club name (staff already know which location they are viewing)
- Speak in a way that matches how a club director would write an update for staff
- Do not add filler phrases like "Thank you for your understanding" unless contextually needed
- Do not mention that "members have been notified" unless that’s clearly in the request

Output Format:
Title: [Generated Title]  
Description: [Generated Description]
''';

    try {
      final response = await _dio.post(
        'https://api.openai.com/v1/completions',
        options: Options(headers: {
          'Authorization': 'Bearer $openAiApiKey',
        }),
        data: {
          'model': 'text-davinci-003',
          'prompt': prompt,
          'max_tokens': 200,
          'temperature': 0.7,
        },
      );

      final rawText = response.data['choices'][0]['text'] as String;

      // Simple parsing
      final titleMatch = RegExp(r'Title:\s*(.*)').firstMatch(rawText);
      final descMatch =
          RegExp(r'Description:\s*(.*)', dotAll: true).firstMatch(rawText);

      return {
        'title': titleMatch?.group(1)?.trim() ?? '',
        'description': descMatch?.group(1)?.trim() ?? '',
      };
    } catch (e) {
      print('❌ Error generating article content: $e');
      return {'title': '', 'description': ''};
    }
  }
}

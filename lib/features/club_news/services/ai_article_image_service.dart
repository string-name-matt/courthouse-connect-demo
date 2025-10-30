import 'package:dio/dio.dart';

class AiArticleImageService {
  final Dio _dio = Dio();
  final String apiKey;

  AiArticleImageService({required this.apiKey});

  /// Generates an image URL from OpenAI using the given article title and description
  Future<String?> generateImage({
    required String title,
    required String description,
  }) async {
    try {
      final prompt =
          'Create a professional, clean digital image to represent the following internal club maintenance article. '
          'It should be friendly, relevant to the issue, and clear for staff. '
          'Avoid abstract art. Avoid text in the image. '
          'Focus on illustrating what’s visually broken or being maintained.\n\n'
          'Title: $title\n'
          'Description: $description';

      final response = await _dio.post(
        'https://api.openai.com/v1/images/generations',
        options: Options(headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        }),
        data: {
          'model': 'dall-e-3',
          'prompt': prompt,
          'n': 1,
          'size': '1024x1024',
        },
      );

      final imageUrl = response.data['data'][0]['url'] as String?;
      return imageUrl;
    } catch (e) {
      print('❌ Error generating image: $e');
      return null;
    }
  }
}

import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:uuid/uuid.dart';

class AiArticleImageService {
  final Dio _dio = Dio();
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final FirebaseStorage storage = FirebaseStorage.instance;
  final String openAiApiKey = dotenv.get('OPENAI_API_KEY');

  /// Generates an image from a prompt, uploads it, and returns the download URL.
  Future<String?> generateAndStoreImage({
    required String prompt,
    required String club,
    required String topic,
  }) async {
    try {
      final dalleResponse = await _dio.post(
        'https://api.openai.com/v1/images/generations',
        options: Options(headers: {
          'Authorization': 'Bearer $openAiApiKey',
          'Content-Type': 'application/json',
        }),
        data: {
          'model': 'dall-e-3',
          'prompt': prompt,
          'n': 1,
          'size': '1024x1024',
        },
      );

      final imageUrl = dalleResponse.data['data'][0]['url'];
      final imageBytes = await _dio.get<Uint8List>(
        imageUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      final id = const Uuid().v4();
      final filePath = 'generated_article_images/$id.png';

      final uploadTask = await storage.ref(filePath).putData(imageBytes.data!);
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      // Store metadata for reuse
      await firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('generated_article_images')
          .doc(id)
          .set({
        'id': id,
        'prompt': prompt,
        'club': club,
        'topic': topic,
        'imageUrl': downloadUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return downloadUrl;
    } catch (e) {
      print('❌ Failed to generate or store image: $e');
      return null;
    }
  }
}

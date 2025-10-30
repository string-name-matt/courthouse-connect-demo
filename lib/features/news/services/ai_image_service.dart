import 'dart:convert';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_storage/firebase_storage.dart';

class AiImageService {
  final FirebaseFirestore firestore;

  AiImageService({FirebaseFirestore? firestoreInstance})
      : firestore = firestoreInstance ?? FirebaseFirestore.instance;

  /// Check if we already generated an image for a similar request.
  Future<String?> findReusableImage({
    required String club,
    required String room,
    required String issue,
  }) async {
    final query = firestore
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('generated_article_images')
        .where('club', isEqualTo: club)
        .where('room', isEqualTo: room);

    final snapshot = await query.get();
    for (var doc in snapshot.docs) {
      final data = doc.data();
      final keywords = (data['keywords'] ?? []) as List<dynamic>;
      if (keywords.any(
          (k) => issue.toLowerCase().contains(k.toString().toLowerCase()))) {
        return data['imageUrl'] as String?;
      }
    }
    return null;
  }

  /// Generate a new image using OpenAI and store it.
  Future<String?> generateAndStoreImage({
    required String apiKey,
    required String club,
    required String room,
    required String issue,
    VoidCallback? onProgress, // ✅ show flushbar
    VoidCallback? onDone, // ✅ update flushbar on finish
  }) async {
    onProgress?.call(); // ✅ Immediately show "Generating..." flushbar

    final prompt =
        "A realistic image of a maintenance issue in the $room at a gym. Problem: $issue. Make it clean and minimalistic.";

    try {
      final response = await Dio().post(
        'https://api.openai.com/v1/images/generations',
        options: Options(headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        }),
        data: {
          'prompt': prompt,
          'n': 1,
          'size': '512x512',
          'response_format': 'b64_json',
        },
      );

      final base64Image = response.data['data'][0]['b64_json'];
      final imageBytes = base64Decode(base64Image);

      final fileName =
          'article_images/${DateTime.now().millisecondsSinceEpoch}.png';
      final ref = FirebaseStorage.instance.ref().child(fileName);
      await ref.putData(imageBytes, SettableMetadata(contentType: 'image/png'));
      final imageUrl = await ref.getDownloadURL();

      await firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('generated_article_images')
          .add({
        'imageUrl': imageUrl,
        'timestamp': FieldValue.serverTimestamp(),
        'club': club,
        'room': room,
        'keywords': issue
            .toLowerCase()
            .split(RegExp(r'[ ,.!?]+'))
            .where((word) => word.length > 2)
            .toList(),
      });

      onDone?.call(); // ✅ Trigger when complete
      return imageUrl;
    } catch (e) {
      print('❌ Failed to generate or upload image: $e');
      return null;
    }
  }
}

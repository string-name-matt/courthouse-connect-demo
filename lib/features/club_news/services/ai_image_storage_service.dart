import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class AiImageStorageService {
  static Future<String> uploadAndSaveImage({
    required Uint8List imageBytes,
    required String prompt,
    required String generatedBy, // e.g. user email or 'courtney'
    required String club,
    required String room,
    required String issue,
  }) async {
    final id = const Uuid().v4();

    final storagePath = 'ai_generated_images/$id.jpg';
    final ref = FirebaseStorage.instance.ref().child(storagePath);

    // Upload image
    await ref.putData(imageBytes, SettableMetadata(contentType: 'image/jpeg'));

    final imageUrl = await ref.getDownloadURL();

    // Save metadata to Firestore
    await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('ai_article_images')
        .doc(id)
        .set({
      'id': id,
      'url': imageUrl,
      'prompt': prompt,
      'generatedBy': generatedBy,
      'club': club,
      'room': room,
      'issue': issue,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return imageUrl;
  }
}

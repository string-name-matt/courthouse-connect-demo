import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class GeneratedImageService {
  static final _storage = FirebaseStorage.instance;
  static final _firestore = FirebaseFirestore.instance;
  static const _uuid = Uuid();

  /// Uploads the image to storage and saves metadata in Firestore
  static Future<String> uploadAndSave({
    required Uint8List imageBytes,
    required String prompt,
    required String club,
    required String room,
    required String issue,
  }) async {
    final id = _uuid.v4();
    final path = 'generated_images/$id.png';

    // 1. Upload to Storage
    final ref = _storage.ref().child(path);
    await ref.putData(imageBytes);

    final downloadUrl = await ref.getDownloadURL();

    // 2. Save metadata in Firestore
    await _firestore
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('generated_images')
        .doc(id)
        .set({
      'id': id,
      'url': downloadUrl,
      'prompt': prompt,
      'club': club,
      'room': room,
      'issue': issue,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return downloadUrl;
  }
}

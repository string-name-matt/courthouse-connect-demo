import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class MediaLibraryImage {
  final String id;
  final String name;
  final String url;
  final DateTime uploadDate;
  final String uploadedBy;
  final int sizeBytes;

  MediaLibraryImage({
    required this.id,
    required this.name,
    required this.url,
    required this.uploadDate,
    required this.uploadedBy,
    required this.sizeBytes,
  });

  factory MediaLibraryImage.fromJson(Map<String, dynamic> json) {
    return MediaLibraryImage(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      url: json['url'] ?? '',
      uploadDate: (json['uploadDate'] as Timestamp).toDate(),
      uploadedBy: json['uploadedBy'] ?? '',
      sizeBytes: json['sizeBytes'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'uploadDate': Timestamp.fromDate(uploadDate),
      'uploadedBy': uploadedBy,
      'sizeBytes': sizeBytes,
    };
  }
}

class MediaLibraryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  static const String _businessId = 'courthouse_club_fitness';
  static const String _collection = 'mediaLibrary';

  CollectionReference get _mediaCollection => _firestore
      .collection('businesses')
      .doc(_businessId)
      .collection(_collection);

  /// Upload image to media library
  Future<MediaLibraryImage> uploadImage({
    required Uint8List imageData,
    required String fileName,
    required String uploadedBy,
  }) async {
    try {
      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final extension = fileName.split('.').last.toLowerCase();
      final uniqueFileName = 'media_library_${timestamp}.$extension';
      
      // Upload to Firebase Storage
      final storageRef = _storage.ref()
          .child('media_library')
          .child(uniqueFileName);
      
      await storageRef.putData(
        imageData,
        SettableMetadata(contentType: 'image/$extension'),
      );
      
      final downloadUrl = await storageRef.getDownloadURL();
      
      // Create media library document
      final docRef = _mediaCollection.doc();
      final mediaImage = MediaLibraryImage(
        id: docRef.id,
        name: fileName,
        url: downloadUrl,
        uploadDate: DateTime.now(),
        uploadedBy: uploadedBy,
        sizeBytes: imageData.length,
      );
      
      await docRef.set(mediaImage.toJson());
      
      return mediaImage;
    } catch (e) {
      if (kDebugMode) print('Error uploading image to media library: $e');
      rethrow;
    }
  }

  /// Get all media library images
  Stream<List<MediaLibraryImage>> getMediaLibraryImages() {
    return _mediaCollection
        .orderBy('uploadDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MediaLibraryImage.fromJson({
                  'id': doc.id,
                  ...doc.data() as Map<String, dynamic>,
                }))
            .toList());
  }

  /// Get media library images as future (for one-time fetch)
  Future<List<MediaLibraryImage>> getMediaLibraryImagesFuture() async {
    try {
      final snapshot = await _mediaCollection
          .orderBy('uploadDate', descending: true)
          .get();
      
      return snapshot.docs
          .map((doc) => MediaLibraryImage.fromJson({
                'id': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();
    } catch (e) {
      if (kDebugMode) print('Error fetching media library images: $e');
      return [];
    }
  }

  /// Rename image in media library
  Future<MediaLibraryImage> renameImage(MediaLibraryImage image, String newName) async {
    try {
      final updatedImage = MediaLibraryImage(
        id: image.id,
        name: newName,
        url: image.url,
        uploadDate: image.uploadDate,
        uploadedBy: image.uploadedBy,
        sizeBytes: image.sizeBytes,
      );
      
      await _mediaCollection.doc(image.id).update({'name': newName});
      
      return updatedImage;
    } catch (e) {
      if (kDebugMode) print('Error renaming image in media library: $e');
      rethrow;
    }
  }

  /// Delete image from media library
  Future<void> deleteImage(MediaLibraryImage image) async {
    try {
      // Delete from Firestore
      await _mediaCollection.doc(image.id).delete();
      
      // Delete from Firebase Storage
      try {
        final ref = _storage.refFromURL(image.url);
        await ref.delete();
      } catch (storageError) {
        if (kDebugMode) print('Error deleting from storage: $storageError');
        // Continue even if storage deletion fails
      }
    } catch (e) {
      if (kDebugMode) print('Error deleting image from media library: $e');
      rethrow;
    }
  }

  /// Get both article images and media library images combined
  Future<List<String>> getAllAvailableImages() async {
    try {
      // Get article images
      final articlesSnapshot = await _firestore
          .collection('businesses')
          .doc(_businessId)
          .collection('articles')
          .where('imageUrl', isNotEqualTo: '')
          .orderBy('date', descending: true)
          .limit(50)
          .get();

      final Set<String> articleImages = {};
      for (var doc in articlesSnapshot.docs) {
        final imageUrl = doc.data()['imageUrl'] as String?;
        if (imageUrl != null &&
            imageUrl.isNotEmpty &&
            !imageUrl.contains('ch_logo_main.png') &&
            imageUrl.startsWith('http')) {
          articleImages.add(imageUrl);
        }
      }

      // Get media library images
      final mediaLibraryImages = await getMediaLibraryImagesFuture();
      final mediaUrls = mediaLibraryImages.map((img) => img.url).toList();

      // Combine and deduplicate
      final allImages = <String>[];
      allImages.addAll(mediaUrls); // Media library first (more recent)
      allImages.addAll(articleImages.where((url) => !allImages.contains(url)));

      return allImages;
    } catch (e) {
      if (kDebugMode) print('Error getting all available images: $e');
      return [];
    }
  }
}
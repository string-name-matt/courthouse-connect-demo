import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../../../models/user_model.dart';
import '../models/article_model.dart';
import '../providers/article_provider.dart';

/// Riverpod provider to fetch job titles
final jobTitlesProvider = FutureProvider<List<String>>((ref) async {
  try {
    final snapshot = await FirebaseFirestore.instance.collection('users').get();
    final users =
        snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();

    final jobTitles = <String>['All'] +
        users
            .map((user) => user.jobTitle)
            .where((jobTitle) => jobTitle.isNotEmpty)
            .toSet()
            .toList();

    return jobTitles;
  } catch (e) {
    print("Error fetching job titles: $e");
    return ['All']; // Return default "All" in case of an error
  }
});

/// Helper function to pick media (image/video).
Future<Uint8List?> pickMedia() async {
  final result =
      await FilePicker.platform.pickFiles(type: FileType.media, withData: true);
  return result?.files.single.bytes;
}

/// Helper function to pick a thumbnail (image for video).
Future<Uint8List?> pickThumbnail() async {
  final result =
      await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
  return result?.files.single.bytes;
}

/// Helper function to delete an article (media will remain in storage for reuse).
Future<void> deleteArticle(
    BuildContext context, WidgetRef ref, Article article) async {
  final bool? confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Delete Article?'),
      content: const Text(
        'This will permanently remove the article from the database. '
        'Associated media will remain in storage for reuse. Continue?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Delete', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );

  if (confirm == true) {
    try {
      // Delete article from Firestore (media remains in storage)
      final articleRepo = ref.read(articleRepositoryProvider);
      await articleRepo.deleteArticle(article.id);

      // ✅ Force refresh of the expired articles provider so UI updates
      ref.invalidate(expiredArticlesProvider);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Article deleted successfully!')),
      );
    } catch (e) {
      debugPrint('Error deleting article: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting article: $e')),
      );
    }
  }
}


/// Helper function to upload media (image/video) to Firebase.
Future<String?> uploadMediaToFirebase(Uint8List mediaData) async {
  try {
    final storageRef = FirebaseStorage.instance.ref();
    final fileId = const Uuid().v4();
    final fileRef = storageRef.child('article_media/$fileId');
    await fileRef.putData(mediaData);
    return await fileRef.getDownloadURL();
  } catch (e) {
    print("Error uploading media: $e");
    return null;
  }
}

/// Helper function to upload thumbnail to Firebase.
Future<String?> uploadThumbnailToFirebase(Uint8List thumbnailData) async {
  try {
    final storageRef = FirebaseStorage.instance.ref();
    final fileId = const Uuid().v4();
    final thumbRef = storageRef.child('article_thumbnails/$fileId.jpg');
    await thumbRef.putData(thumbnailData);
    return await thumbRef.getDownloadURL();
  } catch (e) {
    print("Error uploading thumbnail: $e");
    return null;
  }
}

/// Helper function to pick a date and time for scheduling.
Future<DateTime?> pickDateTime(BuildContext context) async {
  final pickedDate = await showDatePicker(
    context: context,
    initialDate: DateTime.now(),
    firstDate: DateTime.now(),
    lastDate: DateTime.now().add(const Duration(days: 365)),
  );

  if (pickedDate != null) {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (pickedTime != null) {
      return DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    }
  }
  return null;
}

import 'dart:io';

import 'package:ch_connect/features/authentication/providers/user_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Function to add a new program
Future<void> addProgram(
  WidgetRef ref,
  BuildContext context,
  String name,
  String description,
  String? imageUrl,
  List<String> features,
) async {
  try {
    final userAsyncValue = await ref.watch(userDataProvider.future);
    final businessId = userAsyncValue?.businessId;

    await FirebaseFirestore.instance
        .collection('businesses')
        .doc(businessId)
        .collection('programs')
        .add({
      'name': name,
      'description': description,
      'imageUrl': imageUrl ?? '',
      'features': features,
      'createdAt': DateTime.now(),
      'updatedAt': DateTime.now(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Program added successfully')),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed to add program: $e')),
    );
  }
}

Future<void> deleteProgram(
  WidgetRef ref,
  BuildContext context,
  String programId,
  String? imageUrl,
) async {
  try {
    final userAsyncValue = await ref.watch(userDataProvider.future);
    final businessId = userAsyncValue?.businessId;

    // Delete the program document
    await FirebaseFirestore.instance
        .collection('businesses')
        .doc(businessId)
        .collection('programs')
        .doc(programId)
        .delete();

    // Delete the associated image from Firebase Storage
    if (imageUrl != null && imageUrl.isNotEmpty) {
      try {
        final storageRef = FirebaseStorage.instance.refFromURL(imageUrl);
        await storageRef.delete();
      } catch (_) {
        // Handle storage deletion errors silently
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Program deleted successfully')),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed to delete program: $e')),
    );
  }
}

Future<void> archiveProgram(
  WidgetRef ref,
  BuildContext context,
  String programId,
  bool isArchived,
) async {
  try {
    final userAsyncValue = await ref.watch(userDataProvider.future);
    final businessId = userAsyncValue?.businessId;

    await FirebaseFirestore.instance
        .collection('businesses')
        .doc(businessId)
        .collection('programs')
        .doc(programId)
        .update({'isArchived': isArchived});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isArchived
            ? 'Program archived successfully'
            : 'Program unarchived successfully'),
      ),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed to update archive status: $e')),
    );
  }
}

/// Function to update an existing program
Future<void> updateProgram(
  WidgetRef ref,
  BuildContext context,
  String programId,
  String name,
  String description,
  String? imageUrl,
  List<String> features,
) async {
  try {
    final userAsyncValue = await ref.watch(userDataProvider.future);
    final businessId = userAsyncValue?.businessId;

    await FirebaseFirestore.instance
        .collection('businesses')
        .doc(businessId)
        .collection('programs')
        .doc(programId)
        .update({
      'name': name,
      'description': description,
      'imageUrl': imageUrl ?? '',
      'features': features,
      'updatedAt': DateTime.now(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Program updated successfully')),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed to update program: $e')),
    );
  }
}

/// Function to upload an image to Firebase Storage
Future<String?> uploadImage(File? imageFile, Uint8List? webImageBytes) async {
  if (imageFile != null || webImageBytes != null) {
    final storageRef = FirebaseStorage.instance
        .ref()
        .child('program_images/${DateTime.now().millisecondsSinceEpoch}');
    try {
      if (kIsWeb && webImageBytes != null) {
        // For web
        final uploadTask = await storageRef.putData(webImageBytes);
        return await uploadTask.ref.getDownloadURL();
      } else if (imageFile != null) {
        // For mobile and desktop
        final uploadTask = await storageRef.putFile(imageFile);
        return await uploadTask.ref.getDownloadURL();
      }
    } catch (e) {
      debugPrint('Failed to upload image: $e');
    }
  }
  return null; // Return null if no image is provided
}

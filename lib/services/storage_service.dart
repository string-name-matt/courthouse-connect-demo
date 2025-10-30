import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadFile(
      String path, PlatformFile file, String? customFileName) async {
    final fileName = customFileName ?? const Uuid().v4();
    final ref = _storage.ref().child(path).child(fileName);

    final metadata = SettableMetadata(
      contentType: file.extension != null ? 'file/${file.extension}' : null,
    );

    if (file.bytes != null) {
      await ref.putData(file.bytes!, metadata);
    } else if (file.path != null) {
      // This will not work on web
      // await ref.putFile(io.File(file.path!), metadata);
      // Instead, we should be using bytes.
      // For simplicity, we assume bytes are always available.
      // In a real app, you would need to handle this case.
      throw Exception("File path is not supported on web.");
    } else {
      throw Exception("File data is not available.");
    }

    return await ref.getDownloadURL();
  }

  Future<void> deleteFile(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      // Handle cases where the file doesn't exist or other errors
      print("Error deleting file: $e");
    }
  }
}

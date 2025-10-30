import 'package:googleapis/drive/v3.dart';
import 'package:http/http.dart' as http;

class GoogleDriveService {
  final DriveApi _drive;

  GoogleDriveService(http.Client client) : _drive = DriveApi(client);

  Future<String> createProjectFolder(
      String projectName, String sectionName) async {
    final folder = File()
      ..name = '$projectName - $sectionName'
      ..mimeType = 'application/vnd.google-apps.folder';
    final created = await _drive.files.create(folder);
    return created.id ?? '';
  }

  Future<void> shareFolder(String folderId, List<String> emails) async {
    for (final email in emails) {
      final perm = Permission()
        ..type = 'user'
        ..role = 'writer'
        ..emailAddress = email;
      await _drive.permissions
          .create(perm, folderId, sendNotificationEmail: false);
    }
  }

  Future<List<File>> listFiles(String folderId) async {
    final files = await _drive.files.list(
      q: "'$folderId' in parents and trashed = false",
      $fields: 'files(id, name, mimeType, webViewLink)',
    );
    return files.files ?? [];
  }
}

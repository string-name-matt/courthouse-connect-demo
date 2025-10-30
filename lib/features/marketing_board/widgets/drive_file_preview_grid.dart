import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:googleapis/drive/v3.dart' as drive;

import '../../../providers/drive_service_provider.dart';

class DriveFilePreviewGrid extends ConsumerStatefulWidget {
  final String? folderId;

  const DriveFilePreviewGrid({super.key, required this.folderId});

  @override
  ConsumerState<DriveFilePreviewGrid> createState() =>
      _DriveFilePreviewGridState();
}

class _DriveFilePreviewGridState extends ConsumerState<DriveFilePreviewGrid> {
  List<drive.File> files = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    if (widget.folderId == null) return;

    final driveService = ref.read(driveServiceProvider);
    final result = await driveService.listFiles(widget.folderId!);
    setState(() {
      files = result;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const CircularProgressIndicator();

    if (files.isEmpty) return const Text("No files yet.");

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: files.map((f) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insert_drive_file, size: 40),
            const SizedBox(height: 4),
            Text(
              f.name ?? 'Untitled',
              overflow: TextOverflow.ellipsis,
            ),
          ],
        );
      }).toList(),
    );
  }
}

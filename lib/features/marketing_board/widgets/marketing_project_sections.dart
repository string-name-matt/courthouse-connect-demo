import 'package:ch_connect/features/marketing_board/widgets/section_comment_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:googleapis/drive/v3.dart';

import '../../../services/google_auth_service.dart';
import '../models/marketing_project_model.dart';
import 'drive_file_preview_grid.dart';

class SectionContainer extends StatelessWidget {
  final String title;
  final Widget? child;
  final IconData icon;

  const SectionContainer({
    super.key,
    required this.title,
    required this.icon,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            if (child != null) ...[
              const SizedBox(height: 12),
              child!,
            ]
          ],
        ),
      ),
    );
  }
}

class CopySection extends ConsumerStatefulWidget {
  final MarketingProject project;
  final Map<String, String>? driveFolders;

  const CopySection({
    super.key,
    required this.project,
    this.driveFolders,
  });

  @override
  ConsumerState<CopySection> createState() => _CopySectionState();
}

class _CopySectionState extends ConsumerState<CopySection> {
  // bool _saving = false;
  bool _isDriveConnected = false;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _connectToDrive() async {
    try {
      final token = await GoogleAuthService.requestAccessToken();
      if (token != null) {
        final drive = DriveApi(GoogleAuthService.authClient(token));
        final about = await drive.about.get($fields: 'user');
        print('✅ Connected as: ${about.user?.emailAddress}');
        setState(() => _isDriveConnected = true);
      }
    } catch (e) {
      print('❌ Google Drive connect failed: $e');
      setState(() => _isDriveConnected = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SectionContainer(
      title: "Copy",
      icon: Icons.edit_note,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.comment),
                tooltip: "View Comments",
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => SectionCommentDrawer(
                      projectId: widget.project.id,
                      section: 'copy',
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!_isDriveConnected)
            ElevatedButton.icon(
              icon: const Icon(Icons.cloud, color: Colors.white),
              label: const Text("Connect Google Drive",
                  style: TextStyle(color: Colors.white)),
              onPressed: _connectToDrive,
            ),
          if (_isDriveConnected && widget.project.driveFolders != null)
            DriveFilePreviewGrid(
                folderId: widget.driveFolders?['copy'] ??
                    widget.project.driveFolders?['copy']),
        ],
      ),
    );
  }
}

class DesignSection extends StatelessWidget {
  const DesignSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionContainer(
      title: "Design",
      icon: Icons.design_services,
      child: Text("Design links and notes go here."),
    );
  }
}

class WebsiteSection extends StatelessWidget {
  const WebsiteSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionContainer(
      title: "Website",
      icon: Icons.web,
      child: Text("Website updates, banners, or copy go here."),
    );
  }
}

class SocialSection extends StatelessWidget {
  const SocialSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionContainer(
      title: "Social Media",
      icon: Icons.share,
      child: Text("Social media tasks, drafts, and scheduling."),
    );
  }
}

class AdsSection extends StatelessWidget {
  const AdsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionContainer(
      title: "Ads",
      icon: Icons.campaign,
      child: Text("Ad copy, targeting, and creatives."),
    );
  }
}

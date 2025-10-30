import 'package:ch_connect/features/marketing_board/widgets/marketing_project_sections.dart'
    as sections;
import 'package:ch_connect/features/marketing_board/widgets/marketing_project_sections.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/marketing_project_model.dart';
import '../services/marketing_project_service.dart';

class MarketingCardDialog extends StatefulWidget {
  final MarketingProject project;

  const MarketingCardDialog({super.key, required this.project});

  @override
  State<MarketingCardDialog> createState() => _MarketingCardDialogState();
}

class _MarketingCardDialogState extends State<MarketingCardDialog> {
  late String status;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    status = widget.project.status;
  }

  Future<void> startProject() async {
    setState(() => isSaving = true);
    await MarketingProjectService.updateProject(widget.project.id, {
      'status': 'in_progress',
    });

    for (final uid in widget.project.assignedTo) {
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': uid,
        'title': 'New Marketing Project Started',
        'message':
            'You’ve been added to the project "${widget.project.title}".',
        'timestamp': FieldValue.serverTimestamp(),
        'type': 'marketing_project_started',
        'projectId': widget.project.id,
      });
    }

    Navigator.pop(context);
  }

  Future<void> completeProject() async {
    setState(() => isSaving = true);
    await MarketingProjectService.updateProject(widget.project.id, {
      'status': 'completed',
    });

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final deadlineText = widget.project.deadline != null
        ? "Due: ${widget.project.deadline!.toDate().toLocal().toString().split(' ').first}"
        : "No deadline";

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.project.title,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: Colors.blueGrey.shade600,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // CONTENT
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // DEADLINE & FLAGS
                    Row(
                      children: [
                        Text(deadlineText),
                        const Spacer(),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (widget.project.requiresCopy)
                              const _Tag(
                                  label: "Requires Copy", color: Colors.orange),
                            if (widget.project.requiresDesign)
                              const _Tag(
                                  label: "Requires Design", color: Colors.blue),
                            if (widget.project.requiresPhoto)
                              const _Tag(
                                  label: "Requires Photo",
                                  color: Colors.purple),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // CHECKLIST
                    if (widget.project.checklist.isNotEmpty) ...[
                      const Text("Checklist",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      ...widget.project.checklist.map(
                        (item) => Row(
                          children: [
                            Icon(
                              item.done
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              color: item.done ? Colors.green : Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Text(item.label),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    const SizedBox(height: 24),
                    const Text("Project Sections",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),

                    ...widget.project.sections.map((section) {
                      switch (section) {
                        case 'copy':
                          return sections.CopySection(project: widget.project);
                        case 'design':
                          return const DesignSection();
                        case 'website':
                          return const WebsiteSection();
                        case 'social':
                          return const SocialSection();
                        case 'ads':
                          return const AdsSection();
                        default:
                          return const SizedBox();
                      }
                    }).toList(),

                    // activity (placeholder)
                    const Text("Activity",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    const Text("No activity yet"),
                  ],
                ),
              ),
            ),

            // FOOTER
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (status == 'upcoming')
                    ElevatedButton.icon(
                      icon: isSaving
                          ? const SizedBox
                              .shrink() // Hide icon when saving, or show a different one
                          : const Icon(Icons.play_arrow, color: Colors.white),
                      // Play icon
                      label: isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors
                                    .white), // Ensure progress indicator is visible
                              ),
                            )
                          : const Text(
                              'Start Project',
                              style: TextStyle(color: Colors.white),
                            ),
                      onPressed: isSaving ? null : startProject,
                      style: ElevatedButton.styleFrom(
                          // Optional: If you want to ensure the button's color comes from the theme
                          // or set a specific color. By default, it uses the theme's primary color.
                          // backgroundColor: Colors.blue, // Example
                          ),
                    )
                  else if (status == 'in_progress')
                    ElevatedButton(
                      onPressed: isSaving ? null : completeProject,
                      child: isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Complete Project',
                              style: TextStyle(color: Colors.white)),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;

  const _Tag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade800)),
      backgroundColor: color.withOpacity(0.1),
    );
  }
}

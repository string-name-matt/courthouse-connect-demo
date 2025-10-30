import 'package:flutter/material.dart';

import '../dialogs/maintenance_card_dialog.dart';
import '../models/maintenance_request_model.dart';

class MaintenanceCardToolbar extends StatelessWidget {
  final MaintenanceRequest request;
  final bool isVisible;

  const MaintenanceCardToolbar({
    super.key,
    required this.request,
    required this.isVisible,
  });

  @override
  Widget build(BuildContext context) {
    final attachmentCount = request.attachments.length;
    final commentCount = request.comments.length;

    return AnimatedOpacity(
      opacity: isVisible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 200),
        offset: isVisible ? Offset.zero : const Offset(0, 0.2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // 👤 Attribution
            const Text(
              "Posted by Courtney",
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey,
                fontStyle: FontStyle.italic,
              ),
            ),

            // 🔧 Toolbar Icons
            Row(
              children: [
                _iconWithBadge(
                  icon: Icons.attach_file,
                  count: attachmentCount,
                  tooltip: 'Attachments',
                ),
                const SizedBox(width: 8),
                _iconWithBadge(
                  icon: Icons.comment,
                  count: commentCount,
                  tooltip: 'Comments',
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'View full card',
                  icon: const Icon(Icons.open_in_new),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => MaintenanceCardDialog(request: request),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconWithBadge({
    required IconData icon,
    required int count,
    required String tooltip,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Tooltip(
          message: tooltip,
          child: Icon(icon, size: 22, color: Colors.blueGrey[600]),
        ),
        if (count > 0)
          Positioned(
            right: -6,
            top: -6,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Center(
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          )
      ],
    );
  }
}

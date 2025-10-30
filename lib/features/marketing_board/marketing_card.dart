import 'package:flutter/material.dart';

import 'dialogs/marketing_card_dialog.dart';
import 'models/marketing_project_model.dart';

class MarketingCard extends StatelessWidget {
  final MarketingProject project;
  final VoidCallback? onTap;

  const MarketingCard({
    super.key,
    required this.project,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        title: Text(
          project.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (project.deadline != null)
              Text(
                  "Due: ${project.deadline!.toDate().toLocal().toString().split(' ').first}"),
            if (project.requiresCopy ||
                project.requiresDesign ||
                project.requiresPhoto)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (project.requiresCopy)
                      const _Flag(label: "Requires Copy", color: Colors.orange),
                    if (project.requiresDesign)
                      const _Flag(label: "Requires Design", color: Colors.blue),
                    if (project.requiresPhoto)
                      const _Flag(
                          label: "Requires Photo", color: Colors.purple),
                  ],
                ),
              ),
          ],
        ),
        onTap: () {
          showDialog(
            context: context,
            builder: (_) => MarketingCardDialog(project: project),
          );
        },
      ),
    );
  }
}

class _Flag extends StatelessWidget {
  final String label;
  final Color color;

  const _Flag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Chip(
      backgroundColor: color.withOpacity(0.15),
      label: Text(
        label,
        style: TextStyle(color: color, fontSize: 12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
  }
}

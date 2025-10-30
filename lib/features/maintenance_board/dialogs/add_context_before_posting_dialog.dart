import 'package:flutter/material.dart';

Future<String?> showAddContextBeforePostingDialog(BuildContext context) async {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Send to Maintenance with Courtney'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Would you like to add any additional notes or context?'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Optional note (e.g., already attempted fix)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Skip'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Send to Board'),
          ),
        ],
      );
    },
  );
}

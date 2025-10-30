import 'package:flutter/material.dart';

class HelpArticleButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const HelpArticleButton({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Text(
        text.isNotEmpty ? text : "Untitled", // ✅ Ensures text is always shown
        style: Theme.of(context)
            .textTheme
            .labelMedium!
            .copyWith(color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }
}

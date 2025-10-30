import 'package:flutter/material.dart';

/// A reusable widget to build a quick link button with an icon and tooltip.
class QuickLinkWidget extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const QuickLinkWidget({
    Key? key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: CircleAvatar(
          radius: 20,
          backgroundColor: Colors.blueGrey[100],
          child: Icon(icon, color: Colors.blueGrey[700]),
        ),
      ),
    );
  }
}
// lib/models/quick_link_model.dart

import 'package:flutter/cupertino.dart';

class QuickLink {
  final String title;
  final IconData icon; // Path to the icon asset
  final String? url;
  final int? screenIndex;

  QuickLink({
    required this.title,
    required this.icon,
    this.url,
    this.screenIndex
  });
}

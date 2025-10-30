import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ArticleFormController {
  final BuildContext context;

  ArticleFormController({required this.context});

  List<String> keywords = [];
  List<String> jobTitles = [];

  Future<void> fetchKeywords() async {
    final snapshot = await FirebaseFirestore.instance
        .collection("businesses/courthouse_club_fitness/help_articles")
        .get();

    final Set<String> keywordsSet = {};

    for (final doc in snapshot.docs) {
      final List<dynamic> kws = doc["keywords"] ?? [];
      for (final keyword in kws) {
        keywordsSet.add(keyword.toString());
      }
    }

    keywords = keywordsSet.toList();
  }

  Future<void> fetchJobTitles() async {
    final snapshot = await FirebaseFirestore.instance
        .collection("businesses/courthouse_club_fitness/jobTitles")
        .get();

    final Set<String> jobTitlesSet = {};

    for (final doc in snapshot.docs) {
      final title = doc["name"];
      if (title.isNotEmpty) {
        jobTitlesSet.add(title);
      }
    }

    jobTitles = jobTitlesSet.toList();
  }
}

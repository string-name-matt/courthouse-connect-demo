import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/help_article_model.dart';
import '../providers/help_article_provider.dart';
import '../services/ai_help_article_search_service.dart';

class HelpSearchController {
  final TextEditingController searchController = TextEditingController();
  final StateProvider<Timer?> greetingResetTimerProvider =
      StateProvider<Timer?>((ref) => null);

  Future<void> submitSearch(WidgetRef ref) async {
    final searchText = searchController.text.trim();
    if (searchText.isEmpty) return;

    // ref.read(courtneyImageStateProvider.notifier).state =
    //     'assets/images/courtney_question.png';

    ref.read(searchResultsProvider.notifier).clearSearch();
    ref.read(searchTextProvider.notifier).state = searchText;
    ref.read(searchResultsProvider.notifier).startSearch();
    ref.read(sessionMemoryProvider.notifier).addQuery(searchText);

    final aiSearch =
        AiHelpArticleSearchService(openAiApiKey: '*****************');
    final topResults = await aiSearch.searchArticles(searchText);

    final matchedArticles = <HelpArticle>[];
    for (var r in topResults) {
      final docRef = FirebaseFirestore.instance
          .collection('businesses/courthouse_club_fitness/help_articles')
          .doc(r['docId']);
      final docSnap = await docRef.get();
      if (docSnap.exists) {
        matchedArticles.add(HelpArticle.fromFirestore(docSnap));
      }
    }

    ref.read(searchResultsProvider.notifier).updateResults(matchedArticles);

    // Show solution image for a few seconds
    // ref.read(courtneyImageStateProvider.notifier).state =
    //     'assets/images/courtney_solution.png';
    // await Future.delayed(const Duration(seconds: 3));
    // ref.read(courtneyImageStateProvider.notifier).state =
    //     'assets/images/courtney_profile.png';
  }

  Future<void> onArticleSelected(
    HelpArticle article,
    WidgetRef ref,
    void Function(HelpArticle, quill.QuillController) onArticleSelected,
  ) async {
    await addToViewedArticles(article.id);
    ref.invalidate(viewedArticlesProvider);
    final doc = quill.Document.fromJson(article.content);
    final controller = quill.QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );
    onArticleSelected(article, controller);
  }

  void clearSearch(WidgetRef ref, String firstName) {
    searchController.clear();
    ref.read(searchResultsProvider.notifier).clearSearch();
    ref.read(searchTextProvider.notifier).state = '';
    ref.read(sessionMemoryProvider.notifier).clearMemory();

    // Cancel previous timer if exists
    ref.read(greetingResetTimerProvider.notifier).state?.cancel();

    // Show the fun "cleared" greeting
    // ref.read(initialGreetingProvider.notifier).state =
    //     GreetingService.randomClearSearchGreeting();

    // Set new timer (random 3-5 seconds)
    // final int delaySeconds = 3 + Random().nextInt(3);
    // final timer = Timer(Duration(seconds: delaySeconds), () {
    //   ref.read(initialGreetingProvider.notifier).state =
    //       GreetingService.randomInitialGreeting(firstName);
    // });

    // ref.read(greetingResetTimerProvider.notifier).state = timer;
  }
}

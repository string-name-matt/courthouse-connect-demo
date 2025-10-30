import 'package:ch_connect/features/news/widgets/build_skeleton_loader.dart';
import 'package:ch_connect/features/news/widgets/important_news_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../authentication/providers/user_provider.dart';
import '../home/main/main_screen.dart';
import 'news_article_card.dart';
import 'news_section_layout.dart';
import 'providers/article_provider.dart';

class ImportantNewsSection extends ConsumerWidget {
  const ImportantNewsSection({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isHomeTabActive = ref.watch(isHomeTabActiveProvider);
    final isAdmin = ref.watch(isAdminProvider);

    if (!isHomeTabActive) {
      return const SizedBox.shrink();
    }

    final articlesAsync = ref.watch(articlesStreamProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1680),
        child: articlesAsync.when(
          data: (articles) {
            if (articles.isEmpty && !isAdmin) {
              return const Text('No articles available at the moment.');
            }

            final now = DateTime.now();
            final user = ref.watch(userDataProvider).asData?.value;

            articles = articles.where((article) {
              final start = article.startDateTime ?? DateTime(1970);
              final end = article.endDateTime ?? DateTime(9999);

              final isWithinDateRange = now.isAfter(start) &&
                  now.isBefore(end) &&
                  now.isAfter(article.date);

              final userJobTitle = user?.jobTitle ?? "";
              final userIsInstructor = user?.isInstructor ?? false;

              final isTargetedByJobTitle =
                  article.targetJobTitles.contains(userJobTitle);
              final isTargetedByInstructor =
                  article.targetInstructors && userIsInstructor;

              final isClubArticle = article.club != null;

              if (isAdmin) return isWithinDateRange && !isClubArticle;

              if (article.targetJobTitles.isEmpty &&
                  !article.targetInstructors) {
                return isWithinDateRange && !isClubArticle;
              }

              return isWithinDateRange &&
                  !isClubArticle &&
                  (isTargetedByJobTitle || isTargetedByInstructor);
            }).toList();

            articles.sort((a, b) {
              if (a.isPinned && !b.isPinned) return -1;
              if (!a.isPinned && b.isPinned) return 1;
              return b.date.compareTo(a.date);
            });

            if (articles.isEmpty) {
              return const Text('No important news at the moment.');
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ImportantNewsHeader(),
                const SizedBox(height: 16),
                NewsSectionLayout(
                  articles: articles,
                  cardBuilder: (article) => NewsArticleCard(article: article),
                  mobileCardWidthFactor: 0.72,
                  desktopCardHeight: 350,
                  viewportFraction: 0.25,
                ),
              ],
            );
          },
          loading: () => const ImportantNewsSkeletonLoader(),
          error: (error, stack) => Text('Error: $error'),
        ),
      ),
    );
  }
}

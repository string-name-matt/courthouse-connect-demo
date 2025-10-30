import 'package:ch_connect/features/courtneys_corner/widgets/help_articles/recently_viewed_tile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../utils/utils.dart';
import '../../../../services/authorized_users_repo.dart';
import '../../../authentication/providers/user_provider.dart';
import '../../controllers/search_controller.dart';
import '../../models/help_article_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/help_article_provider.dart';

class RecentlyViewedSection extends ConsumerWidget {
  final HelpSearchController controller;
  final void Function(HelpArticle, quill.QuillController) onArticleSelected;

  const RecentlyViewedSection({
    super.key,
    required this.controller,
    required this.onArticleSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchState = ref.watch(searchResultsProvider);
    final viewedArticlesAsync = ref.watch(viewedArticlesProvider);
    final categoryNames = ref.watch(categoryNamesProvider);
    final mobile = isMobile(context);

    if (mobile && searchState.hasSearched) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Padding(
              padding: EdgeInsets.only(left: mobile ? 20 : 60),
              child: Text(
                "Recently Viewed",
                style: Theme.of(context).textTheme.titleSmall!.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.settings, size: 20),
              onPressed: () => _showSettingsDialog(context, ref),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: mobile ? 20 : 50),
          child: viewedArticlesAsync.when(
            data: (articles) {
              if (articles.isEmpty) {
                return const Text("No recently viewed articles");
              }

              final isAdmin = ref.watch(isAdminProvider);
              final now = DateTime.now();

              final filteredArticles = articles.where((article) {
                final exp = article.expirationDate;
                if (!isAdmin && exp != null && exp.isBefore(now)) return false;
                return true;
              }).toList();

              if (filteredArticles.isEmpty) {
                return const Text("No recently viewed articles");
              }

              final scrollController = ScrollController();

              return SizedBox(
                height: 120,
                child: Stack(
                  children: [
                    ListView.separated(
                      controller: scrollController,
                      scrollDirection: Axis.horizontal,
                      itemCount: filteredArticles.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final article = filteredArticles[index];
                        CategoryProvider.fetchCategoryName(
                            article.categoryId, ref);
                        final catName = categoryNames[article.categoryId] ??
                            article.categoryId ??
                            'Uncategorized';

                        return RecentlyViewedTile(
                          article: article,
                          category: catName,
                          onTap: () => controller.onArticleSelected(
                              article, ref, onArticleSelected),
                        );
                      },
                    ),
                    if (!mobile)
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        child: _buildArrowButton(
                            Icons.arrow_back_ios_new, scrollController, -600),
                      ),
                    if (!mobile)
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        child: _buildArrowButton(
                            Icons.arrow_forward_ios, scrollController, 400),
                      ),
                  ],
                ),
              );
            },
            loading: () => _buildShimmerLoading(context),
            error: (error, _) => Text("Error: $error"),
          ),
        ),
      ],
    );
  }

  // Arrow button widget
  Widget _buildArrowButton(
      IconData icon, ScrollController controller, double offset) {
    return GestureDetector(
      onTap: () => controller.animateTo(
        controller.offset + offset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      ),
      child: Container(
        width: 32,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.white,
              Colors.white.withOpacity(0.0),
            ],
            begin: offset < 0 ? Alignment.centerLeft : Alignment.centerRight,
            end: offset < 0 ? Alignment.centerRight : Alignment.centerLeft,
          ),
        ),
        child: Icon(icon, size: 18, color: Colors.blueGrey),
      ),
    );
  }

  // -------------------
// Settings Dialog
// -------------------

  void _showSettingsDialog(BuildContext context, WidgetRef ref) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;
    
    final uid = currentUser.uid;
    final emailLower = currentUser.email?.toLowerCase();

    final firestore = FirebaseFirestore.instance;
    final recentlyViewedLimitProvider = StateProvider<int>((ref) => 5);
    
    final base = firestore
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('authorized_users');

    // Primary read from UID doc
    final uidRef = base.doc(uid);
    uidRef
        .collection('settings')
        .doc('knowledge_hub_settings')
        .get()
        .then((settingsDoc) {
      final int savedLimit = settingsDoc.exists
          ? (settingsDoc.data()?['recentlyViewedLimit'] ?? 5)
          : 5;

      ref.read(recentlyViewedLimitProvider.notifier).state = savedLimit;

      showDialog(
        context: context,
        builder: (context) {
          return Consumer(builder: (context, ref, child) {
            int selectedValue = ref.watch(recentlyViewedLimitProvider);

            return AlertDialog(
              title: const Text("Help Article Settings"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Select how many recently viewed articles to display:",
                  ),
                  DropdownButton<int>(
                    value: selectedValue,
                    items: List.generate(10, (index) => index + 1)
                        .map((value) => DropdownMenuItem(
                              value: value,
                              child: Text("$value"),
                            ))
                        .toList(),
                    onChanged: (newValue) {
                      if (newValue != null) {
                        ref.read(recentlyViewedLimitProvider.notifier).state =
                            newValue;

                        // Primary write to UID doc
                        uidRef
                            .collection('settings')
                            .doc('knowledge_hub_settings')
                            .set({'recentlyViewedLimit': newValue},
                                SetOptions(merge: true));
                        
                        // TODO(uid-migration): remove legacy email mirror once dualWriteDuringMigration=false
                        if (AuthorizedUsersRepo.dualWriteDuringMigration && emailLower != null) {
                          base.doc(emailLower)
                              .collection('settings')
                              .doc('knowledge_hub_settings')
                              .set({'recentlyViewedLimit': newValue},
                                  SetOptions(merge: true));
                        }

                        // Force reload viewedArticles after settings update
                        ref.invalidate(viewedArticlesProvider);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Close"),
                ),
              ],
            );
          });
        },
      );
    });
  }

// -------------------
// Shimmer Loading
// -------------------

  Widget _buildShimmerLoading(BuildContext context) {
    final mobile = isMobile(context);
    
    return SizedBox(
      height: 120, // Match the real content height
      child: Align(
        alignment: Alignment.centerLeft, // Align to left like real content
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          shrinkWrap: true, // Don't take full width
          itemCount: mobile ? 2 : 4, // Show appropriate number for device
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) => _shimmerButton(context),
        ),
      ),
    );
  }

  Widget _buildSearchShimmer() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: List.generate(5, (index) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Shimmer.fromColors(
              baseColor: Colors.grey[300]!,
              highlightColor: Colors.grey[100]!,
              child: Container(
                width: double.infinity,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _shimmerButton(BuildContext context) {
    final mobile = isMobile(context);
    
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        width: mobile ? 200 : 250, // Fixed width instead of double.infinity
        height: 120,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title placeholder
              Container(
                height: 16,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              // Category placeholder
              Container(
                height: 12,
                width: 80,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const Spacer(),
              // Bottom info placeholder
              Row(
                children: [
                  Container(
                    height: 10,
                    width: 60,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    height: 10,
                    width: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

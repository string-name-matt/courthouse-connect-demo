import 'package:ch_connect/features/club_news/widget/club_news_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../home/main/main_screen.dart';
import '../news/models/article_model.dart';
import '../news/news_article_card.dart';
import '../news/news_section_layout.dart';
import '../news/providers/article_provider.dart';

class ClubNewsSection extends ConsumerStatefulWidget {
  const ClubNewsSection({super.key});

  @override
  ConsumerState<ClubNewsSection> createState() => _ClubNewsSectionState();
}

class _ClubNewsSectionState extends ConsumerState<ClubNewsSection> {
  String _selectedClub = "Club";

  static const List<String> clubs = [
    "Club",
    "Keizer",
    "Lancaster",
    "South",
    "West Salem",
    "Battle Creek",
  ];

  static const String _clubPrefKey = 'selectedClubNewsFilter';

  @override
  void initState() {
    super.initState();
    _loadSavedClub();
  }

  Future<void> _loadSavedClub() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_clubPrefKey);
    if (saved != null && clubs.contains(saved)) {
      setState(() => _selectedClub = saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isHomeTabActive = ref.watch(isHomeTabActiveProvider);
    final articlesAsync = isHomeTabActive
        ? ref.watch(articlesStreamProvider)
        : const AsyncValue.loading();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClubNewsHeader(
              selectedClub: _selectedClub,
              onClubChanged: (club) async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString(_clubPrefKey, club);
                setState(() => _selectedClub = club);
              },
            ),
            const SizedBox(height: 16),
            articlesAsync.when(
              data: (articles) {
                final now = DateTime.now();
                final filtered = articles.where((article) {
                  if (article.club == null) return false;
                  final isActive =
                      now.isAfter(article.startDateTime ?? article.date) &&
                          now.isBefore(article.endDateTime ?? DateTime(9999));

                  // Handle "All Clubs" special case - these should always show
                  if (article.club == "All Clubs") return isActive;

                  final matchesClub =
                      _selectedClub == "Club" || article.club == _selectedClub;
                  return isActive && matchesClub;
                }).toList();

                // Sort articles: pinned first, then by date
                filtered.sort((Article a, Article b) {
                  if (a.isPinned && !b.isPinned) return -1;
                  if (!a.isPinned && b.isPinned) return 1;
                  return b.date.compareTo(a.date);
                });

                if (filtered.isEmpty) return _buildEmptyState(context);

                return NewsSectionLayout(
                  articles: filtered,
                  cardBuilder: (a) =>
                      NewsArticleCard(article: a, preserveAspectRatio: true),
                  mobileCardWidthFactor: 0.72,
                  desktopCardHeight: 350,
                  desktopCardWidth: 300,
                  viewportFraction: 0.25,
                )
                    .animate()
                    .fadeIn(duration: 800.ms)
                    .slide(begin: const Offset(-0.1, 0), duration: 200.ms);
              },
              loading: () => _buildLoadingState(),
              error: (e, _) => _buildErrorState(context),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── STATES ──────────────────────────
  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Lottie.asset('assets/lottie/empty-ghost.json',
                height: 160, repeat: true),
            Text(
              "No current club news",
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold, color: Colors.blueGrey[800]),
            ),
            const SizedBox(height: 8),
            Text(
              "There aren’t any announcements right now.",
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Colors.blueGrey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1),
      ),
    );
  }

  Widget _buildLoadingState() {
    return SizedBox(
      height: 350,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 4,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) => Container(
          width: 300,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.grey.shade300,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image placeholder
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  color: Colors.grey.shade200,
                ),
              ),
              const SizedBox(height: 12),
              // Title placeholder
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(
                  height: 16,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: Colors.grey.shade200,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Description placeholder
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(
                  height: 14,
                  width: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: Colors.grey.shade200,
                  ),
                ),
              ),
            ],
          ),
        ).animate().shimmer(duration: 1200.ms),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 48, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(
              "Oops! We couldn’t load club news.",
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text("Please check your connection or try again.",
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
              onPressed: () => setState(() {}),
            ),
          ],
        ),
      ),
    );
  }
}

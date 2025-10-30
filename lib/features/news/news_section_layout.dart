import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../utils/utils.dart';
import 'news_article_card.dart';

class NewsSectionLayout extends StatefulWidget {
  final Widget? header;
  final List articles;
  final Widget Function(dynamic article)? cardBuilder;
  final double mobileCardWidthFactor;
  final double desktopCardHeight;
  final double desktopCardWidth;
  final double viewportFraction;

  const NewsSectionLayout({
    Key? key,
    this.header,
    required this.articles,
    this.cardBuilder,
    this.mobileCardWidthFactor = 0.72,
    this.desktopCardHeight = 350,
    this.desktopCardWidth = 300,
    this.viewportFraction = 0.25,
  }) : super(key: key);

  @override
  State<NewsSectionLayout> createState() => _NewsSectionLayoutState();
}

class _NewsSectionLayoutState extends State<NewsSectionLayout> {
  late PageController _pageController;
  int _currentPage = 0;

  // ⇣ new flags
  bool _canScrollLeft = false;
  bool _canScrollRight = true;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: widget.viewportFraction)
      ..addListener(_updateScrollability);
  }

  @override
  void didUpdateWidget(covariant NewsSectionLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewportFraction != widget.viewportFraction) {
      _pageController
        ..removeListener(_updateScrollability)
        ..dispose();
      _pageController = PageController(
          viewportFraction: widget.viewportFraction, initialPage: _currentPage)
        ..addListener(_updateScrollability);
    }
  }

  @override
  void dispose() {
    _pageController.removeListener(_updateScrollability);
    _pageController.dispose();
    super.dispose();
  }

  // ──────────────────── helper ──────────────────────
  void _updateScrollability() {
    if (!_pageController.hasClients) return;
    final pos = _pageController.position;
    
    // Calculate if we have enough articles to scroll
    final articlesPerView = 1 / widget.viewportFraction;
    final hasEnoughArticlesToScroll = widget.articles.length > articlesPerView;
    
    final canLeft = pos.pixels > 5 && hasEnoughArticlesToScroll;
    final canRight = pos.pixels < pos.maxScrollExtent - 5 && hasEnoughArticlesToScroll;
    
    if (canLeft != _canScrollLeft || canRight != _canScrollRight) {
      setState(() {
        _canScrollLeft = canLeft;
        _canScrollRight = canRight;
      });
    }
  }

  // Navigate multiple articles at once for smoother desktop experience
  void _navigateMultipleArticles(bool forward) {
    if (!_pageController.hasClients) return;
    
    // Calculate articles per view and how many to move
    final articlesPerView = (1 / widget.viewportFraction).floor();
    final articlesToMove = articlesPerView.clamp(1, widget.articles.length);
    
    final currentPage = _pageController.page ?? _currentPage.toDouble();
    final targetPage = forward 
        ? (currentPage + articlesToMove).clamp(0.0, widget.articles.length - 1.0)
        : (currentPage - articlesToMove).clamp(0.0, widget.articles.length - 1.0);
    
    _pageController.animateToPage(
      targetPage.round(),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mobile = isMobile(context);
    final tablet = isTablet(context) && !mobile;
    final articles = widget.articles;

    if (articles.isEmpty) return const Text('No news available.');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.header != null) ...[
          widget.header!,
          const SizedBox(height: 16),
        ],

        // ───── MOBILE / SMALL TABLET ────────────────────────────────
        if (mobile || tablet)
          SizedBox(
            height: MediaQuery.of(context).size.width * 9 / 16 + 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: articles.length,
              itemBuilder: (context, index) {
                final article = articles[index];
                final card = widget.cardBuilder?.call(article) ??
                    NewsArticleCard(article: article);
                return Padding(
                  padding: EdgeInsets.only(
                    right: 16.0,
                    left: index == 0 ? 15 : 0,
                  ),
                  child: SizedBox(
                    width: MediaQuery.of(context).size.width *
                        widget.mobileCardWidthFactor,
                    child: card,
                  ),
                );
              },
            )
                .animate()
                .fadeIn(duration: 800.ms)
                .slide(begin: const Offset(-0.1, 0), duration: 200.ms),
          )

        // ───── DESKTOP / LARGE TABLET ───────────────────────────────
        else
          SizedBox(
            height: widget.desktopCardHeight,
            child: Stack(
              children: [
                PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) =>
                      setState(() => _currentPage = index),
                  padEnds: false,
                  itemCount: articles.length,
                  itemBuilder: (context, index) {
                    final article = articles[index];
                    final card = widget.cardBuilder?.call(article) ??
                        NewsArticleCard(article: article);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child:
                          SizedBox(width: widget.desktopCardWidth, child: card),
                    );
                  },
                ),

                // ← Left arrow
                if (_canScrollLeft)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: IconButton(
                      iconSize: 48,
                      icon: Icon(Icons.arrow_back_ios,
                          color: Colors.blueGrey[700]),
                      onPressed: () => _navigateMultipleArticles(false),
                    ),
                  ),

                // → Right arrow
                if (_canScrollRight)
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: IconButton(
                      iconSize: 48,
                      icon: Icon(Icons.arrow_forward_ios,
                          color: Colors.blueGrey[700]),
                      onPressed: () => _navigateMultipleArticles(true),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:string_similarity/string_similarity.dart';

import '../../../providers/app_user_provider.dart';
import '../../../services/authorized_users_repo.dart';
import '../../authentication/providers/user_provider.dart';
import '../../home/main/main_screen.dart';
import '../models/help_article_model.dart';

final helpArticleRepositoryProvider = Provider<HelpArticleRepository>((ref) {
  final firestore = FirebaseFirestore.instance;
  return HelpArticleRepository(firestore);
});

final helpArticlesStreamProvider = StreamProvider<List<HelpArticle>>((ref) {
  final isActive = ref.watch(isHelpTabActiveProvider);
  if (!isActive) return const Stream.empty();

  final appUser = ref.watch(appUserProvider);
  final isAdmin = ref.watch(isAdminProvider);
  final repo = ref.watch(helpArticleRepositoryProvider);
  
  return repo.getHelpArticles().map((articles) {
    return _filterArticlesByJobTitle(articles, appUser.jobTitle, isAdmin);
  });
});

// Optimized cached provider for better performance
final helpArticlesCachedProvider = StreamProvider<List<HelpArticle>>((ref) {
  final isActive = ref.watch(isHelpTabActiveProvider);
  if (!isActive) return const Stream.empty();

  final appUser = ref.watch(appUserProvider);
  final isAdmin = ref.watch(isAdminProvider);
  final repo = ref.watch(helpArticleRepositoryProvider);

  // Use cached stream to prevent unnecessary re-fetches
  return repo.getHelpArticlesCached().map((articles) {
    return _filterArticlesByJobTitle(articles, appUser.jobTitle, isAdmin);
  });
});

// Provider for management screens - doesn't check tab activity
final helpArticlesManagementProvider = StreamProvider<List<HelpArticle>>((ref) {
  final appUser = ref.watch(appUserProvider);
  final isAdmin = ref.watch(isAdminProvider);
  final repo = ref.watch(helpArticleRepositoryProvider);

  return repo.getHelpArticlesCached().map((articles) {
    return _filterArticlesByJobTitle(articles, appUser.jobTitle, isAdmin);
  });
});

class HelpArticleRepository {
  final FirebaseFirestore firestore;
  final CollectionReference articlesCollection;

  HelpArticleRepository(this.firestore)
      : articlesCollection = firestore
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('help_articles');

  Stream<List<HelpArticle>> getHelpArticles() {
    return articlesCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => HelpArticle.fromFirestore(doc))
            .toList());
  }

  // Optimized cached version with smart caching strategy
  Stream<List<HelpArticle>> getHelpArticlesCached() {
    return getHelpArticles();
  }

  // Batch fetch for viewed articles to reduce individual calls
  Future<List<HelpArticle>> getArticlesBatch(List<String> articleIds) async {
    if (articleIds.isEmpty) return [];
    
    // Batch read in chunks of 10 (Firestore limit)
    const chunkSize = 10;
    final List<HelpArticle> allArticles = [];
    
    for (int i = 0; i < articleIds.length; i += chunkSize) {
      final chunk = articleIds.skip(i).take(chunkSize).toList();
      final futures = chunk.map((id) => articlesCollection.doc(id).get());
      final snapshots = await Future.wait(futures);
      
      for (final snapshot in snapshots) {
        if (snapshot.exists) {
          allArticles.add(HelpArticle.fromFirestore(snapshot));
        }
      }
    }
    
    return allArticles;
  }
}

// Optimized viewed articles provider with batch loading
final viewedArticlesProvider = StreamProvider<List<HelpArticle>>((ref) async* {
  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser == null) {
    yield [];
    return;
  }
  
  final uid = currentUser.uid;
  final firestore = FirebaseFirestore.instance;
  final appUser = ref.watch(appUserProvider);
  final isAdmin = ref.watch(isAdminProvider);
  final repo = ref.watch(helpArticleRepositoryProvider);

  final base = firestore
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('authorized_users');
  
  // Primary read from UID doc
  final uidRef = base.doc(uid);
  final settingsStream = uidRef
      .collection('settings')
      .doc('knowledge_hub_settings')
      .snapshots();

  yield* settingsStream.asyncExpand((settingsSnapshot) {
    final recentlyViewedLimit = settingsSnapshot.exists
        ? (settingsSnapshot.data()?['recentlyViewedLimit'] ?? 5)
        : 5;

    return uidRef
        .collection('viewed_help_articles')
        .orderBy('viewedAt', descending: true)
        .limit(recentlyViewedLimit)
        .snapshots()
        .asyncMap((snapshot) async {
      // Extract article IDs first
      final articleIds = snapshot.docs
          .map((doc) => doc['articleId'] ?? doc.id)
          .cast<String>()
          .toList();
      
      // Batch fetch all articles at once instead of individual requests
      final viewedArticles = await repo.getArticlesBatch(articleIds);
      
      // Filter viewed articles by job title
      return _filterArticlesByJobTitle(viewedArticles, appUser.jobTitle, isAdmin);
    });
  });
});

final sessionMemoryProvider =
    StateNotifierProvider<SessionMemoryNotifier, List<String>>((ref) {
  return SessionMemoryNotifier();
});

class SessionMemoryNotifier extends StateNotifier<List<String>> {
  SessionMemoryNotifier() : super([]);

  void addQuery(String query) {
    final updated = [...state, query];
    if (updated.length > 5) {
      updated.removeAt(0);
    }
    state = updated;
  }

  void clearMemory() {
    state = [];
  }
}

Future<void> addToViewedArticles(String articleId) async {
  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser == null) return;
  
  final uid = currentUser.uid;
  final emailLower = currentUser.email?.toLowerCase();

  final firestore = FirebaseFirestore.instance;
  final base = firestore
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('authorized_users');
      
  final articleData = {
    'articleId': articleId,
    'viewedAt': FieldValue.serverTimestamp(),
  };

  // Primary write to UID doc
  final uidRef = base.doc(uid).collection('viewed_help_articles').doc(articleId);
  await uidRef.set(articleData, SetOptions(merge: false));
  
  // TODO(uid-migration): remove legacy email mirror once dualWriteDuringMigration=false
  if (AuthorizedUsersRepo.dualWriteDuringMigration && emailLower != null) {
    final legacyRef = base.doc(emailLower).collection('viewed_help_articles').doc(articleId);
    await legacyRef.set(articleData, SetOptions(merge: false));
  }
}

final selectedArticleProvider =
    StateNotifierProvider<SelectedArticleNotifier, String?>(
  (ref) => SelectedArticleNotifier(),
);

class SelectedArticleNotifier extends StateNotifier<String?> {
  SelectedArticleNotifier() : super(null);

  void selectArticle(String? id) {
    state = id;
  }
}

final searchTextProvider = StateProvider<String>((ref) => '');

final searchHelpArticlesProvider = FutureProvider<SearchState>((ref) async {
  final firestore = FirebaseFirestore.instance;
  final searchText = ref.watch(searchTextProvider).toLowerCase().trim();
  final appUser = ref.watch(appUserProvider);
  final isAdmin = ref.watch(isAdminProvider);

  if (searchText.isEmpty) {
    return SearchState(results: [], hasSearched: false, isLoading: false);
  }

  final snapshot = await firestore
      .collection('businesses/courthouse_club_fitness/help_articles')
      .get();

  final allArticles =
      snapshot.docs.map((doc) => HelpArticle.fromFirestore(doc)).toList();

  // Filter articles by job title first
  final filteredArticles = _filterArticlesByJobTitle(allArticles, appUser.jobTitle, isAdmin);

  final scoredResults = _performEnhancedSearch(filteredArticles, searchText);

  return SearchState(
    results: scoredResults.map((entry) => entry.key).toList(),
    hasSearched: true,
    isLoading: false,
  );
});

class SearchState {
  final List<HelpArticle> results;
  final bool hasSearched;
  final bool isLoading;

  SearchState({
    required this.results,
    required this.hasSearched,
    required this.isLoading,
  });

  SearchState copyWith({
    List<HelpArticle>? results,
    bool? hasSearched,
    bool? isLoading,
  }) {
    return SearchState(
      results: results ?? this.results,
      hasSearched: hasSearched ?? this.hasSearched,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

final searchResultsProvider =
    StateNotifierProvider<SearchResultsNotifier, SearchState>((ref) {
  return SearchResultsNotifier();
});

class SearchResultsNotifier extends StateNotifier<SearchState> {
  SearchResultsNotifier()
      : super(SearchState(
          results: [],
          hasSearched: false,
          isLoading: false,
        ));

  void startSearch() {
    state = state.copyWith(
      hasSearched: true,
      isLoading: true,
      results: [],
    );
  }

  void updateResults(List<HelpArticle> newResults) {
    state = state.copyWith(
      results: newResults,
      hasSearched: true,
      isLoading: false,
    );
  }

  void clearSearch() {
    state = SearchState(
      results: [],
      hasSearched: false,
      isLoading: false,
    );
  }
}

/// Enhanced search function with multiple scoring strategies
List<MapEntry<HelpArticle, double>> _performEnhancedSearch(List<HelpArticle> articles, String searchText) {
  final List<MapEntry<HelpArticle, double>> scoredResults = [];
  final searchWords = searchText.split(RegExp(r'\s+'));
  final normalizedSearchText = _normalizeSearchText(searchText);
  
  for (var article in articles) {
    double totalScore = 0.0;
    
    // Normalize article content for better matching
    final normalizedTitle = _normalizeSearchText(article.title);
    final normalizedDescription = _normalizeSearchText(article.description);
    final normalizedKeywords = article.keywords.map((k) => _normalizeSearchText(k)).toList();
    final normalizedContent = _extractTextFromContent(article.content).toLowerCase();
    
    // 1. EXACT PHRASE MATCHING (Highest Priority)
    if (normalizedTitle.contains(normalizedSearchText)) {
      totalScore += 10.0; // Title exact match
    }
    if (normalizedDescription.contains(normalizedSearchText)) {
      totalScore += 7.0; // Description exact match
    }
    if (normalizedKeywords.any((k) => k.contains(normalizedSearchText))) {
      totalScore += 8.0; // Keyword exact match
    }
    if (normalizedContent.contains(normalizedSearchText)) {
      totalScore += 5.0; // Content exact match
    }
    
    // 2. INDIVIDUAL WORD MATCHING
    for (var word in searchWords) {
      if (word.length < 2) continue; // Skip very short words
      
      final normalizedWord = _normalizeSearchText(word);
      
      // Title word matching (high weight)
      if (normalizedTitle.contains(normalizedWord)) {
        totalScore += 6.0;
      }
      
      // Description word matching (medium weight)
      if (normalizedDescription.contains(normalizedWord)) {
        totalScore += 4.0;
      }
      
      // Keyword word matching (high weight)
      for (var keyword in normalizedKeywords) {
        if (keyword.contains(normalizedWord)) {
          totalScore += 5.0;
        }
      }
      
      // Content word matching (lower weight)
      if (normalizedContent.contains(normalizedWord)) {
        totalScore += 2.0;
      }
      
      // 3. FUZZY MATCHING (for typos and variations)
      totalScore += _fuzzyWordMatch(normalizedWord, normalizedTitle) * 3.0;
      totalScore += _fuzzyWordMatch(normalizedWord, normalizedDescription) * 2.0;
      totalScore += _fuzzyWordMatch(normalizedWord, normalizedContent) * 1.0;
      
      for (var keyword in normalizedKeywords) {
        totalScore += _fuzzyWordMatch(normalizedWord, keyword) * 4.0;
      }
    }
    
    // 4. PARTIAL WORD MATCHING (for variations)
    totalScore += _partialWordMatching(searchWords, normalizedTitle) * 2.0;
    totalScore += _partialWordMatching(searchWords, normalizedDescription) * 1.5;
    totalScore += _partialWordMatching(searchWords, normalizedContent) * 0.5;
    
    // 5. COMMON SYNONYMS AND VARIATIONS
    totalScore += _synonymMatch(searchWords, normalizedTitle, normalizedDescription, normalizedKeywords) * 2.0;
    
    // Boost score for shorter articles (more focused content)
    if (normalizedContent.length < 500) {
      totalScore *= 1.1;
    }
    
    // Lower threshold for inclusion (was 0.8, now 0.3)
    if (totalScore > 0.3) {
      scoredResults.add(MapEntry(article, totalScore));
    }
  }
  
  // Sort by score (highest first)
  scoredResults.sort((a, b) => b.value.compareTo(a.value));
  
  return scoredResults;
}

/// Normalize text for better matching
String _normalizeSearchText(String text) {
  return text
      .toLowerCase()
      .replaceAll(RegExp(r'[^\w\s]'), ' ') // Remove punctuation
      .replaceAll(RegExp(r'\s+'), ' ') // Normalize whitespace
      .trim();
}

/// Extract text content from Quill document JSON
String _extractTextFromContent(dynamic content) {
  if (content == null) return '';
  
  try {
    final List<dynamic> ops = content['ops'] ?? [];
    final StringBuffer buffer = StringBuffer();
    
    for (var op in ops) {
      if (op is Map<String, dynamic> && op['insert'] is String) {
        buffer.write(op['insert']);
      }
    }
    
    return buffer.toString();
  } catch (e) {
    return '';
  }
}

/// Fuzzy matching for handling typos and variations
double _fuzzyWordMatch(String searchWord, String text) {
  if (searchWord.length < 3) return 0.0;
  
  final words = text.split(RegExp(r'\s+'));
  double bestMatch = 0.0;
  
  for (var word in words) {
    if (word.length < 2) continue;
    
    // Calculate similarity
    final similarity = searchWord.similarityTo(word);
    
    // More lenient similarity threshold
    if (similarity > 0.6) {
      bestMatch = (similarity > bestMatch) ? similarity : bestMatch;
    }
    
    // Check for substring matches
    if (word.contains(searchWord) || searchWord.contains(word)) {
      final substringScore = (searchWord.length.clamp(0, word.length) / word.length.clamp(1, double.infinity)) * 0.8;
      bestMatch = (substringScore > bestMatch) ? substringScore : bestMatch;
    }
  }
  
  return bestMatch;
}

/// Partial word matching for word variations
double _partialWordMatching(List<String> searchWords, String text) {
  double score = 0.0;
  final words = text.split(RegExp(r'\s+'));
  
  for (var searchWord in searchWords) {
    if (searchWord.length < 3) continue;
    
    for (var word in words) {
      if (word.length < 3) continue;
      
      // Check if search word is a substring of text word or vice versa
      if (word.contains(searchWord) || searchWord.contains(word)) {
        final minLength = [searchWord.length, word.length].reduce((a, b) => a < b ? a : b);
        final maxLength = [searchWord.length, word.length].reduce((a, b) => a > b ? a : b);
        score += (minLength / maxLength) * 0.5;
      }
    }
  }
  
  return score;
}

/// Common synonym and variation matching
double _synonymMatch(List<String> searchWords, String title, String description, List<String> keywords) {
  const synonymMap = {
    'help': ['assist', 'support', 'aid', 'guide'],
    'schedule': ['calendar', 'time', 'booking', 'appointment'],
    'member': ['customer', 'client', 'user', 'guest'],
    'payment': ['billing', 'charge', 'fee', 'cost', 'price'],
    'cancel': ['stop', 'end', 'terminate', 'remove'],
    'class': ['session', 'workout', 'training'],
    'equipment': ['machine', 'gear', 'tool'],
    'trainer': ['instructor', 'coach'],
    'membership': ['subscription', 'plan'],
  };
  
  double score = 0.0;
  final allText = '$title $description ${keywords.join(' ')}';
  
  for (var searchWord in searchWords) {
    final synonyms = synonymMap[searchWord.toLowerCase()] ?? [];
    for (var synonym in synonyms) {
      if (allText.contains(synonym)) {
        score += 0.5;
      }
    }
  }
  
  return score;
}

/// Helper function to filter articles by job title
List<HelpArticle> _filterArticlesByJobTitle(List<HelpArticle> articles, String userJobTitle, bool isAdmin) {
  return articles.where((article) {
    // If user is admin, show all articles regardless of restrictions
    if (isAdmin) return true;
    
    // If the article has no role restrictions, show it to everyone
    if (article.restrictedToRoles.isEmpty) return true;
    
    // If the article is restricted to "All", show it to everyone
    if (article.restrictedToRoles.contains("All")) return true;
    
    // If the user's job title is in the restricted list, show the article
    if (article.restrictedToRoles.contains(userJobTitle)) return true;
    
    // Otherwise, don't show the article
    return false;
  }).toList();
}

// lib/features/articles/providers/article_provider.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../common/firebase_providers.dart';
import '../models/article_model.dart';

final articleRepositoryProvider = Provider<ArticleRepository>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return ArticleRepository(firestore: firestore);
});

final articlesStreamProvider = StreamProvider.autoDispose<List<Article>>((ref) {
  final articleRepository = ref.watch(articleRepositoryProvider);
  return articleRepository.getArticles();
});

class ArticleRepository {
  final FirebaseFirestore firestore;
  final CollectionReference articlesCollection;

  ArticleRepository({required this.firestore})
      : articlesCollection = firestore
            .collection('businesses')
            .doc(
                'courthouse_club_fitness') // Replace with dynamic business name
            .collection('articles');

  Future<void> updateArticle(String articleId, Map<String, dynamic> data) {
    data = data.map((key, value) {
      if ((key == 'date' || key == 'startDateTime' || key == 'endDateTime') &&
          value is DateTime) {
        return MapEntry(key, Timestamp.fromDate(value));
      } else {
        return MapEntry(key, value);
      }
    });
    return articlesCollection.doc(articleId).update(data);
  }

  Future<void> deleteArticle(String articleId) {
    return articlesCollection.doc(articleId).delete();
  }

  Stream<List<Article>> getArticles() {
    return articlesCollection.orderBy('date', descending: true).snapshots().map(
        (snapshot) =>
            snapshot.docs.map((doc) => Article.fromFirestore(doc)).toList());
  }

  Future<DocumentReference> addArticle(Article article) {
    final docRef = articlesCollection.doc();
    return docRef.set(article.toJson()).then((_) => docRef);
  }

  Future<void> updateCommentCount(String articleId, bool increment) async {
    final articleRef = articlesCollection.doc(articleId);
    return firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(articleRef);
      if (!snapshot.exists) {
        throw Exception("Article does not exist!");
      }
      final data = snapshot.data() as Map<String, dynamic>;
      final currentCount = data['commentCount'] ?? 0;
      final newCount = increment ? currentCount + 1 : currentCount - 1;
      transaction.update(articleRef, {'commentCount': newCount});
    });
  }

  Future<void> toggleArticleLike(String articleId, String userId) async {
    final articleRef = articlesCollection.doc(articleId);

    await firestore.runTransaction((tx) async {
      final snap = await tx.get(articleRef);
      if (!snap.exists) throw Exception("Article does not exist!");

      final data = snap.data() as Map<String, dynamic>;
      final likes = List<String>.from(data['likes'] ?? const []);
      final alreadyLiked = likes.contains(userId);

      tx.update(articleRef, {
        'likes': alreadyLiked
            ? FieldValue.arrayRemove([userId])
            : FieldValue.arrayUnion([userId]),
      });
    });
  }

  Future<void> addArticleView(String articleId, String userId) {
    return articlesCollection.doc(articleId).update({
      'viewedBy': FieldValue.arrayUnion([userId]),
    });
  }
}

final scheduledArticlesProvider = StreamProvider<List<Article>>((ref) async* {
  final now = DateTime.now().toUtc();

  final snapshot = await FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('articles')
      .where('startDateTime', isGreaterThan: now)
      .orderBy('startDateTime', descending: false)
      .get();

  print("Fetched Scheduled Articles: ${snapshot.docs.length}");
  for (var doc in snapshot.docs) {
    print("Article: ${doc['title']} - Start: ${doc['startDateTime']}");
  }

  yield snapshot.docs.map((doc) => Article.fromFirestore(doc)).toList();
});

final expiredArticlesProvider = StreamProvider<List<Article>>((ref) async* {
  final now = DateTime.now();

  final snapshot = await FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('articles')
      .where('endDateTime', isLessThan: now)
      .get();

  final articles =
      snapshot.docs.map((doc) => Article.fromFirestore(doc)).toList();
  yield articles;
});

final clubArchivedArticlesProvider =
    StreamProvider.family<List<Article>, String?>((ref, club) async* {
  final now = DateTime.now();

  final snapshot = await FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('articles')
      .where('endDateTime', isLessThan: now)
      .get();

  yield snapshot.docs
      .map((doc) => Article.fromFirestore(doc))
      .where((article) => article.club == club)
      .toList();
});

final clubScheduledArticlesProvider =
    StreamProvider.family<List<Article>, String?>((ref, club) async* {
  final now = DateTime.now().toUtc();

  final snapshot = await FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('articles')
      .where('startDateTime', isGreaterThan: now)
      .orderBy('startDateTime', descending: false)
      .get();

  yield snapshot.docs
      .map((doc) => Article.fromFirestore(doc))
      .where((article) => article.club == club)
      .toList();
});

final selectedArchivedArticlesProvider =
    StateProvider<Set<String>>((ref) => {});

/// Controls whether batch delete mode is active (shows checkboxes)
final batchDeleteModeProvider = StateProvider<bool>((ref) => false);

final articleStreamProvider =
    StreamProvider.family<Article, String>((ref, articleId) {
  final firestore = ref.watch(firestoreProvider);
  return firestore
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('articles')
      .doc(articleId)
      .snapshots()
      .map((doc) => Article.fromFirestore(doc));
});

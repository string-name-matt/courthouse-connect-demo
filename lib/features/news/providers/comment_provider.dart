import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../common/firebase_providers.dart';
import '../../authentication/providers/user_provider.dart';
import '../models/comment_model.dart';
import 'article_provider.dart';

final commentProvider = Provider((ref) {
  final firestore = ref.watch(firestoreProvider);
  return CommentProvider(firestore: firestore, ref: ref);
});

class CommentProvider {
  final FirebaseFirestore firestore;
  final ProviderRef ref;

  CommentProvider({required this.firestore, required this.ref});

  CollectionReference get _comments => firestore
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('comments');

  CollectionReference get _deletedComments => firestore
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('deleted_comments');

  Stream<List<Comment>> getComments(String articleId) {
    return _comments
        .where('articleId', isEqualTo: articleId)
        .where('parentId', isNull: true) // Only fetch top-level comments
        .snapshots()
        .map((snapshot) {
      final comments =
          snapshot.docs.map((doc) => Comment.fromFirestore(doc)).toList();
      // Sort on the client to avoid needing a composite index
      comments.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return comments;
    });
  }

  Stream<List<Comment>> getReplies(String parentId) {
    return _comments
        .where('parentId', isEqualTo: parentId)
        .snapshots()
        .map((snapshot) {
      final replies =
          snapshot.docs.map((doc) => Comment.fromFirestore(doc)).toList();
      // Sort on the client to avoid needing a composite index
      replies.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return replies;
    });
  }

  Future<void> addComment(String articleId, String content,
      {String? parentId}) async {
    final user = ref.read(userDataProvider).value;
    if (user == null) {
      throw Exception('User not logged in');
    }
    final newComment = Comment(
      id: '',
      // Firestore will generate
      articleId: articleId,
      authorId: user.id,
      authorName: user.fullName ?? 'Anonymous',
      authorProfileImageUrl: user.profilePictureUrl,
      content: content,
      timestamp: DateTime.now(),
      parentId: parentId,
    );

    await _comments.add(newComment.toJson());

    // Increment reply count on parent if it exists
    if (parentId != null) {
      await _comments
          .doc(parentId)
          .update({'replyCount': FieldValue.increment(1)});
    }

    // Always increment total comment count on article
    await ref
        .read(articleRepositoryProvider)
        .updateCommentCount(articleId, true);
  }

  Future<void> editComment(String commentId, String newContent) async {
    final commentRef = _comments.doc(commentId);
    final snapshot = await commentRef.get();
    if (!snapshot.exists) {
      throw Exception("Comment does not exist!");
    }
    final comment = Comment.fromFirestore(snapshot);

    final editRecord = {
      'previousContent': comment.content,
      'editedAt': Timestamp.now(),
    };

    await commentRef.update({
      'content': newContent,
      'isEdited': true,
      'editHistory': FieldValue.arrayUnion([editRecord]),
    });
  }

  Future<void> deleteComment(Comment comment) async {
    final user = ref.read(userDataProvider).value;
    if (user == null) throw Exception("User not authenticated");

    final isAdmin = ref.read(isAdminProvider);

    // Log the deleted comment for auditing
    await _deletedComments.doc(comment.id).set({
      ...comment.toJson(),
      'deletedBy': user.id,
      'deletedAt': FieldValue.serverTimestamp(),
    });

    // Perform a soft delete in the main collection
    await _comments.doc(comment.id).update({
      'isDeleted': true,
      'deletedByAdmin': isAdmin,
    });

    // Decrement the total comment count on the article
    await ref
        .read(articleRepositoryProvider)
        .updateCommentCount(comment.articleId, false);
  }

  Future<void> toggleLike(String commentId, String userId) async {
    final commentRef = _comments.doc(commentId);

    await firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(commentRef);
      if (!snapshot.exists) {
        throw Exception("Comment does not exist!");
      }

      final data = snapshot.data() as Map<String, dynamic>;
      final List<String> likes = List<String>.from(data['likes'] ?? []);

      if (likes.contains(userId)) {
        likes.remove(userId);
      } else {
        likes.add(userId);
      }

      transaction.update(commentRef, {'likes': likes});
    });
  }
}

final commentsStreamProvider =
    StreamProvider.autoDispose.family<List<Comment>, String>((ref, articleId) {
  return ref.watch(commentProvider).getComments(articleId);
});

final repliesStreamProvider =
    StreamProvider.autoDispose.family<List<Comment>, String>((ref, parentId) {
  return ref.watch(commentProvider).getReplies(parentId);
});
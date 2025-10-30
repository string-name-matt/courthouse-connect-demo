import '../models/marketing_project_model.dart';
import 'marketing_project_service.dart';

/// Collection of reusable comment action methods.
class CommentActions {
  /// Toggle like for [currentUid] on [comment].
  static Future<void> toggleLike({
    required MarketingProject project,
    required ProjectComment comment,
    required String currentUid,
  }) async {
    final updatedComments = project.comments.map((c) {
      if (c.timestamp == comment.timestamp) {
        final newLikes = [...c.likes];
        newLikes.contains(currentUid)
            ? newLikes.remove(currentUid)
            : newLikes.add(currentUid);
        return c.copyWith(likes: newLikes);
      }
      return c;
    }).toList();

    await MarketingProjectService.updateProject(project.id, {
      'comments': updatedComments.map((c) => c.toMap()).toList(),
    });
  }

  static Future<void> toggleReplyLike({
    required MarketingProject project,
    required ProjectComment comment,
    required CommentReply reply,
    required String currentUid,
  }) async {
    final updatedComments = project.comments.map((c) {
      if (c.timestamp == comment.timestamp) {
        final updatedReplies = c.replies.map((r) {
          if (r.timestamp == reply.timestamp) {
            final newLikes = [...r.likes];
            if (newLikes.contains(currentUid)) {
              newLikes.remove(currentUid);
            } else {
              newLikes.add(currentUid);
            }
            return r.copyWith(likes: newLikes);
          }
          return r;
        }).toList();

        return c.copyWith(replies: updatedReplies);
      }
      return c;
    }).toList();

    await MarketingProjectService.updateProject(project.id, {
      'comments': updatedComments.map((c) => c.toMap()).toList(),
    });
  }

  /// Delete a reply from [comment].
  static Future<void> deleteReply({
    required MarketingProject project,
    required ProjectComment comment,
    required CommentReply reply,
  }) async {
    final updatedComments = project.comments.map((c) {
      if (c.timestamp == comment.timestamp) {
        final filtered =
            c.replies.where((r) => r.timestamp != reply.timestamp).toList();
        return c.copyWith(replies: filtered);
      }
      return c;
    }).toList();

    await MarketingProjectService.updateProject(project.id, {
      'comments': updatedComments.map((c) => c.toMap()).toList(),
    });
  }

  /// Edit an existing reply in [comment].
  static Future<void> editReply({
    required MarketingProject project,
    required ProjectComment comment,
    required CommentReply updatedReply,
  }) async {
    final updatedComments = project.comments.map((c) {
      if (c.timestamp == comment.timestamp) {
        final replies = c.replies.map((r) {
          return r.timestamp == updatedReply.timestamp ? updatedReply : r;
        }).toList();
        return c.copyWith(replies: replies);
      }
      return c;
    }).toList();

    await MarketingProjectService.updateProject(project.id, {
      'comments': updatedComments.map((c) => c.toMap()).toList(),
    });
  }

  /// Delete an entire comment.
  static Future<void> deleteComment({
    required MarketingProject project,
    required ProjectComment comment,
  }) async {
    final updatedComments = project.comments
        .where((c) => c.timestamp != comment.timestamp)
        .toList();

    await MarketingProjectService.updateProject(project.id, {
      'comments': updatedComments.map((c) => c.toMap()).toList(),
    });
  }

  /// Edit an existing comment.
  static Future<void> editComment({
    required MarketingProject project,
    required ProjectComment updatedComment,
  }) async {
    final updatedComments = project.comments.map((c) {
      return c.timestamp == updatedComment.timestamp ? updatedComment : c;
    }).toList();

    await MarketingProjectService.updateProject(project.id, {
      'comments': updatedComments.map((c) => c.toMap()).toList(),
    });
  }

  /// Add a new top-level comment.
  static Future<void> addComment({
    required MarketingProject project,
    required ProjectComment newComment,
  }) async {
    final updatedComments = [...project.comments, newComment];
    await MarketingProjectService.updateProject(project.id, {
      'comments': updatedComments.map((c) => c.toMap()).toList(),
    });
  }

  /// Add a reply to the given comment.
  static Future<void> addReply({
    required MarketingProject project,
    required ProjectComment comment,
    required CommentReply newReply,
  }) async {
    final updatedComments = project.comments.map((c) {
      if (c.timestamp == comment.timestamp) {
        return c.copyWith(replies: [...c.replies, newReply]);
      }
      return c;
    }).toList();

    await MarketingProjectService.updateProject(project.id, {
      'comments': updatedComments.map((c) => c.toMap()).toList(),
    });
  }
}

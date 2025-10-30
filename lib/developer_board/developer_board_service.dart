import 'package:cloud_firestore/cloud_firestore.dart';

import 'developer_task_model.dart';

class DeveloperBoardService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _tasksCollection => _firestore
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('boards')
      .doc('developer')
      .collection('tasks');

  CollectionReference _commentsCollection(String taskId) =>
      _tasksCollection.doc(taskId).collection('comments');

  Stream<List<DeveloperTask>> watchTasks({int daysBack = 180}) {
    final cutoffDate = DateTime.now().subtract(Duration(days: daysBack));

    return _tasksCollection
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoffDate))
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => DeveloperTask.fromMap(
                doc.id, doc.data() as Map<String, dynamic>))
            .toList());
  }

  Future<String> createTask(DeveloperTask task) async {
    final docRef = await _tasksCollection.add(task.toMap());
    return docRef.id;
  }

  Future<void> updateTask(DeveloperTask task) async {
    await _tasksCollection.doc(task.id).update(task.toMap());
  }

  Future<void> updateStatus({
    required String taskId,
    required String status,
  }) async {
    await _tasksCollection.doc(taskId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
      'activityCount': FieldValue.increment(1),
    });
  }

  Future<void> addComment(DeveloperComment comment) async {
    await _commentsCollection(comment.taskId).add(comment.toMap());
    await _tasksCollection.doc(comment.taskId).update({
      'commentCount': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<DeveloperComment>> watchComments(String taskId) {
    return _commentsCollection(taskId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => DeveloperComment.fromMap(
                doc.id, doc.data() as Map<String, dynamic>))
            .toList());
  }

  Future<DeveloperTask?> getTask(String taskId) async {
    final doc = await _tasksCollection.doc(taskId).get();
    if (!doc.exists) return null;
    return DeveloperTask.fromMap(doc.id, doc.data() as Map<String, dynamic>);
  }
}

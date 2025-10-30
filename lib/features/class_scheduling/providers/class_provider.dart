import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/class_model.dart';
import '../../../services/email_alias_lookup.dart';

final classCollection = FirebaseFirestore.instance
    .collection('businesses')
    .doc('courthouse_club_fitness')
    .collection('classes');

final classProvider = StreamProvider.autoDispose<List<ClassModel>>((ref) {
  return classCollection.snapshots().map((snapshot) {
    return snapshot.docs.map((doc) => ClassModel.fromFirestore(doc)).toList();
  });
});

/// ✅ Move the provider OUTSIDE the class
final classNotifierProvider =
    StateNotifierProvider<ClassNotifier, AsyncValue<void>>(
        (ref) => ClassNotifier());

/// Notifier for modifying class data (ADD/UPDATE CLASSES)
class ClassNotifier extends StateNotifier<AsyncValue<void>> {
  ClassNotifier() : super(const AsyncValue.data(null));

  Future<void> addClass({
    required String name,
    required String description,
    required List<String> locations,
    required List<String> instructors,
    String? classLogoUrl,
  }) async {
    final classRef = FirebaseFirestore.instance
        .collection('businesses')
        .doc(
            'courthouse_club_fitness') // ✅ Make sure this is dynamic in real use
        .collection('classes')
        .doc();

    // ✅ Store instructors inside the class document
    await classRef.set({
      "name": name,
      "description": description,
      "locations": locations,
      "instructors": instructors, // ✅ Add instructors to class
      "classLogoUrl": classLogoUrl ?? '',
      "subRequested": false,
      "attendanceTracking": [],
    });

    // ✅ Also update each instructor's document to include this class
    final lookup = EmailAliasLookup();
    for (var instructorEmail in instructors) {
      final instructorRef = await lookup.resolveUserDocRefForEmail(instructorEmail.toLowerCase());
      // TODO: remove legacy fallback once dualWriteDuringMigration=false

      await instructorRef.update({
        "classesTaught": FieldValue.arrayUnion([name]), // ✅ Add class name
        "isInstructor": true, // ✅ Ensure instructor flag is set
      });
    }
  }

  /// Function to update class attendance count
  Future<void> updateAttendance(String classId, int attendees) async {
    await classCollection.doc(classId).update({
      'attendees': attendees,
    });
  }

  Future<void> removeInstructorFromClass(
      String instructorEmail, String className) async {
    final lookup = EmailAliasLookup();
    final instructorRef = await lookup.resolveUserDocRefForEmail(instructorEmail.toLowerCase());
    // TODO: remove legacy fallback once dualWriteDuringMigration=false

    final doc = await instructorRef.get();
    final classes = List<String>.from(doc.data()?['classesTaught'] ?? []);

    // Remove the class
    classes.remove(className);

    // Update Firestore
    await instructorRef.update({
      "classesTaught": classes,
      "isInstructor": classes.isEmpty ? false : true,
      // ✅ Remove instructor flag if no classes left
    });
  }

  /// Function to request a substitute
  Future<void> requestSubstitute(String classId) async {
    await classCollection.doc(classId).update({
      'subRequested': true,
      'status': 'sub_pending',
    });
  }

  /// Function to accept a sub request
  Future<void> acceptSubstitute(String classId, String subInstructorId) async {
    await classCollection.doc(classId).update({
      'subAcceptedBy': subInstructorId,
      'subRequested': false,
      'status': 'scheduled',
    });
  }
}

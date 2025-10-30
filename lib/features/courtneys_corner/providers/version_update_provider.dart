import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/user_provider.dart';

final needsUpdateProvider = StreamProvider<bool>((ref) {
  // Use userDataProvider for current user's data (UID-first approach)
  final userAsync = ref.watch(userDataProvider);
  
  return userAsync.when(
    data: (user) {
      if (user == null) return const Stream<bool>.empty();
      
      // Use UID for current user document
      final docRef = FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('authorized_users')
          .doc(user.id); // user.id is the UID
      
      return docRef.snapshots().map((doc) {
        return doc.data()?['needsUpdate'] == true;
      });
    },
    loading: () => const Stream<bool>.empty(),
    error: (_, __) => const Stream<bool>.empty(),
  );
});

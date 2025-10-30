import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/authorized_users_repo.dart';

class EmailAliasLookup {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String businessId = 'courthouse_club_fitness';

  /// Returns the UID for a given email (lowercased), or null if not found.
  /// Lookup order:
  ///   (a) /email_aliases/{emailLower}.uid
  ///   (b) authorized_users where primaryEmail == emailLower (limit 1)
  ///   (c) during migration ONLY: if legacy doc {emailLower} exists, allow fallback
  Future<String?> uidForEmail(String emailLower) async {
    final base = _db.collection('businesses').doc(businessId);

    // (a) alias doc
    final alias = await base.collection('email_aliases').doc(emailLower).get();
    if (alias.exists) {
      final uid = alias.data()?['uid'] as String?;
      if (uid != null && uid.isNotEmpty) return uid;
    }

    // (b) query by primaryEmail
    final q = await base
        .collection('authorized_users')
        .where('primaryEmail', isEqualTo: emailLower)
        .limit(1)
        .get();
    if (q.docs.isNotEmpty) {
      final uid = q.docs.first.data()['uid'];
      if (uid is String && uid.isNotEmpty) return uid;
    }

    // (c) last-resort: allow legacy fallback while we dual-write
    if (AuthorizedUsersRepo.dualWriteDuringMigration) {
      final legacy = await base.collection('authorized_users').doc(emailLower).get();
      if (legacy.exists) return null; // signal caller to fallback to legacy doc id
    }

    return null;
  }

  /// Convenience: resolve a doc ref for an email. If UID is found, returns {uid} doc.
  /// If not found and we're still migrating, returns the legacy {emailLower} doc.
  DocumentReference<Map<String, dynamic>> userDocRefForEmail(String emailLower) {
    final col = _db.collection('businesses').doc(businessId).collection('authorized_users');
    // NOTE: this synchronous helper cannot run async lookups. Prefer the async variant below.
    return col.doc(emailLower);
  }

  /// Async version that actually resolves the UID first.
  Future<DocumentReference<Map<String, dynamic>>> resolveUserDocRefForEmail(String emailLower) async {
    final col = _db.collection('businesses').doc(businessId).collection('authorized_users');
    final uid = await uidForEmail(emailLower);
    return col.doc(uid ?? emailLower); // temporary legacy fallback allowed only during migration
  }
}
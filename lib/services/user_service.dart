import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

class UserService {
  UserService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<AppUser?> streamCurrentUser() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return Stream<AppUser?>.value(null);
    }

    return _firestore.collection('users').doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        return null;
      }
      return AppUser.fromMap(snapshot.data(), uid);
    });
  }

  Future<void> updateProfile(Map<String, dynamic> updates) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'You must be signed in to update your profile.',
      );
    }

    final safeUpdates = Map<String, dynamic>.from(updates)
      ..remove('role')
      ..remove('verifiedSkills');

    if (safeUpdates['hrVisible'] == false) {
      final interests = await _firestore
          .collectionGroup('interests')
          .where('studentId', isEqualTo: uid)
          .get();
      for (var start = 0; start < interests.docs.length; start += 450) {
        final batch = _firestore.batch();
        for (final interest in interests.docs.skip(start).take(450)) {
          batch.delete(interest.reference);
        }
        await batch.commit();
      }
    }

    await _firestore
        .collection('users')
        .doc(uid)
        .set(safeUpdates, SetOptions(merge: true));
  }
}

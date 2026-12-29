import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/achievement_proof.dart';

class AchievementProofService {
  AchievementProofService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<void> addProof({
    required String ownerUid,
    required AchievementProofDraft proof,
  }) async {
    if (FirebaseAuth.instance.currentUser?.uid != ownerUid) {
      throw StateError('Only the student who owns this profile can add proof.');
    }
    final name = proof.name.trim();
    final certificateLink = proof.certificateLink.trim();
    final whatIDid = proof.whatIDid.trim();
    if (name.length < 2 ||
        name.length > 120 ||
        !isValidAchievementCertificateLink(certificateLink) ||
        whatIDid.length < 5 ||
        whatIDid.length > 2000) {
      throw const FormatException('Enter valid achievement proof details.');
    }
    await _firestore
        .collection('achievementProofs')
        .doc(ownerUid)
        .collection('items')
        .add(<String, dynamic>{
          'name': name,
          'date': Timestamp.fromDate(proof.date),
          'certificateLink': certificateLink,
          'whatIDid': whatIDid,
        });
  }

  Future<void> markCheckedByHr({
    required String hrUid,
    required String studentUid,
    required String achievementId,
  }) async {
    if (FirebaseAuth.instance.currentUser?.uid != hrUid) {
      throw StateError('Only the signed-in HR user can mark this proof.');
    }
    final reviewId = '${studentUid}_$achievementId';
    await _firestore
        .collection('achievementReviews')
        .doc(hrUid)
        .collection('items')
        .doc(reviewId)
        .set(<String, dynamic>{
          'studentUid': studentUid,
          'achievementId': achievementId,
          'checkedAt': FieldValue.serverTimestamp(),
        });
  }
}

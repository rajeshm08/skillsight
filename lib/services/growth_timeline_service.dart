import 'package:cloud_firestore/cloud_firestore.dart';

void appendGrowthAttemptToBatch({
  required FirebaseFirestore firestore,
  required WriteBatch batch,
  required String uid,
  required String skill,
  required int score,
}) {
  final attempt = firestore
      .collection('skillGrowth')
      .doc(uid)
      .collection('attempts')
      .doc();
  batch.set(attempt, <String, dynamic>{
    'skill': skill,
    'score': score,
    'date': FieldValue.serverTimestamp(),
  });
}

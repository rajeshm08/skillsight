import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

List<String> sanitizePublicProofInsights(List<String> insights) {
  final safeInsights = <String>[];
  for (final line in insights) {
    if (line == 'Where stuck: every run increased passed tests.') {
      continue;
    } else if (line.endsWith('(longest outstanding case).')) {
      safeInsights.add('Next to improve: a failing test case remains.');
    } else if (_isSafeInsightLine(line)) {
      safeInsights.add(line);
    }
    if (safeInsights.length == 4) {
      break;
    }
  }
  return safeInsights;
}

bool _isSafeInsightLine(String line) {
  const errorTypes =
      r'(?:indentation|zero-division|reference|assertion|operational|syntax|type|name|value|key|index|range|import)';
  const patterns = [
    r'^Solved in \d+ attempts?, \d+ min\.$',
    r'^Reached \d+(?:/\d+)? tests? after \d+ attempts?\.$',
    r'^Not enough saved runs for insights yet\.$',
    r'^More insights need at least two runs\.$',
    '^Errors: Fixed a $errorTypes error in (?:the next run|a later run)\\.\$',
    r'^Where stuck: every run increased passed tests\.$',
    r'^Where stuck: no increase for \d+ runs, \d+(?: min|s)\.$',
    r'^Next to improve: no saved tests remain failing\.$',
    '^Next to improve: resolve the current $errorTypes error\\.\$',
    r'^Next to improve: get more saved tests passing\.$',
    r'^Next to improve: pass more tests \(\d+/\d+\)\.$',
  ];
  return patterns.any((pattern) => RegExp(pattern).hasMatch(line));
}

class PublicProof {
  const PublicProof({
    required this.name,
    required this.skill,
    required this.score,
    required this.level,
    required this.insights,
    this.method,
    this.testDate,
    this.proctoringMode,
    this.proctorWarnings,
  });

  final String name;
  final String skill;
  final int score;
  final String level;
  final List<String> insights;
  final String? method;
  final DateTime? testDate;
  final String? proctoringMode;
  final int? proctorWarnings;

  factory PublicProof.fromMap(Map<String, dynamic> data) {
    const requiredKeys = {'name', 'skill', 'score', 'level', 'insights'};
    const allowedKeys = {
      ...requiredKeys,
      'method',
      'testDate',
      'proctoringMode',
      'proctorWarnings',
    };
    if (data.keys.toSet().difference(allowedKeys).isNotEmpty ||
        !data.keys.toSet().containsAll(requiredKeys)) {
      throw const FormatException('The public Proof Card has invalid fields.');
    }

    final name = data['name'];
    final skill = data['skill'];
    final score = data['score'];
    final level = data['level'];
    final insights = data['insights'];
    final method = data['method'];
    final rawTestDate = data['testDate'];
    final proctoringMode = data['proctoringMode'];
    final proctorWarnings = data['proctorWarnings'];
    if (name is! String ||
        skill is! String ||
        score is! int ||
        level is! String ||
        insights is! List ||
        !insights.every((line) => line is String) ||
        (method != null && method != 'practical' && method != 'mcq') ||
        (rawTestDate != null && rawTestDate is! Timestamp) ||
        (proctoringMode != null &&
            proctoringMode != 'camera_and_tab' &&
            proctoringMode != 'tab_only') ||
        (proctorWarnings != null &&
            (proctorWarnings is! int || proctorWarnings < 0))) {
      throw const FormatException('The public Proof Card has invalid data.');
    }

    return PublicProof(
      name: name,
      skill: skill,
      score: score,
      level: level,
      insights: sanitizePublicProofInsights(insights.cast<String>()),
      method: method is String ? method : null,
      testDate: rawTestDate is Timestamp ? rawTestDate.toDate() : null,
      proctoringMode: proctoringMode is String ? proctoringMode : null,
      proctorWarnings: proctorWarnings is int ? proctorWarnings : null,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'name': name,
    'skill': skill,
    'score': score,
    'level': level,
    'insights': insights,
    if (method != null) 'method': method,
    if (testDate != null) 'testDate': Timestamp.fromDate(testDate!),
    if (proctoringMode != null) 'proctoringMode': proctoringMode,
    if (proctorWarnings != null) 'proctorWarnings': proctorWarnings,
  };
}

class PublicProofService {
  PublicProofService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static bool isValidProofId(String id) =>
      RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(id);

  Future<String?> findShareId({
    required String ownerUid,
    required String resultDocumentId,
  }) async {
    final shares = await _ownerShares(ownerUid)
        .where('resultId', isEqualTo: resultDocumentId)
        .limit(1)
        .get();
    return shares.docs.isEmpty ? null : shares.docs.first.id;
  }

  Future<String> createShare({
    required String ownerUid,
    required String resultDocumentId,
    required String skill,
    required int score,
    required String level,
    required String method,
    DateTime? testDate,
    String? proctoringMode,
    required int proctorWarnings,
    required List<String> insights,
  }) async {
    if (FirebaseAuth.instance.currentUser?.uid != ownerUid) {
      throw StateError(
        'Only the student who owns this Proof Card can share it.',
      );
    }

    final profile = await _firestore.collection('users').doc(ownerUid).get();
    final profileData = profile.data();
    if (profileData?['role'] != 'student') {
      throw StateError('Only student accounts can share a Proof Card.');
    }
    final rawName = profileData?['name'];
    if (rawName is! String || rawName.trim().isEmpty) {
      throw StateError('Add your name to your profile before sharing.');
    }
    final name = rawName;
    final safeInsights = sanitizePublicProofInsights(insights);
    final shareableProctoringMode = switch (proctoringMode) {
      'camera_and_tab' => 'camera_and_tab',
      'tab_only' => 'tab_only',
      _ => null,
    };
    if (name.length > 100 ||
        skill.trim().isEmpty ||
        skill.length > 80 ||
        score < 0 ||
        score > 100 ||
        level.trim().isEmpty ||
        level.length > 30 ||
        (method != 'practical' && method != 'mcq') ||
        proctorWarnings < 0 ||
        safeInsights.isEmpty ||
        safeInsights.length > 4 ||
        safeInsights.any((line) => line.length > 240)) {
      throw StateError('This Proof Card has details that cannot be shared.');
    }

    final proofReference = _firestore.collection('publicProofs').doc();
    final ownerReference = _ownerShares(ownerUid).doc(proofReference.id);
    final proof = PublicProof(
      name: name,
      skill: skill,
      score: score,
      level: level,
      insights: List<String>.unmodifiable(safeInsights),
      method: method,
      testDate: testDate,
      proctoringMode: shareableProctoringMode,
      proctorWarnings: shareableProctoringMode != null || proctorWarnings > 0
          ? proctorWarnings
          : null,
    );
    final batch = _firestore.batch()
      ..set(ownerReference, <String, dynamic>{'resultId': resultDocumentId})
      ..set(proofReference, proof.toMap());
    await batch.commit();
    return proofReference.id;
  }

  Future<void> stopSharing({
    required String ownerUid,
    required String proofId,
  }) async {
    final batch = _firestore.batch()
      ..delete(_firestore.collection('publicProofs').doc(proofId))
      ..delete(_ownerShares(ownerUid).doc(proofId));
    await batch.commit();
  }

  Future<PublicProof?> getPublicProof(String proofId) async {
    if (!isValidProofId(proofId)) {
      return null;
    }
    final snapshot = await _firestore
        .collection('publicProofs')
        .doc(proofId)
        .get();
    final data = snapshot.data();
    return data == null ? null : PublicProof.fromMap(data);
  }

  CollectionReference<Map<String, dynamic>> _ownerShares(String ownerUid) =>
      _firestore
          .collection('publicProofOwners')
          .doc(ownerUid)
          .collection('proofs');
}

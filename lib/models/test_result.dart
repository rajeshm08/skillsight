// ignore_for_file: annotate_overrides

import 'package:cloud_firestore/cloud_firestore.dart';

import 'test_evidence.dart';

export 'test_evidence.dart' show CodeAttempt;

class TestResult implements TestEvidence {
  const TestResult({
    required this.documentId,
    required this.uid,
    required this.skill,
    this.method = 'mcq',
    required this.mcqScore,
    required this.codeScore,
    this.practicalScore,
    this.attemptTestCount,
    required this.explainScore,
    required this.explainStatus,
    required this.total,
    required this.level,
    required this.attempts,
    required this.pasteCount,
    required this.questions,
    required this.answers,
    required this.feedback,
    required this.journeySummary,
    required this.createdAt,
    this.proctoringMode = 'not_recorded',
    this.proctorWarnings = 0,
    this.helpHintsUsed,
    this.allTestsPassed,
  });

  final String documentId;
  final String uid;
  final String skill;
  final String method;
  final int mcqScore;
  final int codeScore;
  final int? practicalScore;
  final int? attemptTestCount;
  final int? explainScore;
  final String explainStatus;
  final int total;
  final String level;
  final List<CodeAttempt> attempts;
  final int pasteCount;
  @override
  int? get testCount => attemptTestCount ?? 6;
  final List<String> questions;
  final List<String> answers;
  final String feedback;
  final String journeySummary;
  final DateTime? createdAt;
  @override
  final String proctoringMode;
  @override
  final int proctorWarnings;
  @override
  final List<String>? helpHintsUsed;
  @override
  final bool? allTestsPassed;

  factory TestResult.fromMap(Map<String, dynamic>? map, String documentId) {
    final data = map ?? <String, dynamic>{};
    final rawAttempts = data['attempts'];
    final rawCreatedAt = data['createdAt'];
    final skill = parseString(data['skill'], fallback: 'JavaScript');
    final explainStatus = parseString(
      data['explainStatus'],
      fallback: data['method'] == 'mcq' || data['explainScore'] == null
          ? 'not_scored'
          : 'scored',
    );

    return TestResult(
      documentId: documentId,
      uid: parseString(data['uid']),
      skill: skill,
      method: parseString(
        data['method'],
        fallback: skill == 'JavaScript' ? 'practical' : 'mcq',
      ),
      mcqScore: parseInt(data['mcqScore']),
      codeScore: parseInt(data['codeScore']),
      practicalScore: _parseNullableInt(data['practicalScore']),
      attemptTestCount: _parseNullableInt(data['testCount']),
      explainScore: explainStatus == 'not_scored'
          ? null
          : _parseNullableInt(data['explainScore']),
      explainStatus: explainStatus,
      total: parseInt(data['total']),
      level: parseString(data['level'], fallback: 'Beginner'),
      attempts: rawAttempts is List
          ? rawAttempts
                .whereType<Map>()
                .map(
                  (attempt) =>
                      CodeAttempt.fromMap(Map<String, dynamic>.from(attempt)),
                )
                .toList()
          : <CodeAttempt>[],
      pasteCount: parseInt(data['pasteCount']),
      questions: parseStringList(data['questions']),
      answers: parseStringList(data['answers']),
      feedback: parseString(data['feedback']),
      journeySummary: parseString(data['journeySummary']),
      createdAt: parseTimestamp(rawCreatedAt),
      proctoringMode: parseString(
        data['proctoringMode'],
        fallback: 'not_recorded',
      ),
      proctorWarnings: parseInt(data['proctorWarnings']),
      helpHintsUsed: data['helpHintsUsed'] is List
          ? parseStringList(data['helpHintsUsed'])
          : null,
      allTestsPassed: data['allTestsPassed'] is bool
          ? data['allTestsPassed'] as bool
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'skill': skill,
      'method': method,
      'mcqScore': mcqScore,
      'codeScore': codeScore,
      if (practicalScore != null) 'practicalScore': practicalScore,
      if (attemptTestCount != null) 'testCount': attemptTestCount,
      if (explainScore != null) 'explainScore': explainScore,
      'explainStatus': explainStatus,
      'total': total,
      'level': level,
      'attempts': attempts.map((attempt) => attempt.toMap()).toList(),
      'pasteCount': pasteCount,
      'questions': questions,
      'answers': answers,
      'feedback': feedback,
      'journeySummary': journeySummary,
      'proctoringMode': proctoringMode,
      'proctorWarnings': proctorWarnings,
      if (helpHintsUsed != null) 'helpHintsUsed': helpHintsUsed,
      if (allTestsPassed != null) 'allTestsPassed': allTestsPassed,
      if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
    };
  }

  static int? _parseNullableInt(dynamic value) {
    if (value is num) {
      return value.round();
    }
    return int.tryParse(value?.toString() ?? '');
  }
}

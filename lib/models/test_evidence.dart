import 'package:cloud_firestore/cloud_firestore.dart';

abstract class TestEvidence {
  String get documentId;
  String get uid;
  String get skill;
  int? get mcqScore;
  int get codeScore;
  int? get explainScore;
  String get explainStatus;
  int? get total;
  String? get level;
  List<CodeAttempt> get attempts;
  int get pasteCount;
  int? get testCount;
  List<String> get questions;
  List<String> get answers;
  String get feedback;
  String get journeySummary;
  DateTime? get createdAt;
}

class CodeAttempt {
  const CodeAttempt({
    required this.code,
    required this.seconds,
    required this.passedCount,
    required this.errorText,
  });

  final String code;
  final int seconds;
  final int passedCount;
  final String errorText;

  factory CodeAttempt.fromMap(Map<String, dynamic>? map) {
    final data = map ?? <String, dynamic>{};
    return CodeAttempt(
      code: data['code'] is String ? data['code'] as String : '',
      seconds: parseInt(data['seconds']),
      passedCount: parseInt(data['passedCount']),
      errorText:
          data['errorText'] is String ? data['errorText'] as String : '',
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'code': code,
      'seconds': seconds,
      'passedCount': passedCount,
      'errorText': errorText,
    };
  }
}

int parseInt(dynamic value) {
  if (value is num) {
    return value.round();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String parseString(dynamic value, {String fallback = ''}) {
  return value is String && value.isNotEmpty ? value : fallback;
}

List<String> parseStringList(dynamic value) {
  if (value is! List) {
    return <String>[];
  }
  return value.whereType<String>().toList();
}

DateTime? parseTimestamp(dynamic value) {
  return value is Timestamp ? value.toDate() : null;
}

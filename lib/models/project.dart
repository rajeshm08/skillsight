import 'package:cloud_firestore/cloud_firestore.dart';

class Project {
  const Project({
    required this.id,
    required this.hrId,
    required this.title,
    required this.description,
    required this.requiredSkills,
    required this.deadline,
    this.isChallenge = false,
  });

  final String id;
  final String hrId;
  final String title;
  final String description;
  final List<String> requiredSkills;
  final DateTime deadline;
  final bool isChallenge;

  factory Project.fromMap(Map<String, dynamic>? map, String id) {
    final project = tryFromMap(map, id);
    if (project == null) {
      throw FormatException(
        'Project $id is missing a valid title or deadline.',
      );
    }
    return project;
  }

  static Project? tryFromMap(Map<String, dynamic>? map, String id) {
    if (map == null) {
      return null;
    }
    final title = map['title'];
    final deadline = _parseDate(map['deadline']);
    if (title is! String || title.trim().isEmpty || deadline == null) {
      return null;
    }
    final rawSkills = map['requiredSkills'];
    return Project(
      id: id,
      hrId: map['hrId'] is String ? map['hrId'] as String : '',
      title: title,
      description: map['description'] is String
          ? map['description'] as String
          : '',
      requiredSkills: rawSkills is List
          ? rawSkills.whereType<String>().toList()
          : <String>[],
      deadline: deadline,
      isChallenge: map['isChallenge'] == true,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      final date = DateTime.tryParse(value);
      if (date != null) {
        return date;
      }
    }
    return null;
  }
}

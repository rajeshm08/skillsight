import 'package:cloud_firestore/cloud_firestore.dart';

class Project {
  const Project({
    required this.id,
    required this.hrId,
    required this.title,
    required this.description,
    required this.requiredSkills,
    required this.deadline,
  });

  final String id;
  final String hrId;
  final String title;
  final String description;
  final List<String> requiredSkills;
  final DateTime deadline;

  factory Project.fromMap(Map<String, dynamic>? map, String id) {
    final data = map ?? <String, dynamic>{};
    final rawSkills = data['requiredSkills'];
    return Project(
      id: id,
      hrId: _requiredString(data['hrId'], 'hrId'),
      title: _requiredString(data['title'], 'title'),
      description: _requiredString(data['description'], 'description'),
      requiredSkills: rawSkills is List
          ? rawSkills.whereType<String>().toList()
          : throw const FormatException(
              'Project requiredSkills must be a list.',
            ),
      deadline: _requiredDate(data['deadline']),
    );
  }

  static String _requiredString(dynamic value, String field) {
    if (value is String && value.trim().isNotEmpty) {
      return value;
    }
    throw FormatException('Project $field is missing or invalid.');
  }

  static DateTime _requiredDate(dynamic value) {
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
    throw const FormatException('Project deadline is missing or invalid.');
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

const skillPassportSections = <String>{
  'skills',
  'projects',
  'achievements',
  'growth',
};

class PublicSkillPassport {
  const PublicSkillPassport({required this.name, required this.sections});

  final String name;
  final List<String> sections;

  factory PublicSkillPassport.fromMap(Map<String, dynamic> data) {
    if (data.keys.toSet().difference({'name', 'sections'}).isNotEmpty ||
        !data.keys.toSet().containsAll({'name', 'sections'})) {
      throw const FormatException(
        'The public Skill Passport has invalid fields.',
      );
    }
    final name = data['name'];
    final sections = data['sections'];
    if (name is! String ||
        name.trim().isEmpty ||
        sections is! List ||
        sections.isEmpty ||
        sections.length > skillPassportSections.length ||
        sections.any(
          (section) =>
              section is! String || !skillPassportSections.contains(section),
        ) ||
        sections.toSet().length != sections.length) {
      throw const FormatException(
        'The public Skill Passport has invalid data.',
      );
    }
    return PublicSkillPassport(
      name: name,
      sections: List<String>.unmodifiable(sections.cast<String>()),
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'name': name,
    'sections': sections,
  };
}

class SkillPassportItem {
  const SkillPassportItem({
    required this.section,
    required this.sourceId,
    this.skill,
    this.score,
    this.level,
    this.method,
    this.link,
    this.name,
    this.date,
  });

  final String section;
  final String sourceId;
  final String? skill;
  final int? score;
  final String? level;
  final String? method;
  final String? link;
  final String? name;
  final DateTime? date;

  factory SkillPassportItem.fromMap(Map<String, dynamic> data) {
    final section = data['section'];
    if (section is! String || !skillPassportSections.contains(section)) {
      throw const FormatException(
        'The Skill Passport item has an invalid section.',
      );
    }

    final expectedKeys = switch (section) {
      'skills' => {'section', 'sourceId', 'skill', 'score', 'level', 'method'},
      'projects' => {'section', 'sourceId', 'link', 'score'},
      'achievements' => {'section', 'sourceId', 'name', 'date'},
      'growth' => {'section', 'sourceId', 'skill', 'score', 'date'},
      _ => const <String>{},
    };
    if (data.keys.length != expectedKeys.length ||
        !expectedKeys.every(data.containsKey)) {
      throw const FormatException(
        'The Skill Passport item has invalid fields.',
      );
    }

    final sourceId = data['sourceId'];
    final skill = data['skill'];
    final score = data['score'];
    final level = data['level'];
    final method = data['method'];
    final link = data['link'];
    final name = data['name'];
    final rawDate = data['date'];
    final date = rawDate is Timestamp
        ? rawDate.toDate()
        : rawDate is DateTime
        ? rawDate
        : null;
    if (sourceId is! String ||
        sourceId.trim().isEmpty ||
        (section == 'skills' &&
            (skill is! String ||
                score is! int ||
                score < 0 ||
                score > 100 ||
                level is! String ||
                method is! String ||
                (method != 'practical' && method != 'mcq'))) ||
        (section == 'projects' &&
            (link is! String || score is! int || score < 70 || score > 100)) ||
        (section == 'achievements' &&
            (name is! String || name.trim().isEmpty || date == null)) ||
        (section == 'growth' &&
            (skill is! String ||
                score is! int ||
                score < 0 ||
                score > 100 ||
                date == null))) {
      throw const FormatException('The Skill Passport item has invalid data.');
    }

    return SkillPassportItem(
      section: section,
      sourceId: sourceId,
      skill: skill is String ? skill : null,
      score: score is int ? score : null,
      level: level is String ? level : null,
      method: method is String ? method : null,
      link: link is String ? link : null,
      name: name is String ? name : null,
      date: date,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'section': section,
    'sourceId': sourceId,
    if (skill != null) 'skill': skill,
    if (score != null) 'score': score,
    if (level != null) 'level': level,
    if (method != null) 'method': method,
    if (link != null) 'link': link,
    if (name != null) 'name': name,
    if (date != null) 'date': Timestamp.fromDate(date!),
  };
}

class SkillPassportSnapshot {
  const SkillPassportSnapshot({required this.passport, required this.items});

  final PublicSkillPassport passport;
  final List<SkillPassportItem> items;
}

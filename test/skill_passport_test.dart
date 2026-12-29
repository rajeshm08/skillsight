import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/skill_passport.dart';

void main() {
  test('passport root round-trips selected sections only', () {
    const passport = PublicSkillPassport(
      name: 'Ada Student',
      sections: ['skills', 'growth'],
    );

    final map = passport.toMap();
    final restored = PublicSkillPassport.fromMap(map);

    expect(map.keys.toSet(), {'name', 'sections'});
    expect(restored.name, 'Ada Student');
    expect(restored.sections, ['skills', 'growth']);
  });

  test('passport rejects invalid sections and private fields', () {
    expect(
      () => PublicSkillPassport.fromMap({
        'name': 'Ada',
        'sections': ['skills', 'skills'],
      }),
      throwsFormatException,
    );
    expect(
      () => PublicSkillPassport.fromMap({
        'name': 'Ada',
        'sections': ['skills'],
        'email': 'private@example.test',
      }),
      throwsFormatException,
    );
  });

  test('skill items include result metadata but no answers or code', () {
    const item = SkillPassportItem(
      section: 'skills',
      sourceId: 'student_python',
      skill: 'Python',
      score: 82,
      level: 'Strong',
      method: 'mcq',
    );

    final map = item.toMap();
    final restored = SkillPassportItem.fromMap(map);

    expect(map.keys.toSet(), {
      'section',
      'sourceId',
      'skill',
      'score',
      'level',
      'method',
    });
    expect(map.keys, isNot(contains('answers')));
    expect(map.keys, isNot(contains('code')));
    expect(restored.score, 82);
  });

  test('achievement items expose only name and date as public evidence', () {
    final item = SkillPassportItem(
      section: 'achievements',
      sourceId: 'achievement-record-001',
      name: 'Campus Hackathon',
      date: DateTime.utc(2026, 2, 1),
    );

    final map = item.toMap();
    final restored = SkillPassportItem.fromMap(map);

    expect(map.keys.toSet(), {'section', 'sourceId', 'name', 'date'});
    expect(map['date'], isA<Timestamp>());
    expect(restored.name, 'Campus Hackathon');
    expect(map.keys, isNot(contains('certificateLink')));
    expect(map.keys, isNot(contains('whatIDid')));
  });

  test('rejects malformed or unexpected passport item fields', () {
    expect(
      () => SkillPassportItem.fromMap({
        'section': 'projects',
        'sourceId': 'project-attempt-01',
        'link': 'https://github.com/student/project',
        'score': 95,
        'email': 'private@example.test',
      }),
      throwsFormatException,
    );
    expect(
      () => SkillPassportItem.fromMap({
        'section': 'growth',
        'sourceId': 'growth-record-001',
        'skill': 'SQL',
        'score': 101,
        'date': Timestamp.fromDate(DateTime.utc(2026)),
      }),
      throwsFormatException,
    );
  });
}

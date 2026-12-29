import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/growth_timeline.dart';

void main() {
  group('Growth timeline', () {
    test('groups recorded attempts by skill and sorts by date', () {
      final attempts = [
        GrowthAttempt(skill: 'Python', score: 80, date: DateTime.utc(2026, 2)),
        GrowthAttempt(skill: 'SQL', score: 60, date: DateTime.utc(2026, 1)),
        GrowthAttempt(skill: 'Python', score: 40, date: DateTime.utc(2026, 1)),
      ];

      final grouped = groupGrowthAttempts(attempts);

      expect(grouped.keys, containsAll(['Python', 'SQL']));
      expect(grouped['Python']!.map((attempt) => attempt.score), [40, 80]);
      expect(grouped['SQL']!.single.score, 60);
    });

    test('parses one actual attempt without creating extra history', () {
      final attempt = GrowthAttempt.fromMap({
        'skill': 'Python',
        'score': 72,
        'date': Timestamp.fromDate(DateTime.utc(2026, 2, 3)),
      });

      expect(attempt.skill, 'Python');
      expect(attempt.score, 72);
      expect(formatGrowthDate(attempt.date), '2026-02-03');
      expect(groupGrowthAttempts([attempt])['Python'], [attempt]);
    });

    test('rejects invalid scores and missing dates', () {
      expect(
        () => GrowthAttempt.fromMap({
          'skill': 'Python',
          'score': 101,
          'date': DateTime.utc(2026),
        }),
        throwsFormatException,
      );
      expect(
        () => GrowthAttempt.fromMap({'skill': 'Python', 'score': 80}),
        throwsFormatException,
      );
    });
  });
}

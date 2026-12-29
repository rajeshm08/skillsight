import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/growth_timeline.dart';
import 'package:skillsight/domain/hr_student_insights.dart';
import 'package:skillsight/models/app_user.dart';

void main() {
  test('uses the highest saved verified score without extrapolating', () {
    final lines = buildHrStudentInsights(
      verifiedSkills: [_skill('JavaScript', 82), _skill('Python', 67)],
      growthAttempts: const [],
      explainedProjectCount: 0,
      selfReportedAchievementCount: 0,
    );

    expect(lines, ['Highest verified skill: JavaScript (82/100).']);
  });

  test('describes a score increase from dated growth records', () {
    final lines = buildHrStudentInsights(
      verifiedSkills: const [],
      growthAttempts: [
        _attempt('SQL', 35, DateTime(2026, 1, 1)),
        _attempt('SQL', 74, DateTime(2026, 2, 1)),
      ],
      explainedProjectCount: 0,
      selfReportedAchievementCount: 0,
    );

    expect(lines, ['Recorded score increase for SQL: 35 to 74 by attempt 2.']);
  });

  test('reports an actual increase even if a later score is lower', () {
    final lines = buildHrStudentInsights(
      verifiedSkills: const [],
      growthAttempts: [
        _attempt('SQL', 35, DateTime(2026, 1, 1)),
        _attempt('SQL', 74, DateTime(2026, 2, 1)),
        _attempt('SQL', 42, DateTime(2026, 3, 1)),
      ],
      explainedProjectCount: 0,
      selfReportedAchievementCount: 0,
    );

    expect(lines, ['Recorded score increase for SQL: 35 to 74 by attempt 2.']);
  });

  test('one saved growth attempt is stated without claiming progress', () {
    final lines = buildHrStudentInsights(
      verifiedSkills: const [],
      growthAttempts: [_attempt('Python', 60, DateTime(2026, 1, 1))],
      explainedProjectCount: 0,
      selfReportedAchievementCount: 0,
    );

    expect(lines.single, 'Growth history: 1 recorded attempt across 1 skill.');
  });

  test('reports earned viva and labels achievements self-reported', () {
    final lines = buildHrStudentInsights(
      verifiedSkills: [_skill('Flutter/Dart', 91)],
      growthAttempts: const [],
      explainedProjectCount: 2,
      selfReportedAchievementCount: 1,
    );

    expect(lines, [
      'Highest verified skill: Flutter/Dart (91/100).',
      'Explained on 2 projects; 1 self-reported achievement.',
    ]);
  });

  test('never emits more than three evidence lines', () {
    final lines = buildHrStudentInsights(
      verifiedSkills: [_skill('JavaScript', 90)],
      growthAttempts: [
        _attempt('JavaScript', 60, DateTime(2026, 1, 1)),
        _attempt('JavaScript', 90, DateTime(2026, 2, 1)),
      ],
      explainedProjectCount: 1,
      selfReportedAchievementCount: 4,
    );

    expect(lines, hasLength(3));
    expect(lines.last, 'Explained on 1 project; 4 self-reported achievements.');
  });

  test('states when no evidence has been saved', () {
    expect(
      buildHrStudentInsights(
        verifiedSkills: const [],
        growthAttempts: const [],
        explainedProjectCount: 0,
        selfReportedAchievementCount: 0,
      ),
      ['No saved skill, growth, viva, or achievement evidence yet.'],
    );
  });
}

VerifiedSkill _skill(String skill, int score) =>
    VerifiedSkill(skill: skill, score: score, level: 'Strong', method: 'mcq');

GrowthAttempt _attempt(String skill, int score, DateTime date) =>
    GrowthAttempt(skill: skill, score: score, date: date);

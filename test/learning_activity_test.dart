import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/learning_activity.dart';

void main() {
  group('Learning activity summary', () {
    test('counts active days and totals by activity type', () {
      final summary = LearningActivitySummary.fromDays(<LearningActivityDay>[
        LearningActivityDay(
          date: DateTime(2026, 5, 2),
          counts: <LearningActivityType, int>{
            LearningActivityType.studyPractice: 2,
            LearningActivityType.skillTest: 1,
            LearningActivityType.reverseViva: 0,
            LearningActivityType.beyondCoding: 0,
            LearningActivityType.projectViva: 0,
          },
        ),
        LearningActivityDay(
          date: DateTime(2026, 5, 3),
          counts: <LearningActivityType, int>{
            LearningActivityType.studyPractice: 0,
            LearningActivityType.skillTest: 0,
            LearningActivityType.reverseViva: 1,
            LearningActivityType.beyondCoding: 0,
            LearningActivityType.projectViva: 0,
          },
        ),
      ], today: DateTime(2026, 5, 3));

      expect(summary.activeDays, 2);
      expect(summary.totals[LearningActivityType.studyPractice], 2);
      expect(summary.totals[LearningActivityType.skillTest], 1);
      expect(summary.totals[LearningActivityType.reverseViva], 1);
      expect(summary.totals[LearningActivityType.projectViva], 0);
      expect(summary.currentStreak, 2);
    });

    test('keeps yesterday active streak current when today is still empty', () {
      final summary = LearningActivitySummary.fromDays(<LearningActivityDay>[
        LearningActivityDay(
          date: DateTime(2026, 5, 1),
          counts: <LearningActivityType, int>{
            for (final type in LearningActivityType.values)
              type: type == LearningActivityType.skillTest ? 1 : 0,
          },
        ),
        LearningActivityDay(
          date: DateTime(2026, 5, 2),
          counts: <LearningActivityType, int>{
            for (final type in LearningActivityType.values) type: 0,
          },
        ),
      ], today: DateTime(2026, 5, 2));

      expect(summary.activeDays, 1);
      expect(summary.currentStreak, 1);
    });

    test('breaks the current streak after an inactive day', () {
      final summary = LearningActivitySummary.fromDays(<LearningActivityDay>[
        LearningActivityDay(
          date: DateTime(2026, 4, 29),
          counts: <LearningActivityType, int>{
            for (final type in LearningActivityType.values) type: 1,
          },
        ),
        LearningActivityDay(
          date: DateTime(2026, 5, 1),
          counts: <LearningActivityType, int>{
            for (final type in LearningActivityType.values) type: 1,
          },
        ),
      ], today: DateTime(2026, 5, 1));

      expect(summary.currentStreak, 1);
    });
  });
}

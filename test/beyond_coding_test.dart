import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/beyond_coding.dart';

void main() {
  group('Beyond Coding scenarios', () {
    test('each area has five unambiguous, complete static questions', () {
      expect(
        beyondCodingQuestions.keys.toSet(),
        BeyondCodingArea.values.toSet(),
      );
      for (final area in BeyondCodingArea.values) {
        final questions = beyondCodingQuestions[area]!;
        expect(questions, hasLength(5), reason: area.label);
        for (final question in questions) {
          expect(question.prompt.trim(), isNotEmpty);
          expect(question.options, hasLength(4));
          expect(question.options.toSet(), hasLength(4));
          expect(question.answerIndex, inInclusiveRange(0, 3));
          expect(question.explanation.trim(), isNotEmpty);
        }
      }
    });

    test('scores are deterministic and require all answers', () {
      final questions = beyondCodingQuestions[BeyondCodingArea.design]!;
      final allCorrect = questions
          .map((question) => question.answerIndex)
          .toList();
      final oneIncorrect = List<int?>.from(allCorrect)
        ..[0] = (allCorrect[0] + 1) % 4;

      expect(scoreBeyondCoding(BeyondCodingArea.design, allCorrect), 100);
      expect(scoreBeyondCoding(BeyondCodingArea.design, oneIncorrect), 80);
      expect(earnsBeyondCodingBadge(80), isTrue);
      expect(earnsBeyondCodingBadge(60), isFalse);
      expect(
        () => scoreBeyondCoding(BeyondCodingArea.design, [0, 1]),
        throwsArgumentError,
      );
    });

    test('parses only saved area scores and dates', () {
      final date = DateTime.utc(2026, 12, 29);
      final result = BeyondCodingResult.fromMap({
        'area': 'communication',
        'score': 80,
        'date': Timestamp.fromDate(date),
      });

      expect(result.area, BeyondCodingArea.communication);
      expect(result.score, 80);
      expect(result.date.isAtSameMomentAs(date), isTrue);
    });
  });
}

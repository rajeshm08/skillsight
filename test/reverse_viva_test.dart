import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/reverse_viva.dart';

void main() {
  test('Reverse Viva contains five single-bug questions with four reasons', () {
    expect(reverseVivaQuestions, hasLength(5));
    for (final question in reverseVivaQuestions) {
      expect(
        question.buggyLine,
        inInclusiveRange(0, question.lines.length - 1),
      );
      expect(question.reasons, hasLength(4));
      expect(question.correctReason, inInclusiveRange(0, 3));
      expect(question.explanation, isNotEmpty);
      expect(question.fixExample, isNotEmpty);
    }
  });

  test('Reverse Viva scores line and reason independently', () {
    final score = scoreReverseViva(
      selectedLines: reverseVivaQuestions.map((question) => question.buggyLine),
      selectedReasons: reverseVivaQuestions.map(
        (question) => question.correctReason,
      ),
    );

    expect(score.lineCorrectCount, 5);
    expect(score.reasonCorrectCount, 5);
    expect(score.score, 100);
  });

  test('Reverse Viva awards partial credit by correct selections', () {
    final score = scoreReverseViva(
      selectedLines: <int>[
        ...reverseVivaQuestions.take(3).map((question) => question.buggyLine),
        0,
        0,
      ],
      selectedReasons: reverseVivaQuestions.map(
        (question) => question.correctReason,
      ),
    );

    expect(score.lineCorrectCount, 3);
    expect(score.reasonCorrectCount, 5);
    expect(score.score, 80);
  });
}

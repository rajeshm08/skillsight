import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/data/seed.dart';
import 'package:skillsight/domain/mcq_answer_review.dart';

void main() {
  group('MCQ answer review', () {
    test('resolves saved indices to option text and correctness', () {
      final question = mcqSkillTests
          .firstWhere((test) => test.skill == 'Python')
          .questions
          .first;
      final answers = reviewSavedMcqAnswers(
        skill: 'Python',
        questions: [question.question],
        answers: ['0'],
      );

      expect(answers.single.answerText, 'function');
      expect(answers.single.isCorrect, isFalse);
    });

    test('resolves the selected correct option for JavaScript', () {
      final question = javascriptMcqs.first;
      final answers = reviewSavedMcqAnswers(
        skill: 'JavaScript',
        questions: [question.question],
        answers: [question.correctIndex.toString()],
      );

      expect(answers.single.answerText, 'object');
      expect(answers.single.isCorrect, isTrue);
    });

    test('keeps old or unmatched answer records readable without guessing', () {
      final answers = reviewSavedMcqAnswers(
        skill: 'Python',
        questions: const ['Question from an older test version'],
        answers: const ['2'],
      );

      expect(
        answers.single.answerText,
        'Saved choice 3; option text unavailable',
      );
      expect(answers.single.isCorrect, isNull);
    });

    test('handles missing answers without indexing errors', () {
      final question = mcqSkillTests
          .firstWhere((test) => test.skill == 'SQL')
          .questions
          .first;
      final answers = reviewSavedMcqAnswers(
        skill: 'SQL',
        questions: [question.question],
        answers: const [],
      );

      expect(answers.single.answerText, 'No saved answer');
      expect(answers.single.isCorrect, isNull);
    });
  });
}

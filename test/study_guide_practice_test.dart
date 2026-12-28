import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/career_data.dart';
import 'package:skillsight/domain/study_guide_practice.dart';

void main() {
  test(
    'each guide skill has three topics and at least 15 offline questions',
    () {
      for (final entry in studyGuideEntries) {
        final topics = studyGuideTopicLessons[entry.skill]!;
        expect(topics, hasLength(3), reason: entry.skill);
        expect(
          topics.expand((topic) => topic.questions),
          hasLength(greaterThanOrEqualTo(15)),
          reason: entry.skill,
        );
        for (final question in topics.expand((topic) => topic.questions)) {
          expect(question.options, hasLength(4), reason: question.question);
          expect(
            question.options.toSet(),
            hasLength(4),
            reason: question.question,
          );
          expect(question.answerIndex, inInclusiveRange(0, 3));
          expect(question.explanation, isNotEmpty);
        }
      }
    },
  );

  test('strict validation drops invalid and recently asked questions', () {
    final questions = validateAndShuffleStudyQuestions(
      [
        _question('Valid?', ['A', 'B', 'C', 'D'], 2, 'Because C is right.'),
        _question(
          'Duplicate options?',
          ['A', 'A', 'C', 'D'],
          0,
          'Bad options.',
        ),
        _question('Invalid index?', ['A', 'B', 'C', 'D'], 4, 'Bad index.'),
        _question('No explanation?', ['A', 'B', 'C', 'D'], 0, ''),
        _question('Already asked?', ['A', 'B', 'C', 'D'], 0, 'Repeated.'),
      ],
      recentlyAsked: const ['Already asked?'],
      random: Random(1),
    );

    expect(questions, hasLength(1));
    expect(questions.single.options, hasLength(4));
    expect(questions.single.options[questions.single.answerIndex], 'C');
  });

  test('shuffling options keeps the correct answer attached to its option', () {
    final questions = validateAndShuffleStudyQuestions([
      _question('Question?', ['A', 'B', 'C', 'D'], 2, 'C is correct.'),
    ], random: Random(7));

    expect(questions.single.options, isNot(['A', 'B', 'C', 'D']));
    expect(questions.single.options[questions.single.answerIndex], 'C');
  });

  test('offline fallback returns five random, non-recent questions', () {
    const skill = 'Python';
    final bank = studyGuideTopicLessons[skill]!
        .expand((topic) => topic.questions)
        .toList();
    final recent = bank.take(6).map((question) => question.question).toList();
    final questions = fallbackStudyQuestions(
      skill,
      recentlyAsked: recent,
      random: Random(8),
    );

    expect(questions, hasLength(5));
    expect(
      questions.map((question) => question.question).toSet(),
      hasLength(5),
    );
    expect(
      questions.any((question) => recent.contains(question.question)),
      isFalse,
    );
    for (final question in questions) {
      expect(question.options[question.answerIndex], question.correctAnswer);
    }
  });
}

Map<String, Object?> _question(
  String question,
  List<String> options,
  int answerIndex,
  String explanation,
) => <String, Object?>{
  'question': question,
  'options': options,
  'answerIndex': answerIndex,
  'explanation': explanation,
};

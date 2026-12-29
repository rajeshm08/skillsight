import '../data/seed.dart';

class McqAnswerReview {
  const McqAnswerReview({
    required this.question,
    required this.answerText,
    required this.isCorrect,
  });

  final String question;
  final String answerText;
  final bool? isCorrect;
}

List<McqAnswerReview> reviewSavedMcqAnswers({
  required String skill,
  required List<String> questions,
  required List<String> answers,
}) {
  final sourceQuestions = skill == 'JavaScript'
      ? javascriptMcqs
      : mcqSkillTests
            .where((test) => test.skill == skill)
            .expand((test) => test.questions)
            .toList();

  return List<McqAnswerReview>.generate(questions.length, (index) {
    final question = questions[index];
    final answer = index < answers.length ? answers[index].trim() : '';
    final source = sourceQuestions
        .where((item) => item.question == question)
        .firstOrNull;
    final selectedIndex = int.tryParse(answer);

    if (source != null &&
        selectedIndex != null &&
        selectedIndex >= 0 &&
        selectedIndex < source.options.length) {
      return McqAnswerReview(
        question: question,
        answerText: source.options[selectedIndex],
        isCorrect: selectedIndex == source.correctIndex,
      );
    }

    if (source != null && answer.isNotEmpty) {
      final textIndex = source.options.indexOf(answer);
      if (textIndex >= 0) {
        return McqAnswerReview(
          question: question,
          answerText: source.options[textIndex],
          isCorrect: textIndex == source.correctIndex,
        );
      }
    }

    if (selectedIndex != null && selectedIndex >= 0) {
      return McqAnswerReview(
        question: question,
        answerText:
            'Saved choice ${selectedIndex + 1}; option text unavailable',
        isCorrect: null,
      );
    }

    return McqAnswerReview(
      question: question,
      answerText: answer.isEmpty ? 'No saved answer' : answer,
      isCorrect: null,
    );
  }, growable: false);
}

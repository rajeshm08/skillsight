int calculateSkillTestScore({
  required int mcqCorrect,
  required int mcqTotal,
  required int codePassed,
  required int codeTotal,
  required int explainScore,
}) {
  final mcqScore = mcqTotal == 0 ? 0 : ((mcqCorrect / mcqTotal) * 100).round();
  final codeScore = codeTotal == 0
      ? 0
      : ((codePassed / codeTotal) * 100).round();
  final clampedExplain = explainScore.clamp(0, 100);
  return ((mcqScore * 0.4) + (codeScore * 0.4) + (clampedExplain * 0.2))
      .round();
}

int calculateSkillTestScoreWithoutExplanation({
  required int mcqCorrect,
  required int mcqTotal,
  required int codePassed,
  required int codeTotal,
}) {
  final mcqScore = mcqTotal == 0 ? 0 : ((mcqCorrect / mcqTotal) * 100).round();
  final codeScore = codeTotal == 0
      ? 0
      : ((codePassed / codeTotal) * 100).round();
  return ((mcqScore + codeScore) / 2).round();
}

int calculatePracticalSkillTestScore({
  required int mcqScore,
  required int practicalScore,
}) {
  return ((mcqScore.clamp(0, 100) + practicalScore.clamp(0, 100)) / 2).round();
}

String levelForScore(int score) {
  if (score >= 70) {
    return 'Strong';
  }

  if (score >= 40) {
    return 'Improving';
  }
  return 'Beginner';
}

bool canHrStatusTransition(String current, String next) {
  return switch (current) {
    '' => next == 'Shortlisted',
    'Shortlisted' => next == 'Selected',
    _ => false,
  };
}

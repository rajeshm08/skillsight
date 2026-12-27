enum StrengthArea {
  logic(
    'Logic',
    'Python',
    'You solved problems by tracing rules and patterns.',
  ),
  design(
    'Design',
    'HTML & CSS',
    'You noticed how structure and presentation affect people using a page.',
  ),
  data(
    'Data',
    'SQL',
    'You were accurate when organizing and interpreting data.',
  ),
  communication(
    'Communication',
    'JavaScript',
    'You chose clear, useful ways to share information and respond to people.',
  ),
  building(
    'Building',
    'Flutter/Dart',
    'You approached implementation by making and improving working features.',
  );

  const StrengthArea(this.label, this.starterSkill, this.reason);

  final String label;
  final String starterSkill;
  final String reason;
}

class StrengthPuzzle {
  const StrengthPuzzle({
    required this.area,
    required this.prompt,
    required this.options,
    required this.correctIndex,
  });

  final StrengthArea area;
  final String prompt;
  final List<String> options;
  final int correctIndex;
}

class StrengthAreaScore {
  const StrengthAreaScore({
    required this.area,
    required this.correct,
    required this.total,
  });

  final StrengthArea area;
  final int correct;
  final int total;

  int get percent => total == 0 ? 0 : (correct * 100 / total).round();
}

const strengthPuzzles = <StrengthPuzzle>[
  StrengthPuzzle(
    area: StrengthArea.logic,
    prompt: 'What number comes next: 3, 7, 11, 15, …?',
    options: ['18', '19', '20', '21'],
    correctIndex: 1,
  ),
  StrengthPuzzle(
    area: StrengthArea.logic,
    prompt: 'Every Nori is a Vela. Some Vela are Pims. Which statement must be true?',
    options: [
      'Every Nori is a Pim.',
      'Some Nori are Pims.',
      'Every Nori is a Vela.',
      'No Vela are Nori.',
    ],
    correctIndex: 2,
  ),
  StrengthPuzzle(
    area: StrengthArea.logic,
    prompt:
        'A task takes 4 minutes. If it starts at 10:53, when does it finish?',
    options: ['10:57', '11:03', '10:49', '11:07'],
    correctIndex: 0,
  ),
  StrengthPuzzle(
    area: StrengthArea.design,
    prompt: 'Which change most directly improves text readability?',
    options: [
      'Use low-contrast gray text on a white background.',
      'Increase line spacing and keep text contrast clear.',
      'Put every paragraph in uppercase.',
      'Use several decorative fonts in one paragraph.',
    ],
    correctIndex: 1,
  ),
  StrengthPuzzle(
    area: StrengthArea.design,
    prompt: 'A page has three actions, but one is the main next step. What helps users spot it?',
    options: [
      'Give all three buttons identical emphasis.',
      'Hide the main action below unrelated content.',
      'Use a clear visual hierarchy and a distinct main action.',
      'Remove labels from all three buttons.',
    ],
    correctIndex: 2,
  ),
  StrengthPuzzle(
    area: StrengthArea.design,
    prompt: 'Which markup best describes a page’s main content region?',
    options: ['<span>', '<main>', '<b>', '<br>'],
    correctIndex: 1,
  ),
  StrengthPuzzle(
    area: StrengthArea.data,
    prompt: 'A table has many orders. Which SQL clause keeps only orders with total greater than 50?',
    options: [
      'WHERE total > 50',
      'ORDER BY total > 50',
      'GROUP BY total > 50',
      'SELECT total > 50',
    ],
    correctIndex: 0,
  ),
  StrengthPuzzle(
    area: StrengthArea.data,
    prompt: 'You need one row per department and the average salary in each. Which combination is appropriate?',
    options: [
      'SELECT department, AVG(salary) ... GROUP BY department',
      'SELECT department, AVG(salary) ... ORDER BY salary',
      'SELECT department ... LIMIT AVG(salary)',
      'SELECT AVG(salary) ... WHERE department',
    ],
    correctIndex: 0,
  ),
  StrengthPuzzle(
    area: StrengthArea.communication,
    prompt: 'A teammate reports a bug but omits the steps to reproduce it. What is the clearest next response?',
    options: [
      '“That is not enough information.”',
      '“Could you share the steps, expected result, and what happened?”',
      '“I will guess what you did.”',
      '“Please stop reporting bugs.”',
    ],
    correctIndex: 1,
  ),
  StrengthPuzzle(
    area: StrengthArea.communication,
    prompt: 'You found a delay that may affect a deadline. What should your update include?',
    options: [
      'Only that something went wrong.',
      'The impact, what is known, and the next update or action.',
      'A long list of unrelated technical details.',
      'No message until the deadline has passed.',
    ],
    correctIndex: 1,
  ),
  StrengthPuzzle(
    area: StrengthArea.building,
    prompt: 'A feature fails one test. What is a useful first step?',
    options: [
      'Change several unrelated files at once.',
      'Reproduce the failure and isolate the smallest failing case.',
      'Delete the test.',
      'Rewrite the whole application immediately.',
    ],
    correctIndex: 1,
  ),
  StrengthPuzzle(
    area: StrengthArea.building,
    prompt: 'A new screen needs data loading, error handling, and a retry action. What is the best first implementation step?',
    options: [
      'Build the smallest loading, success, and error states, then test them.',
      'Skip errors because the network usually works.',
      'Add every feature before running the screen.',
      'Hard-code success even when loading fails.',
    ],
    correctIndex: 0,
  ),
];

List<StrengthAreaScore> scoreStrengthPuzzles(List<int?> answers) {
  if (answers.length != strengthPuzzles.length) {
    throw ArgumentError.value(
      answers.length,
      'answers.length',
      'Expected ${strengthPuzzles.length} answers.',
    );
  }
  return StrengthArea.values.map((area) {
    final puzzles = strengthPuzzles.asMap().entries.where(
      (entry) => entry.value.area == area,
    );
    var total = 0;
    var correct = 0;
    for (final entry in puzzles) {
      total++;
      if (answers[entry.key] == entry.value.correctIndex) {
        correct++;
      }
    }
    return StrengthAreaScore(area: area, correct: correct, total: total);
  }).toList()..sort((a, b) {
    final byPercent = b.percent.compareTo(a.percent);
    if (byPercent != 0) {
      return byPercent;
    }
    final byCorrect = b.correct.compareTo(a.correct);
    if (byCorrect != 0) {
      return byCorrect;
    }
    return StrengthArea.values
        .indexOf(a.area)
        .compareTo(StrengthArea.values.indexOf(b.area));
  });
}

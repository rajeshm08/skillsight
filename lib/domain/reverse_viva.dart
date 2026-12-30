class ReverseVivaQuestion {
  const ReverseVivaQuestion({
    required this.id,
    required this.title,
    required this.lines,
    required this.buggyLine,
    required this.reasons,
    required this.correctReason,
    required this.explanation,
    required this.fixExample,
  });

  final String id;
  final String title;
  final List<String> lines;
  final int buggyLine;
  final List<String> reasons;
  final int correctReason;
  final String explanation;
  final String fixExample;
}

const reverseVivaQuestions = <ReverseVivaQuestion>[
  ReverseVivaQuestion(
    id: 'second-distinct',
    title: 'Find the second-largest distinct value',
    lines: <String>[
      'function secondLargest(values) {',
      '  const largest = Math.max(...values);',
      '  const remaining = values.filter((value) => value !== largest);',
      '  return Math.max(...remaining) ?? null;',
      '}',
    ],
    buggyLine: 3,
    reasons: <String>[
      'Math.max returns -Infinity for an empty list; it does not return null.',
      'Math.max always returns the smallest value.',
      'filter changes the original array.',
      'The return statement runs before the filter.',
    ],
    correctReason: 0,
    explanation:
        'An empty remaining list makes Math.max return -Infinity. Check that '
        'a second distinct value exists before returning it.',
    fixExample: 'return remaining.length ? Math.max(...remaining) : null;',
  ),
  ReverseVivaQuestion(
    id: 'stable-filter',
    title: 'Keep matching values in the same order',
    lines: <String>[
      'function keepLong(words) {',
      '  return words.filter((word) => word.length > 4);',
      '}',
      '',
      'keepLong(["pear", "plum"]); // should keep words of length 4 or more',
    ],
    buggyLine: 1,
    reasons: <String>[
      'The strict comparison excludes words whose length is exactly four.',
      'filter sorts the array alphabetically.',
      'word.length is a string, so it cannot be compared.',
      'The callback must return an array.',
    ],
    correctReason: 0,
    explanation:
        'The requirement says four or more, but > 4 excludes words of length '
        'exactly four.',
    fixExample: 'return words.filter((word) => word.length >= 4);',
  ),
  ReverseVivaQuestion(
    id: 'count-values',
    title: 'Count values in a list',
    lines: <String>[
      'function countItems(items) {',
      '  let count = 0;',
      '  for (const item of items) {',
      '    count =+ 1;',
      '  }',
      '  return count;',
      '}',
    ],
    buggyLine: 3,
    reasons: <String>[
      'The assignment sets count to positive one each time instead of adding.',
      'The loop skips the first item.',
      'count cannot be reassigned because it is a let.',
      'for...of only visits object properties.',
    ],
    correctReason: 0,
    explanation:
        'The operator =+ assigns the value +1 on every iteration. Use += to '
        'accumulate one for each item.',
    fixExample: 'count += 1;',
  ),
  ReverseVivaQuestion(
    id: 'safe-lookup',
    title: 'Return a fallback for a missing profile',
    lines: <String>[
      'function displayName(profile) {',
      '  return profile.name.toUpperCase();',
      '}',
      '',
      'displayName(null); // should return "Guest"',
    ],
    buggyLine: 1,
    reasons: <String>[
      'Accessing name on null throws before a fallback can be returned.',
      'toUpperCase mutates the profile object.',
      'A function cannot return a string.',
      'The parameter name must be named this.',
    ],
    correctReason: 0,
    explanation:
        'profile can be null, so reading profile.name throws. Check for a '
        'missing profile and return the specified fallback.',
    fixExample: 'return profile ? profile.name.toUpperCase() : "Guest";',
  ),
  ReverseVivaQuestion(
    id: 'sum-values',
    title: 'Add every number in a list',
    lines: <String>[
      'function sum(values) {',
      '  let total = 0;',
      '  for (const value of values) {',
      '    total = value;',
      '  }',
      '  return total;',
      '}',
    ],
    buggyLine: 3,
    reasons: <String>[
      'Each iteration replaces the running total instead of adding to it.',
      'total must be declared with const.',
      'for...of returns only the final value.',
      'The return value must be an array.',
    ],
    correctReason: 0,
    explanation:
        'Assigning value overwrites the previous total. Add each value to the '
        'running total instead.',
    fixExample: 'total += value;',
  ),
];

class ReverseVivaScore {
  const ReverseVivaScore({
    required this.lineCorrectCount,
    required this.reasonCorrectCount,
    required this.questionCount,
  });

  final int lineCorrectCount;
  final int reasonCorrectCount;
  final int questionCount;

  int get score => questionCount == 0
      ? 0
      : (((lineCorrectCount + reasonCorrectCount) / (questionCount * 2)) * 100)
            .round();
}

ReverseVivaScore scoreReverseViva({
  required Iterable<int> selectedLines,
  required Iterable<int> selectedReasons,
  List<ReverseVivaQuestion> questions = reverseVivaQuestions,
}) {
  final lines = selectedLines.toList();
  final reasons = selectedReasons.toList();
  if (lines.length != questions.length || reasons.length != questions.length) {
    throw ArgumentError('Choose a line and reason for every question.');
  }
  var lineCorrect = 0;
  var reasonCorrect = 0;
  for (var index = 0; index < questions.length; index++) {
    if (lines[index] == questions[index].buggyLine) {
      lineCorrect++;
    }
    if (reasons[index] == questions[index].correctReason) {
      reasonCorrect++;
    }
  }
  return ReverseVivaScore(
    lineCorrectCount: lineCorrect,
    reasonCorrectCount: reasonCorrect,
    questionCount: questions.length,
  );
}

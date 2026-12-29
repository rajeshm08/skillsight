import 'package:cloud_firestore/cloud_firestore.dart';

enum BeyondCodingArea {
  design('design', 'Design'),
  data('data', 'Data'),
  communication('communication', 'Communication');

  const BeyondCodingArea(this.id, this.label);

  final String id;
  final String label;
}

class ScenarioQuestion {
  const ScenarioQuestion({
    required this.prompt,
    required this.options,
    required this.answerIndex,
    required this.explanation,
  });

  final String prompt;
  final List<String> options;
  final int answerIndex;
  final String explanation;
}

const beyondCodingBadgeThreshold = 70;

const beyondCodingQuestions = <BeyondCodingArea, List<ScenarioQuestion>>{
  BeyondCodingArea.design: [
    ScenarioQuestion(
      prompt: 'A primary button is hard to read on its background. What is the best first fix?',
      options: [
        'Make the button smaller',
        'Choose colors with sufficient text contrast',
        'Remove the button label',
        'Add a decorative gradient',
      ],
      answerIndex: 1,
      explanation: 'Sufficient contrast makes the label readable for more people and in more lighting conditions.',
    ),
    ScenarioQuestion(
      prompt: 'A project card overflows on a narrow phone screen. What should you do?',
      options: [
        'Force the page to stay desktop width',
        'Hide all project details',
        'Use responsive constraints and test at narrow widths',
        'Reduce every font to an unreadable size',
      ],
      answerIndex: 2,
      explanation: 'Responsive constraints let content adapt while keeping it readable on small screens.',
    ),
    ScenarioQuestion(
      prompt: 'Users cannot tell which filter is selected. Which change helps most?',
      options: [
        'Show a clear selected state and label',
        'Add more filters',
        'Move the filter below the page',
        'Use color alone with no other cue',
      ],
      answerIndex: 0,
      explanation: 'A distinct selected state with a label communicates the current choice clearly.',
    ),
    ScenarioQuestion(
      prompt: 'Keyboard users cannot reach a menu item. What is the best next step?',
      options: [
        'Tell users to use a mouse',
        'Remove the menu item',
        'Add more animation',
        'Check keyboard focus order and interaction support',
      ],
      answerIndex: 3,
      explanation: 'Testing focus order and keyboard activation identifies the accessibility issue.',
    ),
    ScenarioQuestion(
      prompt:
          'A chart uses only red and green to show status. What improves it?',
      options: [
        'Use brighter red and green',
        'Add text or icons as status cues',
        'Remove the chart title',
        'Make the chart smaller',
      ],
      answerIndex: 1,
      explanation: 'Text or icons provide status information to people who cannot distinguish the colors.',
    ),
  ],
  BeyondCodingArea.data: [
    ScenarioQuestion(
      prompt: 'A dataset has missing values. What should you do before filling them?',
      options: [
        'Replace every missing value with zero',
        'Delete every row immediately',
        'Inspect how many are missing and why',
        'Assume missing means not applicable',
      ],
      answerIndex: 2,
      explanation: 'The amount and cause of missing data determine whether and how it should be handled.',
    ),
    ScenarioQuestion(
      prompt: 'Daily sales double after a payment retry change. What should you check?',
      options: [
        'Whether retries created duplicate transaction records',
        'Whether the chart colors changed',
        'Whether the dashboard title is short',
        'Whether the file is sorted alphabetically',
      ],
      answerIndex: 0,
      explanation: 'Duplicate transaction IDs can make repeated payments look like extra sales.',
    ),
    ScenarioQuestion(
      prompt: 'Events appear on the wrong day in a time chart. What should you verify?',
      options: [
        'The font used for labels',
        'The number of chart colors',
        'The order of columns in a CSV',
        'That timestamps use a consistent time zone',
      ],
      answerIndex: 3,
      explanation: 'Mixed time zones can shift events across dates and distort time-based charts.',
    ),
    ScenarioQuestion(
      prompt: 'Response times include a few extremely slow requests. Which summary helps?',
      options: [
        'Only the maximum',
        'The median together with the distribution',
        'Only the first value',
        'The sum without the request count',
      ],
      answerIndex: 1,
      explanation: 'The median is less affected by extreme values, and the distribution shows the spread.',
    ),
    ScenarioQuestion(
      prompt: 'A conversion rate rises after the audience changes. What is the fairest comparison?',
      options: [
        'Compare raw totals from different audience sizes',
        'Ignore the audience change',
        'Compare the same metric for comparable groups and periods',
        'Choose whichever chart looks more positive',
      ],
      answerIndex: 2,
      explanation: 'Comparable groups and periods help separate real change from a changed denominator.',
    ),
  ],
  BeyondCodingArea.communication: [
    ScenarioQuestion(
      prompt: 'A task request is unclear. What should you do before building?',
      options: [
        'Ask what success looks like and confirm examples',
        'Choose an interpretation without telling anyone',
        'Start coding and avoid questions',
        'Remove requirements that seem difficult',
      ],
      answerIndex: 0,
      explanation:
          'Confirming success criteria and examples prevents avoidable rework.',
    ),
    ScenarioQuestion(
      prompt: 'A bug will delay delivery. What makes the best status update?',
      options: [
        'Say everything is fine',
        'Blame another team',
        'Wait until the deadline passes',
        'State the impact, evidence, next step, and expected update',
      ],
      answerIndex: 3,
      explanation: 'A factual update helps others understand the effect and what happens next.',
    ),
    ScenarioQuestion(
      prompt:
          'Two teammates disagree about a design. What is a useful response?',
      options: [
        'End the discussion immediately',
        'Restate the shared goal and compare evidence against constraints',
        'Pick the loudest opinion',
        'Avoid recording the decision',
      ],
      answerIndex: 1,
      explanation: 'A shared goal and evidence make trade-offs easier to discuss constructively.',
    ),
    ScenarioQuestion(
      prompt:
          'You present a trend from a small sample. What should you include?',
      options: [
        'Only the most impressive number',
        'A claim that it proves cause and effect',
        'The source, sample size, and important limitations',
        'No explanation of how it was measured',
      ],
      answerIndex: 2,
      explanation: 'Source, sample size, and limitations help listeners interpret the result accurately.',
    ),
    ScenarioQuestion(
      prompt: 'A non-technical partner asks what a system change means. What is clearest?',
      options: [
        'Explain the user impact in plain language and give the next action',
        'List internal class names',
        'Use more acronyms',
        'Repeat the implementation details only',
      ],
      answerIndex: 0,
      explanation: 'Plain language focused on impact and action answers the partner’s practical question.',
    ),
  ],
};

int scoreBeyondCoding(BeyondCodingArea area, List<int?> answers) {
  final questions = beyondCodingQuestions[area]!;
  if (answers.length != questions.length ||
      answers.any((answer) => answer == null || answer < 0 || answer > 3)) {
    throw ArgumentError('Answer all scenario questions before scoring.');
  }
  final correct = answers
      .asMap()
      .entries
      .where((entry) => entry.value == questions[entry.key].answerIndex)
      .length;
  return ((correct / questions.length) * 100).round();
}

bool earnsBeyondCodingBadge(int score) => score >= beyondCodingBadgeThreshold;

class BeyondCodingResult {
  const BeyondCodingResult({
    required this.area,
    required this.score,
    required this.date,
  });

  final BeyondCodingArea area;
  final int score;
  final DateTime date;

  factory BeyondCodingResult.fromMap(Map<String, dynamic> data) {
    final rawArea = data['area'];
    final score = data['score'];
    final rawDate = data['date'];
    final date = rawDate is Timestamp
        ? rawDate.toDate()
        : rawDate is DateTime
        ? rawDate
        : null;
    final matchingAreas = BeyondCodingArea.values.where(
      (value) => value.id == rawArea,
    );
    if (matchingAreas.isEmpty ||
        score is! int ||
        score < 0 ||
        score > 100 ||
        date == null) {
      throw const FormatException('Invalid Beyond Coding result.');
    }
    return BeyondCodingResult(
      area: matchingAreas.first,
      score: score,
      date: date,
    );
  }
}

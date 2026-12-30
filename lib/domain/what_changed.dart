import '../data/seed.dart';

const whatChangedTestCases = <CodingTestCase>[
  CodingTestCase(input: <int>[], expected: null, label: 'Empty input'),
  CodingTestCase(input: <int>[8], expected: null, label: 'Single value'),
  CodingTestCase(
    input: <int>[8, 8, 8],
    expected: null,
    label: 'Fewer than three distinct',
  ),
  CodingTestCase(input: <int>[8, 7], expected: null, label: 'Two values'),
  CodingTestCase(input: <int>[1, 2, 3], expected: 1, label: 'Three values'),
  CodingTestCase(
    input: <int>[7, 5, 6, 4],
    expected: 5,
    label: 'Unordered values',
  ),
  CodingTestCase(
    input: <int>[3, 3, 2, 2, 1],
    expected: 1,
    label: 'Repeated values',
  ),
  CodingTestCase(
    input: <int>[-1, -5, -2, -3],
    expected: -3,
    label: 'Negative values',
  ),
];

String buildWhatChangedInsight({
  required bool passed,
  required int seconds,
  required int passedCount,
  required int testCount,
}) {
  if (!passed || seconds < 0 || testCount == 0 || passedCount != testCount) {
    return '';
  }
  final minutes = (seconds / 60).round();
  return 'Adapted to a changed requirement in $minutes min';
}

import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/what_changed.dart';

void main() {
  test('changed-requirement test cases cover null, distinct, duplicates, negatives', () {
    expect(whatChangedTestCases, hasLength(8));
    expect(whatChangedTestCases.first.expected, isNull);
    expect(whatChangedTestCases[2].expected, isNull);
    expect(whatChangedTestCases[3].expected, isNull);
    expect(whatChangedTestCases[4].expected, 1);
    expect(whatChangedTestCases[6].expected, 1);
    expect(whatChangedTestCases.last.expected, -3);
  });

  test('changed requirement insight only appears after every test passes', () {
    expect(
      buildWhatChangedInsight(
        passed: true,
        seconds: 61,
        passedCount: 8,
        testCount: 8,
      ),
      'Adapted to a changed requirement in 1 min',
    );
    expect(
      buildWhatChangedInsight(
        passed: true,
        seconds: 120,
        passedCount: 7,
        testCount: 8,
      ),
      isEmpty,
    );
    expect(
      buildWhatChangedInsight(
        passed: false,
        seconds: 120,
        passedCount: 8,
        testCount: 8,
      ),
      isEmpty,
    );
  });
}

// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:skillsight/domain/proof_card_insights.dart';
import 'package:skillsight/models/test_result.dart';
import 'package:skillsight/theme/app_theme.dart';
import 'package:skillsight/widgets/proof_card.dart';

void main() {
  group('Proof Card insights', () {
    test('reports a solution on the first run without inventing a trend', () {
      final insights = buildProofCardInsights([
        _attempt(passed: 3, testCount: 3, seconds: 70),
      ], testCount: 3);

      expect(insights.first, 'Solved in 1 attempt, 2 min.');
      expect(insights.last, 'More insights need at least two runs.');
      expect(insights, hasLength(2));
    });

    test('combines the latest results for each practical task', () {
      final insights = buildProofCardInsights([
        _attempt(passed: 2, testCount: 2, seconds: 10, taskId: 'task-one'),
        _attempt(passed: 1, testCount: 1, seconds: 15, taskId: 'task-two'),
      ]);

      expect(insights.first, 'Solved in 2 attempts, 1 min.');
    });

    test('reports a syntax error that clears in the next run', () {
      final insights = buildProofCardInsights([
        _attempt(
          passed: 0,
          testCount: 3,
          seconds: 20,
          errorText: 'SyntaxError: Unexpected token',
        ),
        _attempt(passed: 3, testCount: 3, seconds: 45),
      ], testCount: 3);

      expect(
        insights,
        contains('Errors: Fixed a syntax error in the next run.'),
      );
    });

    test('does not call an error fixed when it recurs on the next run', () {
      final insights = buildProofCardInsights([
        _attempt(
          passed: 0,
          testCount: 3,
          seconds: 20,
          errorText: 'SyntaxError: Unexpected token',
        ),
        _attempt(
          passed: 0,
          testCount: 3,
          seconds: 25,
          errorText: 'SyntaxError: Missing bracket',
        ),
      ], testCount: 3);

      expect(insights.where((line) => line.startsWith('Errors:')), isEmpty);
    });

    test('reports the longest consecutive no-progress stretch', () {
      final insights = buildProofCardInsights([
        _attempt(passed: 1, testCount: 3, seconds: 10),
        _attempt(passed: 1, testCount: 3, seconds: 20),
        _attempt(passed: 2, testCount: 3, seconds: 10),
        _attempt(passed: 2, testCount: 3, seconds: 30),
        _attempt(passed: 2, testCount: 3, seconds: 40),
      ], testCount: 3);

      expect(insights, contains('Where stuck: no increase for 2 runs, 2 min.'));
    });

    test('reports remaining tests and the longest outstanding named case', () {
      final insights = buildProofCardInsights([
        _attempt(
          passed: 0,
          testCount: 3,
          seconds: 20,
          failedCaseLabels: ['Empty input', 'Negative numbers'],
        ),
        _attempt(
          passed: 1,
          testCount: 3,
          seconds: 40,
          failedCaseLabels: ['Empty input'],
        ),
      ], testCount: 3);

      expect(insights.first, 'Reached 1/3 tests after 2 attempts.');
      expect(
        insights.last,
        'Next to improve: Empty input (longest outstanding case).',
      );
    });

    test('supports old attempts without labels and never names a case', () {
      final result = TestResult.fromMap(<String, dynamic>{
        'skill': 'JavaScript',
        'testCount': 3,
        'attempts': [
          {'code': 'first', 'seconds': 20, 'passedCount': 0, 'errorText': ''},
          {'code': 'second', 'seconds': 30, 'passedCount': 1, 'errorText': ''},
        ],
      }, 'legacy');
      final insights = buildProofCardInsights(
        result.attempts,
        testCount: result.testCount,
      );

      expect(insights.first, 'Reached 1/3 tests after 2 attempts.');
      expect(insights.join(' '), isNot(contains('case')));
      expect(
        result.attempts.every((attempt) => attempt.failedCaseLabels.isEmpty),
        isTrue,
      );
    });

    test('reports when there are no saved attempts', () {
      expect(buildProofCardInsights(const [], testCount: 3), [
        'Not enough saved runs for insights yet.',
      ]);
    });

    testWidgets('Proof Card shows Insights before Watch replay', (
      tester,
    ) async {
      final result = TestResult.fromMap(<String, dynamic>{
        'skill': 'JavaScript',
        'testCount': 3,
        'attempts': [
          {
            'code': 'first',
            'seconds': 20,
            'passedCount': 0,
            'errorText': '',
            'failedCaseLabels': ['Empty input'],
          },
          {
            'code': 'second',
            'seconds': 30,
            'passedCount': 1,
            'errorText': '',
            'failedCaseLabels': ['Empty input'],
          },
        ],
      }, 'insights');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: Scaffold(
            body: ListView(
              children: [ProofCard(result: result, canGenerateSummary: false)],
            ),
          ),
        ),
      );

      expect(find.text('Insights'), findsOneWidget);
      expect(
        find.text('Next to improve: Empty input (longest outstanding case).'),
        findsOneWidget,
      );
      expect(find.text('Watch replay'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Insights')).dy,
        lessThan(tester.getTopLeft(find.text('Watch replay')).dy),
      );
    });
  });
}

CodeAttempt _attempt({
  required int passed,
  required int testCount,
  required int seconds,
  String errorText = '',
  String taskId = '',
  List<String> failedCaseLabels = const [],
}) {
  return CodeAttempt(
    code: 'solve',
    seconds: seconds,
    passedCount: passed,
    errorText: errorText,
    taskId: taskId,
    testCount: testCount,
    failedCaseLabels: failedCaseLabels,
  );
}

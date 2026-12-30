// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/growth_timeline.dart';
import 'package:skillsight/models/app_user.dart';
import 'package:skillsight/models/test_result.dart';
import 'package:skillsight/screens/hr/search_students_page.dart';
import 'package:skillsight/theme/app_theme.dart';
import 'package:skillsight/widgets/growth_timeline.dart';
import 'package:skillsight/widgets/proof_card.dart';

void main() {
  for (final width in [1280.0, 390.0]) {
    testWidgets('HR student detail opens at ${width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: StudentDetailScreen(
            student: AppUser.fromMap({'name': 'Riya Student'}, 'student-1'),
            testSections: [
              GrowthTimelineContent(
                isHrView: true,
                attempts: [
                  GrowthAttempt(
                    skill: 'Python',
                    score: 50,
                    date: DateTime(2026, 1, 1),
                  ),
                  GrowthAttempt(
                    skill: 'Python',
                    score: 70,
                    date: DateTime(2026, 1, 2),
                  ),
                ],
              ),
              ProofCard(
                result: _mcqResult(),
                canGenerateSummary: false,
                isHrView: true,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('MCQ: 70/100 · 7 of 10 correct'),
        500,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Riya Student'), findsAtLeastNWidgets(1));
      expect(find.text('MCQ: 70/100 · 7 of 10 correct'), findsOneWidget);
      expect(find.text('MCQ answers'), findsNothing);
      expect(find.textContaining('Q1: '), findsNothing);
    });
  }

  testWidgets('Explain-Back details are collapsed under Explanation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          body: ListView(
            children: [
              ProofCard(
                result: _explanationResult(),
                canGenerateSummary: false,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Explain-Back'), findsNothing);
    expect(find.text('Explanation'), findsOneWidget);
    expect(find.textContaining('My response'), findsNothing);

    await tester.ensureVisible(find.text('Explanation'));
    await tester.tap(find.text('Explanation'));
    await tester.pumpAndSettle();

    expect(find.textContaining('My response'), findsOneWidget);
  });

  testWidgets('student MCQ review remains without the Explain-Back heading', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          body: ListView(
            children: [
              ProofCard(result: _mcqResult(), canGenerateSummary: false),
            ],
          ),
        ),
      ),
    );

    expect(find.text('MCQ answers'), findsOneWidget);
    expect(find.text('Explain-Back'), findsNothing);
    expect(
      find.textContaining('Your answer: function · Wrong'),
      findsOneWidget,
    );
    expect(find.textContaining('of 10 correct'), findsNothing);
  });
}

TestResult _mcqResult() => TestResult.fromMap({
  'uid': 'student-1',
  'skill': 'Python',
  'method': 'mcq',
  'mcqScore': 70,
  'codeScore': 0,
  'total': 70,
  'questions': ['Which keyword defines a function?'],
  'answers': ['0'],
}, 'python-result');

TestResult _explanationResult() => TestResult.fromMap({
  'uid': 'student-1',
  'skill': 'JavaScript',
  'method': 'practical',
  'mcqScore': 60,
  'codeScore': 80,
  'total': 70,
  'questions': ['Why does this return an array?'],
  'answers': ['My response'],
  'feedback': 'Good reasoning.',
}, 'javascript-result');

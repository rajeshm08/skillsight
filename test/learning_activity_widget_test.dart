// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/growth_timeline.dart';
import 'package:skillsight/domain/learning_activity.dart';
import 'package:skillsight/widgets/learning_activity_graph.dart';

void main() {
  testWidgets('empty activity offers Study Guide and a display-only sample', (
    tester,
  ) async {
    var openedStudyGuide = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LearningActivityGraph(
            uid: 'student',
            onOpenStudyGuide: () => openedStudyGuide = true,
            showSample: true,
            daysStream: Stream<List<LearningActivityDay>>.value(
              const <LearningActivityDay>[],
            ),
            scoreHistoryStream: Stream<List<GrowthAttempt>>.value(
              const <GrowthAttempt>[],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No activity yet. Finish one practice to start your streak.'),
      findsOneWidget,
    );
    await tester.tap(find.text('See sample'));
    await tester.pumpAndSettle();

    expect(find.text('Sample, not your data'), findsOneWidget);
    expect(find.textContaining('active days'), findsNothing);
    expect(find.textContaining('Study practice:'), findsNothing);
    await tester.tap(find.text('Study Guide'));
    expect(openedStudyGuide, isTrue);
  });

  testWidgets('HR empty activity does not offer or display a sample', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LearningActivityGraph(
            uid: 'student',
            showSample: false,
            isHrView: true,
            daysStream: Stream<List<LearningActivityDay>>.value(
              const <LearningActivityDay>[],
            ),
            scoreHistoryStream: Stream<List<GrowthAttempt>>.value(
              const <GrowthAttempt>[],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No learning activity recorded yet.'), findsOneWidget);
    expect(find.textContaining('streak'), findsNothing);
    expect(find.text('See sample'), findsNothing);
    expect(find.text('Study Guide'), findsNothing);
    expect(find.text('Sample, not your data'), findsNothing);
  });
}

// ignore_for_file: deprecated_member_use

import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:skillsight/screens/student/proctored_skill_test_page.dart';
import 'package:web/web.dart' as web;

@JS('window.skillSightProctor.start')
external set _mockStartProctoring(JSFunction callback);

Future<JSBoolean> _mockStart(web.HTMLVideoElement _, JSFunction _) async =>
    true.toJS;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('proctored test requires explicit consent before camera start', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProctoredSkillTestPage(
          title: 'Test skill',
          testBuilder: (_) => const Scaffold(body: Text('Assessment started')),
        ),
      ),
    );

    expect(find.text('Before you start'), findsOneWidget);
    expect(find.text('Assessment started'), findsNothing);
    final startButton = find.widgetWithText(
      FilledButton,
      'Agree and enable camera',
    );
    expect(tester.widget<FilledButton>(startButton).onPressed, isNull);

    await tester.tap(find.text('I understand and agree to these rules.'));
    await tester.pump();

    expect(tester.widget<FilledButton>(startButton).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('camera bridge success opens the assessment after consent', (
    tester,
  ) async {
    _mockStartProctoring = _mockStart.toJS;

    await tester.pumpWidget(
      MaterialApp(
        home: ProctoredSkillTestPage(
          title: 'Test skill',
          testBuilder: (_) => const Scaffold(body: Text('Assessment started')),
        ),
      ),
    );
    await tester.tap(find.text('I understand and agree to these rules.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agree and enable camera'));
    await tester.pumpAndSettle();

    expect(find.text('Assessment started'), findsOneWidget);
    expect(find.text('Camera + tab monitoring'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

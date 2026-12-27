// ignore_for_file: deprecated_member_use

import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:skillsight/data/seed.dart';
import 'package:skillsight/main.dart' as app;
import 'package:skillsight/widgets/proof_card.dart';
import 'package:web/web.dart' as web;

const _seededStudentEmail = 'student-seed@skillsight.test';
const _seededHrEmail = 'hr-seed@skillsight.test';
const _seededPassword = 'SkillSightTest123!';
final _flutterErrors = <String>[];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final browserErrors = <String>[];

  testWidgets('student and HR career guide flow', (tester) async {
    _flutterErrors.clear();
    final previousFlutterErrorHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      _flutterErrors.add(
        '${details.exceptionAsString()}\n${details.stack ?? ''}',
      );
      previousFlutterErrorHandler?.call(details);
    };
    web.window.addEventListener(
      'error',
      ((web.Event event) {
        browserErrors.add('window error event: ${event.type}');
      }).toJS,
    );
    web.window.addEventListener(
      'unhandledrejection',
      ((web.Event event) {
        browserErrors.add('unhandled rejection event: ${event.type}');
      }).toJS,
    );

    await app.main();
    await _pumpUntil(tester, find.text('Sign in'));

    await tester.tap(find.text('HR'));
    await _enterLogin(
      tester,
      email: _seededStudentEmail,
      password: _seededPassword,
    );
    await tester.tap(find.text('Sign in'));
    await _pumpUntil(
      tester,
      find.text('This is a student account. Select Student and sign in again.'),
    );
    await _checkNoFlutterException(tester);

    await tester.tap(find.text('Student'));
    await tester.tap(find.text('Sign in'));
    await _pumpUntil(tester, find.byTooltip('Sign out'));
    await tester.tap(find.byTooltip('Sign out'));
    await _pumpUntil(tester, find.text('Sign in'));

    final email =
        'integration-${DateTime.now().microsecondsSinceEpoch}@skillsight.test';
    await tester.tap(find.text('New student? Create account'));
    await _enterLogin(tester, email: email, password: _seededPassword);
    await tester.tap(find.text('Register'));
    await _pumpUntil(tester, find.byTooltip('Sign out'));
    await _selectStudentDestination(tester, 'Profile');
    await _completeOnboarding(tester);
    await _checkNoFlutterException(tester);

    await _selectStudentDestination(tester, 'Skill Test');
    for (final test in mcqSkillTests) {
      final testCard = find.ancestor(
        of: find.text(test.skill),
        matching: find.byType(Card),
      );
      final takeTestButton = find.descendant(
        of: testCard,
        matching: find.text('Take test'),
      );
      await tester.ensureVisible(takeTestButton);
      await tester.pumpAndSettle();
      await tester.tap(takeTestButton);
      await _pumpUntil(tester, find.textContaining('Question 1 of 10'));
      await _completeMcqTest(tester, test);
      await tester.pageBack();
      await _pumpUntil(tester, find.text('Skill Tests'));
    }

    final takeTestButtons = find.text('Take test');
    await tester.ensureVisible(takeTestButtons.first);
    await tester.pumpAndSettle();
    await tester.tap(takeTestButtons.first);
    await _pumpUntil(tester, find.textContaining('Question 1'));
    await _completeJavascriptTest(tester);
    await tester.pageBack();
    await _pumpUntil(tester, find.text('Skill Tests'));

    await _selectStudentDestination(tester, 'My Skills');
    await tester.dragUntilVisible(
      find.text('Proof Card · JavaScript'),
      find.byType(ListView).last,
      const Offset(0, -600),
    );
    await _pumpUntil(tester, find.text('Proof Card · JavaScript'));
    expect(find.text('Explanation: 80/100'), findsOneWidget);
    final javascriptProofCard = find.ancestor(
      of: find.text('Proof Card · JavaScript'),
      matching: find.byType(ProofCard),
    );
    final replayButton = find.descendant(
      of: javascriptProofCard,
      matching: find.widgetWithText(FilledButton, 'Watch replay'),
    );
    await tester.ensureVisible(replayButton);
    await tester.pumpAndSettle();
    tester.widget<FilledButton>(replayButton).onPressed!();
    await tester.pumpAndSettle();
    await _pumpUntil(tester, find.text('Struggle Replay'));
    expect(find.textContaining('Attempt 1 of'), findsOneWidget);
    await _checkNoFlutterException(tester);
    await tester.pageBack();
    await _pumpUntil(tester, find.text('My Skills'));

    await _selectStudentDestination(tester, 'Jobs');
    await _pumpUntil(tester, find.text('Matches my skills'));
    expect(find.text('Demo data'), findsOneWidget);
    await tester.tap(find.text('Matches my interests'));
    await _pumpUntil(tester, find.text('Matches my interests'));
    await _enterText(
      tester,
      find.byType(TextField).first,
      'Frontend Developer Intern',
    );
    await _pumpUntil(tester, find.text('Frontend Developer Intern'));
    final frontendJob = find.text('Pixel Theni Studio (Demo) · Hyderabad');
    await tester.ensureVisible(frontendJob);
    await tester.tap(frontendJob);
    await tester.pumpAndSettle();
    expect(find.textContaining('Missing: React'), findsOneWidget);
    final prepareButton = find.text('How do I get ready?').first;
    await tester.ensureVisible(prepareButton);
    await tester.tap(prepareButton);
    await _pumpUntil(tester, find.text('Your learning path'));
    await tester.ensureVisible(find.text('Create weekly plan'));
    await tester.tap(find.text('Create weekly plan'));
    await _pumpUntil(tester, find.textContaining('React:'));
    await _checkNoFlutterException(tester);
    await tester.pageBack();
    await _pumpUntil(tester, find.text('Jobs'));

    await tester.tap(find.byTooltip('Sign out'));
    await _pumpUntil(tester, find.text('Sign in'));
    await tester.tap(find.text('HR'));
    await _enterLogin(tester, email: _seededHrEmail, password: _seededPassword);
    await tester.tap(find.text('Sign in'));
    await _pumpUntil(tester, find.text('Find students'));

    final studentSearchField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText ==
              'Search name, email, college, or city',
    );
    await _pumpUntil(tester, studentSearchField);
    await _enterText(tester, studentSearchField, email);
    await _pumpUntil(tester, find.text('View profile'));
    await tester.tap(find.text('View profile').first);
    await tester.dragUntilVisible(
      find.text('Proof Card · JavaScript'),
      find.byType(ListView).last,
      const Offset(0, -600),
    );
    await _pumpUntil(tester, find.text('Proof Card · JavaScript'));
    expect(find.text('Explanation: 80/100'), findsOneWidget);
    await _pumpUntil(tester, find.text('HR status: Not marked'));
    await tester.ensureVisible(find.text('Shortlist'));
    await tester.tap(find.text('Shortlist'));
    await _pumpUntil(tester, find.text('HR status: Shortlisted'));
    await _checkNoFlutterException(tester);

    if (find.byType(Dialog).evaluate().isNotEmpty) {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    } else {
      await tester.pageBack();
    }
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sign out'));
    await _pumpUntil(tester, find.text('Sign in'));
    expect(browserErrors, isEmpty, reason: browserErrors.join('\n'));
    await _checkNoFlutterException(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await _checkNoFlutterException(tester);
  });
}

Future<void> _enterLogin(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Email'), email);
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Password'),
    password,
  );
  await tester.pumpAndSettle();
}

Future<void> _completeOnboarding(WidgetTester tester) async {
  await _enterField(tester, 'Name', 'Integration Student');
  await _enterField(tester, 'Phone', '5550100');
  await _enterField(tester, 'City', 'Coimbatore');
  await _tapVisibleText(tester, 'Save and continue');

  await _pumpUntil(tester, find.textContaining('Step 2 of 6'));
  await _enterField(tester, 'College', 'Test College');
  await _enterField(tester, 'Degree', 'BSc Computer Science');
  await _enterField(tester, 'Year', '3');
  await _enterField(tester, 'CGPA', '8.5');
  await _tapVisibleText(tester, 'Save and continue');

  await _pumpUntil(tester, find.textContaining('Step 3 of 6'));
  await _tapVisibleText(tester, 'Save and continue');

  await _pumpUntil(tester, find.textContaining('Step 4 of 6'));
  await _enterText(tester, find.byType(TextField).first, 'Test certificate');
  await tester.tap(find.byIcon(Icons.add).first);
  await _enterText(tester, find.byType(TextField).at(1), 'English');
  await tester.tap(find.byIcon(Icons.add).last);
  await _tapVisibleText(tester, 'Save and continue');

  await _pumpUntil(tester, find.textContaining('Step 5 of 6'));
  await tester.tap(find.widgetWithText(FilterChip, 'Frontend Developer'));
  await tester.tap(find.text('Job or internship'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('internship').last);
  await _enterText(tester, find.byType(TextField).first, 'Remote');
  await tester.tap(find.byIcon(Icons.add).first);
  await _tapVisibleText(tester, 'Save and continue');

  await _pumpUntil(tester, find.textContaining('Step 6 of 6'));
  await tester.tap(find.text('Let HR see my profile and contact me'));
  await _tapVisibleText(tester, 'Finish');
  await _pumpUntil(tester, find.text('Edit profile'));
}

Future<void> _enterField(
  WidgetTester tester,
  String label,
  String value,
) async {
  await tester.enterText(find.widgetWithText(TextFormField, label), value);
  await tester.pumpAndSettle();
}

Future<void> _enterText(
  WidgetTester tester,
  Finder finder,
  String value,
) async {
  await tester.enterText(finder, value);
  await tester.pumpAndSettle();
}

Future<void> _tapVisibleText(WidgetTester tester, String label) async {
  final finder = find.text(label, skipOffstage: false);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  expect(
    finder,
    findsOneWidget,
    reason:
        'Unable to find $label after scrolling: ${tester.allWidgets.whereType<Text>().map((text) => text.data).whereType<String>().toList()}',
  );
  await tester.tap(finder);
}

Future<void> _completeMcqTest(WidgetTester tester, McqSkillTest test) async {
  for (var index = 0; index < test.questions.length; index++) {
    final question = test.questions[index];
    final answer = find.text(question.options[question.correctIndex]);
    expect(
      answer,
      findsWidgets,
      reason:
          'Missing ${test.skill} question ${index + 1} answer: ${tester.allWidgets.whereType<Text>().map((text) => text.data).whereType<String>().toList()}',
    );
    await tester.tap(answer.last);
    final action = index == test.questions.length - 1
        ? 'Review answers'
        : 'Next';
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }
  await _pumpUntil(tester, find.text('Finish test'));
  await tester.tap(find.text('Finish test'));
  await _pumpUntil(tester, find.text('100 / 100'));
  await _checkNoFlutterException(tester);
}

Future<void> _completeJavascriptTest(WidgetTester tester) async {
  for (var index = 0; index < javascriptMcqs.length; index++) {
    final question = javascriptMcqs[index];
    await tester.tap(find.text(question.options[question.correctIndex]).last);
    final action = index == javascriptMcqs.length - 1
        ? 'Review answers'
        : 'Next';
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Continue to coding'));
  await _pumpUntil(tester, find.text('JavaScript code'));
  await _enterText(tester, find.byType(TextField).first, '''
function solve(input) {
  const distinct = [...new Set(input)].sort((a, b) => b - a);
  return distinct.length < 2 ? null : distinct[1];
}
''');
  await tester.tap(find.text('Run'));
  await _pumpUntil(tester, find.text('Case 6'));
  await tester.ensureVisible(find.text('Continue to explain-back'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue to explain-back'));
  await _pumpUntil(tester, find.text('Explain-Back'));
  final answerFields = find.byType(TextField);
  await _enterText(tester, answerFields.at(0), 'I track distinct values.');
  await _enterText(
    tester,
    answerFields.at(1),
    'I return null if there are fewer than two.',
  );
  await tester.tap(find.text('Finish'));
  await _pumpUntil(tester, find.text('JavaScript result'));
  expect(find.text('96 / 100'), findsOneWidget);
  expect(find.text('Explanation: 80'), findsOneWidget);
}

Future<void> _selectStudentDestination(
  WidgetTester tester,
  String destination,
) async {
  if (find.byType(NavigationBar).evaluate().isNotEmpty) {
    if (['Home', 'Jobs', 'Skill Test', 'My Skills'].contains(destination)) {
      await tester.tap(find.text(destination).last);
    } else {
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(destination).last);
    }
  } else {
    await tester.tap(find.text(destination).first);
  }
  await tester.pumpAndSettle();
}

Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty && DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(
    finder,
    findsWidgets,
    reason:
        'Current page text: ${tester.allWidgets.whereType<Text>().map((text) => text.data).whereType<String>().toList()}',
  );
}

Future<void> _checkNoFlutterException(WidgetTester tester) async {
  await tester.pump();
  final errors = <String>[];
  while (true) {
    final error = tester.takeException();
    if (error == null) {
      break;
    }
    errors.add(error.toString());
  }
  expect(errors, isEmpty, reason: [...errors, ..._flutterErrors].join('\n\n'));
}

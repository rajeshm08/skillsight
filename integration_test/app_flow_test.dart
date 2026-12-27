// ignore_for_file: deprecated_member_use

import 'dart:js_interop';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:skillsight/data/practical_tasks.dart';
import 'package:skillsight/data/seed.dart';
import 'package:skillsight/data/skills.dart';
import 'package:skillsight/domain/test_logic.dart';
import 'package:skillsight/domain/strength_discovery.dart';
import 'package:skillsight/main.dart' as app;
import 'package:skillsight/services/user_service.dart';
import 'package:skillsight/widgets/proof_card.dart';
import 'package:web/web.dart' as web;

const _seededStudentEmail = 'student-seed@skillsight.test';
const _seededHrEmail = 'hr-seed@skillsight.test';
const _seededPassword = 'SkillSightTest123!';
final _flutterErrors = <String>[];

class _JavascriptOutcome {
  const _JavascriptOutcome({
    required this.total,
    required this.explanationScore,
  });

  final int total;
  final int? explanationScore;
}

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

    await _tap(tester, find.text('HR'));
    await _enterLogin(
      tester,
      email: _seededStudentEmail,
      password: _seededPassword,
    );
    await _tap(tester, find.text('Sign in'));
    await _pumpUntil(
      tester,
      find.text('This is a student account. Select Student and sign in again.'),
    );
    await _checkNoFlutterException(tester);

    await _tap(tester, find.text('Student'));
    await _tap(tester, find.text('Sign in'));
    await _pumpUntil(tester, find.byTooltip('Sign out'));
    await _tap(tester, find.byTooltip('Sign out'));
    await _pumpUntil(tester, find.text('Sign in'));

    final email =
        'integration-${DateTime.now().microsecondsSinceEpoch}@skillsight.test';
    await _tap(tester, find.text('New student? Create account'));
    await _enterLogin(tester, email: email, password: _seededPassword);
    await _tap(tester, find.text('Register'));
    await _pumpUntil(tester, find.byTooltip('Sign out'));
    await _selectStudentDestination(tester, 'Profile');
    await _completeOnboarding(tester);
    await _checkNoFlutterException(tester);

    await _selectStudentDestination(tester, 'Home');
    await _pumpUntil(
      tester,
      find.byKey(const ValueKey('start-strength-discovery')),
    );
    await _tap(tester, find.byKey(const ValueKey('start-strength-discovery')));
    for (var index = 0; index < strengthPuzzles.length; index++) {
      final puzzle = strengthPuzzles[index];
      await _pumpUntil(
        tester,
        find.textContaining('Puzzle ${index + 1} of 12'),
      );
      await _tap(tester, find.text(puzzle.options[puzzle.correctIndex]).last);
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.text(
          index == strengthPuzzles.length - 1 ? 'See suggestions' : 'Next',
        ),
      );
    }
    await _pumpUntil(tester, find.text('Logic · 3/3 correct'));
    await _pumpUntil(tester, find.text('Design · 3/3 correct'));
    await _tap(tester, find.byKey(const ValueKey('starter-test-Logic')));
    await _pumpUntil(tester, find.textContaining('Question 1 of 10'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _pumpUntil(tester, find.text('Discover My Strength'));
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
      await _ensureVisible(tester, takeTestButton);
      await tester.pumpAndSettle();
      await _tap(tester, takeTestButton);
      await _pumpUntil(tester, find.textContaining('Question 1 of 10'));
      await _completeMcqTest(
        tester,
        test,
        correctAnswers: 10,
        expectedScore: 100,
      );
      if (practicalTaskSets.containsKey(test.skill)) {
        await _completePracticalTasks(
          tester,
          test.skill,
          mcqScore: 100,
          solve: true,
        );
      }
      await _expectSavedResult(test.skill, 100, verified: true);
      await _tap(tester, find.text('Retake'));
      await _pumpUntil(tester, find.textContaining('Question 1 of 10'));
      await _completeMcqTest(tester, test, correctAnswers: 0, expectedScore: 0);
      if (practicalTaskSets.containsKey(test.skill)) {
        await _completePracticalTasks(
          tester,
          test.skill,
          mcqScore: 0,
          solve: false,
        );
      }
      await _expectSavedResult(test.skill, 0, verified: false);
      await _tap(tester, find.text('Retake'));
      await _pumpUntil(tester, find.textContaining('Question 1 of 10'));
      await _completeMcqTest(
        tester,
        test,
        correctAnswers: 3,
        expectedScore: 30,
      );
      if (practicalTaskSets.containsKey(test.skill)) {
        await _completePracticalTasks(
          tester,
          test.skill,
          mcqScore: 30,
          solve: false,
        );
      }
      await _expectSavedResult(
        test.skill,
        practicalTaskSets.containsKey(test.skill) ? 15 : 30,
        verified: false,
      );
      await _tap(tester, find.text('Retake'));
      await _pumpUntil(tester, find.textContaining('Question 1 of 10'));
      await _completeMcqTest(
        tester,
        test,
        correctAnswers: 10,
        expectedScore: 100,
      );
      if (practicalTaskSets.containsKey(test.skill)) {
        await _completePracticalTasks(
          tester,
          test.skill,
          mcqScore: 100,
          solve: true,
        );
      }
      await _expectSavedResult(test.skill, 100, verified: true);
      await tester.pageBack();
      await _pumpUntil(tester, find.text('Skill Tests'));
    }

    final takeTestButtons = find.text('Take test');
    await _ensureVisible(tester, takeTestButtons.first);
    await tester.pumpAndSettle();
    await _tap(tester, takeTestButtons.first);
    await _pumpUntil(tester, find.textContaining('Question 1'));
    final javascriptOutcome = await _completeJavascriptTest(
      tester,
      correctAnswers: 5,
      solution: '''
function solve(input) {
  const distinct = [...new Set(input)].sort((a, b) => b - a);
  return distinct.length < 2 ? null : distinct[1];
}
''',
    );
    expect(javascriptOutcome.total, greaterThanOrEqualTo(80));
    await _expectSavedResult(
      'JavaScript',
      javascriptOutcome.total,
      verified: true,
    );
    await _tap(tester, find.text('Retake'));
    await _pumpUntil(tester, find.textContaining('Question 1'));
    final zeroOutcome = await _completeJavascriptTest(
      tester,
      correctAnswers: 0,
      solution: 'function solve(input) { return 0; }',
    );
    expect(zeroOutcome.total, lessThan(40));
    await _expectSavedResult('JavaScript', zeroOutcome.total, verified: false);
    await _tap(tester, find.text('Retake'));
    await _pumpUntil(tester, find.textContaining('Question 1'));
    final belowThresholdOutcome = await _completeJavascriptTest(
      tester,
      correctAnswers: 2,
      solution: 'function solve(input) { return 0; }',
    );
    expect(belowThresholdOutcome.total, lessThan(40));
    await _expectSavedResult(
      'JavaScript',
      belowThresholdOutcome.total,
      verified: false,
    );
    await _tap(tester, find.text('Retake'));
    await _pumpUntil(tester, find.textContaining('Question 1'));
    final finalJavascriptOutcome = await _completeJavascriptTest(
      tester,
      correctAnswers: 5,
      solution: '''
function solve(input) {
  const distinct = [...new Set(input)].sort((a, b) => b - a);
  return distinct.length < 2 ? null : distinct[1];
}
''',
    );
    expect(finalJavascriptOutcome.total, greaterThanOrEqualTo(80));
    await _expectSavedResult(
      'JavaScript',
      finalJavascriptOutcome.total,
      verified: true,
    );
    await tester.pageBack();
    await _pumpUntil(tester, find.text('Skill Tests'));
    await _completeOptionalJavascriptBugFix(tester);
    await _expectSavedResult(
      'JavaScript',
      finalJavascriptOutcome.total,
      verified: true,
    );

    await _selectStudentDestination(tester, 'My Skills');
    for (final test in mcqSkillTests) {
      final method = practicalTaskSets.containsKey(test.skill)
          ? 'practical'
          : 'MCQ';
      expect(
        find.textContaining(
          '${test.skill} · 100 · Strong · Verified ($method)',
        ),
        findsWidgets,
      );
    }
    await _scrollToProofCard(
      tester,
      'JavaScript',
      finalJavascriptOutcome.total,
    );
    _expectExplanationOnProofCard(tester, finalJavascriptOutcome);
    final javascriptProofCard = find.ancestor(
      of: find.text('Proof Card · JavaScript'),
      matching: find.byType(ProofCard),
    );
    final replayButton = find.descendant(
      of: javascriptProofCard,
      matching: find.widgetWithText(FilledButton, 'Watch replay'),
    );
    await _ensureVisible(tester, replayButton);
    final replayButtonWidget = tester.widget<FilledButton>(replayButton);
    expect(replayButtonWidget.onPressed, isNotNull);
    replayButtonWidget.onPressed!();
    await tester.pumpAndSettle();
    await _pumpUntil(tester, find.text('Struggle Replay'));
    expect(find.textContaining('Attempt 1 of'), findsOneWidget);
    await _checkNoFlutterException(tester);
    await tester.pageBack();
    await _pumpUntil(tester, find.text('My Skills'));

    await _selectStudentDestination(tester, 'Home');
    for (final skill in [
      'JavaScript',
      ...mcqSkillTests.map((test) => test.skill),
    ]) {
      final verifiedSkill = find.textContaining('$skill · Verified');
      await tester.dragUntilVisible(
        verifiedSkill,
        find.byType(ListView).last,
        const Offset(0, -600),
      );
      await _pumpUntil(tester, verifiedSkill);
    }

    await _selectStudentDestination(tester, 'Jobs');
    await _pumpUntil(tester, find.text('Matches my skills'));
    expect(find.text('Demo data'), findsOneWidget);
    final jobsSearchField = find.byType(TextField).first;
    await _enterText(tester, jobsSearchField, 'Frontend Developer Intern');
    await _pumpUntil(tester, find.textContaining('Met: HTML & CSS'));
    expect(find.textContaining('Met: HTML & CSS, JavaScript'), findsWidgets);
    for (final entry in {
      'Flutter Developer': 'Flutter/Dart',
      'Python Developer': 'Python',
      'Data Analyst': 'SQL',
    }.entries) {
      await _enterText(tester, jobsSearchField, entry.key);
      await _pumpUntil(tester, find.textContaining('Met: ${entry.value}'));
    }
    await _tap(tester, find.text('Matches my interests'));
    await tester.pumpAndSettle();
    await _pumpUntil(tester, find.text('Matches my interests'));
    await _enterText(tester, jobsSearchField, 'Frontend Developer Intern');
    await _pumpUntil(tester, find.text('Frontend Developer Intern'));
    final frontendJob = find.text('Pixel Theni Studio (Demo) · Hyderabad');
    await _ensureVisible(tester, frontendJob);
    await _tap(tester, frontendJob);
    await tester.pumpAndSettle();
    expect(find.textContaining('Missing: React'), findsOneWidget);
    final prepareButton = find.text('How do I get ready?').first;
    await _ensureVisible(tester, prepareButton);
    await _tap(tester, prepareButton);
    await _pumpUntil(tester, find.text('Your learning path'));
    await _ensureVisible(tester, find.text('Create weekly plan'));
    await _tap(tester, find.text('Create weekly plan'));
    await _pumpUntilEither(
      tester,
      find.text('Regenerate plan'),
      find.text('Unable to create the weekly plan. Please retry.'),
      timeout: const Duration(seconds: 80),
    );
    await _checkNoFlutterException(tester);
    await tester.pageBack();
    await _pumpUntil(tester, find.text('Jobs'));

    await _selectStudentDestination(tester, 'Skill Map');
    for (final role in [
      'Frontend Developer',
      'Flutter Developer',
      'Data Analyst',
    ]) {
      final roleSelector = find.byType(DropdownButtonFormField<String>).first;
      await _tap(tester, roleSelector);
      await tester.pumpAndSettle();
      await _tap(tester, find.text(role).last);
      await tester.pumpAndSettle();
      for (final skill in switch (role) {
        'Frontend Developer' => ['JavaScript', 'HTML & CSS'],
        'Flutter Developer' => ['Flutter/Dart', 'JavaScript'],
        _ => ['SQL', 'Python'],
      }) {
        expect(find.text(skill), findsWidgets);
        final score = skill == 'JavaScript'
            ? finalJavascriptOutcome.total
            : 100;
        expect(find.text('Verified · $score'), findsWidgets);
      }
    }

    await _tap(tester, find.byTooltip('Sign out'));
    await _pumpUntil(tester, find.text('Sign in'));
    await _tap(tester, find.text('HR'));
    await _enterLogin(tester, email: _seededHrEmail, password: _seededPassword);
    await _tap(tester, find.text('Sign in'));
    await _pumpUntil(tester, find.text('Find students'));

    final projectTitle =
        'Integration project ${DateTime.now().millisecondsSinceEpoch}';
    await _tap(tester, find.text('Projects').first);
    await _pumpUntil(tester, find.text('Post project'));
    await _tap(tester, find.byKey(const ValueKey('create-project')));
    await _pumpUntil(tester, find.text('Post a project'));
    await _enterText(
      tester,
      find.byKey(const ValueKey('project-title')),
      projectTitle,
    );
    await _enterText(
      tester,
      find.byKey(const ValueKey('project-description')),
      'Build a practical data dashboard.',
    );
    await _tap(tester, find.widgetWithText(FilterChip, 'JavaScript'));
    await _tap(tester, find.widgetWithText(FilterChip, 'SQL'));
    await _tap(tester, find.byKey(const ValueKey('save-project')));
    await _pumpUntilMissing(tester, find.text('Post a project'));
    await _pumpUntil(tester, find.text(projectTitle));
    await _pumpUntil(
      tester,
      find.text('No students have expressed interest yet.'),
    );

    final projectSignOut = find.byKey(const ValueKey('app-sign-out'));
    final signOutAction = tester.widget<IconButton>(projectSignOut).onPressed;
    expect(signOutAction, isNotNull);
    signOutAction!();
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    expect(
      FirebaseAuth.instance.currentUser,
      isNull,
      reason: 'The HR sign-out action should end the session from Projects.',
    );
    await _pumpUntil(tester, find.text('Sign in'));
    await _tap(tester, find.text('Student'));
    await _enterLogin(tester, email: email, password: _seededPassword);
    final studentSignInButton = find.widgetWithText(FilledButton, 'Sign in');
    final studentSignIn = tester
        .widget<FilledButton>(studentSignInButton)
        .onPressed;
    expect(studentSignIn, isNotNull);
    studentSignIn!();
    await _pumpUntil(tester, find.byTooltip('Sign out'));
    await _scrollToText(tester, find.text('View all jobs'));
    await _tap(tester, find.text('View all jobs'));
    await _pumpUntil(tester, find.text('Matches my skills'));
    await _tap(tester, find.text('HR projects'));
    await _scrollToText(tester, find.text(projectTitle));
    final projectId = await FirebaseFirestore.instance
        .collection('projects')
        .where('title', isEqualTo: projectTitle)
        .get()
        .then((snapshot) => snapshot.docs.single.id);
    final interestButton = find.byKey(ValueKey('project-interest-$projectId'));
    final interestLabel = find.descendant(
      of: interestButton,
      matching: find.text('Interested'),
    );
    final withdrawInterestLabel = find.descendant(
      of: interestButton,
      matching: find.text('Withdraw interest'),
    );
    await _pumpUntil(tester, interestLabel);
    await _tap(tester, interestButton);
    await _pumpUntil(tester, withdrawInterestLabel);

    await UserService().updateProfile({'hrVisible': false});
    await _pumpUntil(
      tester,
      find.textContaining('Turn on HR visibility in Profile'),
    );
    await _scrollToText(tester, interestLabel);
    expect(tester.widget<FilledButton>(interestButton).onPressed, isNull);

    await UserService().updateProfile({'hrVisible': true});
    await _pumpUntil(tester, interestLabel);
    await _tap(tester, interestButton);
    await _pumpUntil(tester, withdrawInterestLabel);
    await _tap(tester, interestButton);
    await _pumpUntil(tester, interestLabel);
    await _tap(tester, interestButton);
    await _pumpUntil(tester, withdrawInterestLabel);
    await _checkNoFlutterException(tester);

    final studentSignOutButton = find.byKey(const ValueKey('app-sign-out'));
    final studentSignOut = tester
        .widget<IconButton>(studentSignOutButton)
        .onPressed;
    expect(studentSignOut, isNotNull);
    studentSignOut!();
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    expect(FirebaseAuth.instance.currentUser, isNull);
    await _pumpUntil(tester, find.text('Sign in'));
    await _tap(tester, find.text('HR'));
    await _enterLogin(tester, email: _seededHrEmail, password: _seededPassword);
    await _tap(tester, find.text('Sign in'));
    await _pumpUntil(tester, find.text('Find students'));
    await _tap(tester, find.text('Projects').first);
    await _scrollToText(tester, find.text(projectTitle));
    final hrProjectCard = find.byKey(ValueKey('hr-project-$projectId'));
    await _pumpUntil(
      tester,
      find.descendant(
        of: hrProjectCard,
        matching: find.text('Interested students (1)'),
      ),
    );
    await _pumpUntil(
      tester,
      find.descendant(
        of: hrProjectCard,
        matching: find.text('Integration Student'),
      ),
    );
    await _pumpUntil(
      tester,
      find.descendant(
        of: hrProjectCard,
        matching: find.text('Proof Card · JavaScript'),
      ),
    );
    expect(find.text('Verified (practical)'), findsWidgets);
    await _tap(tester, find.text('Find students').first);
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
    for (final skill in [
      ...mcqSkillTests.map((test) => test.skill),
      'JavaScript',
    ]) {
      final skillSelector = find.byType(DropdownButtonFormField<String>).first;
      await _tap(tester, skillSelector);
      await tester.pumpAndSettle();
      await _tap(tester, find.text(skill).last);
      await tester.pumpAndSettle();
      await _pumpUntil(
        tester,
        find.textContaining(
          '$skill · ${skill == 'JavaScript' ? finalJavascriptOutcome.total : 100}',
        ),
      );
    }
    final skillSelector = find.byType(DropdownButtonFormField<String>).first;
    await _tap(tester, skillSelector);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('JavaScript').last);
    final viewProfileButton = find
        .widgetWithText(FilledButton, 'View profile')
        .first;
    await _ensureVisible(tester, viewProfileButton);
    tester.widget<FilledButton>(viewProfileButton).onPressed!();
    await tester.pumpAndSettle();
    await _pumpUntil(tester, find.text('Email: $email'));
    await _scrollToProofCard(
      tester,
      'JavaScript',
      finalJavascriptOutcome.total,
      expectsBadge: false,
    );
    _expectExplanationOnProofCard(tester, finalJavascriptOutcome);
    await _scrollToText(tester, find.text('Shortlist'));
    await _tap(tester, find.text('Shortlist'));
    await _pumpUntil(tester, find.text('HR status: Shortlisted'));
    await _checkNoFlutterException(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await _pumpUntil(tester, find.byTooltip('Sign out'));
    await _tap(tester, find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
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
  final emailField = _formField('Email');
  final passwordField = _formField('Password');
  expect(emailField, findsOneWidget);
  expect(passwordField, findsOneWidget);
  await tester.enterText(emailField, email);
  await tester.enterText(passwordField, password);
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
  await _tap(tester, find.byIcon(Icons.add).first);
  await _enterText(tester, find.byType(TextField).at(1), 'English');
  await _tap(tester, find.byIcon(Icons.add).last);
  await _tapVisibleText(tester, 'Save and continue');

  await _pumpUntil(tester, find.textContaining('Step 5 of 6'));
  await _tap(tester, find.widgetWithText(FilterChip, 'Frontend Developer'));
  await _tap(tester, find.text('Job or internship'));
  await tester.pumpAndSettle();
  await _tap(tester, find.text('internship').last);
  await _enterText(tester, find.byType(TextField).first, 'Remote');
  await _tap(tester, find.byIcon(Icons.add).first);
  await _tapVisibleText(tester, 'Save and continue');

  await _pumpUntil(tester, find.textContaining('Step 6 of 6'));
  await _tap(tester, find.text('Let HR see my profile and contact me'));
  await _tapVisibleText(tester, 'Finish');
  await _pumpUntil(tester, find.text('Edit profile'));
}

Future<void> _enterField(
  WidgetTester tester,
  String label,
  String value,
) async {
  final field = _formField(label);
  expect(field, findsOneWidget, reason: 'Missing form field "$label".');
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

Finder _formField(String label) {
  return find.ancestor(
    of: find.text(label, skipOffstage: false),
    matching: find.byType(TextFormField),
  );
}

Future<void> _enterText(
  WidgetTester tester,
  Finder finder,
  String value,
) async {
  expect(finder, findsOneWidget, reason: 'Missing text field for input.');
  await tester.enterText(finder, value);
  await tester.pumpAndSettle();
}

Future<void> _tapVisibleText(WidgetTester tester, String label) async {
  final finder = find.text(label, skipOffstage: false);
  await _ensureVisible(tester, finder);
  await tester.pumpAndSettle();
  expect(
    finder,
    findsOneWidget,
    reason:
        'Unable to find $label after scrolling: ${tester.allWidgets.whereType<Text>().map((text) => text.data).whereType<String>().toList()}',
  );
  await _tap(tester, finder);
}

Future<void> _completeMcqTest(
  WidgetTester tester,
  McqSkillTest test, {
  required int correctAnswers,
  required int expectedScore,
}) async {
  for (var index = 0; index < test.questions.length; index++) {
    final question = test.questions[index];
    final answerIndex = index < correctAnswers
        ? question.correctIndex
        : (question.correctIndex + 1) % question.options.length;
    final answer = find.text(question.options[answerIndex]);
    expect(
      answer,
      findsWidgets,
      reason:
          'Missing ${test.skill} question ${index + 1} answer: ${tester.allWidgets.whereType<Text>().map((text) => text.data).whereType<String>().toList()}',
    );
    await _tap(tester, answer.last);
    final action = index == test.questions.length - 1
        ? 'Review answers'
        : 'Next';
    await _tap(tester, find.text(action));
    await tester.pumpAndSettle();
  }
  await _pumpUntil(tester, find.text('Finish test'));
  await _tap(tester, find.text('Finish test'));
  if (practicalTaskSets.containsKey(test.skill)) {
    await _pumpUntil(tester, find.textContaining('Task 1 of 2'));
    return;
  }
  await _pumpUntil(tester, find.text('$expectedScore / 100'));
  expect(
    find.text(
      expectedScore >= 40
          ? '${test.skill} was verified.'
          : 'Keep practising and retake the test.',
    ),
    findsOneWidget,
  );
  await _checkNoFlutterException(tester);
}

Future<void> _completePracticalTasks(
  WidgetTester tester,
  String skill, {
  required int mcqScore,
  required bool solve,
}) async {
  for (var taskIndex = 0; taskIndex < 2; taskIndex++) {
    await _pumpUntil(tester, find.textContaining('Task ${taskIndex + 1} of 2'));
    final noteField = find.byKey(ValueKey('practical-change-note-$taskIndex'));
    final htmlField = find.byKey(ValueKey('practical-html-$taskIndex'));
    final cssField = find.byKey(ValueKey('practical-css-$taskIndex'));
    final codeField = find.byKey(ValueKey('practical-code-$taskIndex'));
    final checkCount = skill == 'SQL' ? 1 : 3;

    if (solve) {
      await _enterText(
        tester,
        noteField,
        'The starter output fails the task checks, so I traced the relevant condition and layout.',
      );
      final starterSummary = await _runPracticalChecks(tester);
      expect(
        starterSummary,
        isNot('Checks: $checkCount/$checkCount passed'),
        reason: '$skill task ${taskIndex + 1} starter should contain a bug.',
      );
    }

    if (skill == 'HTML & CSS') {
      final html = solve
          ? taskIndex == 0
                ? '''
<main>
  <h1>Student profile</h1>
  <article class="profile-card">
    <button type="button">View profile</button>
  </article>
</main>
'''
                : '''
<section class="filters">
  <label for="role">Role</label>
  <select id="role"><option>Developer</option></select>
  <button class="apply" type="button">Apply filters</button>
</section>
'''
          : '';
      final css = solve
          ? taskIndex == 0
                ? '.profile-card { display: flex; gap: 12px; }'
                : '.filters { display: grid; gap: 8px; }'
          : '';
      if (!solve) {
        await _enterText(tester, htmlField, '');
        await _enterText(tester, cssField, '');
      } else {
        await _enterText(tester, htmlField, html);
        await _enterText(tester, cssField, css);
      }
    } else if (skill == 'SQL') {
      final query = solve
          ? taskIndex == 0
                ? 'SELECT name FROM employees WHERE active = 1 ORDER BY name;'
                : '''
SELECT c.name, SUM(o.amount) AS total_spent
FROM customers c
JOIN orders o ON o.customer_id = c.id
GROUP BY c.id, c.name
ORDER BY c.name;
'''
          : 'SELECT * FROM missing_table;';
      await _enterText(tester, codeField, query);
    } else if (skill == 'Python') {
      final code = solve
          ? taskIndex == 0
                ? '''
def normalize_names(names):
    return [name.strip().title() for name in names]
'''
                : '''
def count_by_status(records):
    counts = {}
    for record in records:
        status = record["status"]
        counts[status] = counts.get(status, 0) + 1
    return counts
'''
          : taskIndex == 0
          ? 'def normalize_names(names): return None'
          : 'def count_by_status(records): return None';
      await _enterText(tester, codeField, code);
    } else {
      throw StateError('No practical task exists for $skill.');
    }

    await _enterText(
      tester,
      noteField,
      solve
          ? 'I fixed the broken task logic and confirmed each expected case passes.'
          : 'I confirmed this incorrect submission fails every deterministic check.',
    );
    final finalSummary = await _runPracticalChecks(tester);
    expect(
      finalSummary,
      'Checks: ${solve ? checkCount : 0}/$checkCount passed',
      reason:
          '$skill task ${taskIndex + 1} did not report the expected checks.',
    );

    if (taskIndex == 0) {
      final nextButton = find.byKey(const ValueKey('practical-next'));
      await _ensureVisible(tester, nextButton);
      await tester.pumpAndSettle();
      await _tap(tester, nextButton);
    }
  }

  final expectedScore = calculatePracticalSkillTestScore(
    mcqScore: mcqScore,
    practicalScore: solve ? 100 : 0,
  );
  final finishButton = find.byKey(const ValueKey('practical-finish'));
  await _ensureVisible(tester, finishButton);
  await tester.pumpAndSettle();
  await _tap(tester, finishButton);
  await _pumpUntil(tester, find.text('$expectedScore / 100'));
  expect(find.text('$skill result'), findsOneWidget);
  await _checkNoFlutterException(tester);
}

Future<String> _runPracticalChecks(WidgetTester tester) async {
  final runButton = find.byKey(const ValueKey('practical-run'));
  await _ensureVisible(tester, runButton);
  await tester.pumpAndSettle();
  await _tap(tester, runButton);
  await _pumpUntil(
    tester,
    find.textContaining('Checks: '),
    timeout: const Duration(seconds: 120),
  );
  return tester.widget<Text>(find.textContaining('Checks: ').first).data!;
}

Future<void> _completeOptionalJavascriptBugFix(WidgetTester tester) async {
  final taskButton = find.text('Try optional bug-fix');
  await _ensureVisible(tester, taskButton);
  await tester.pumpAndSettle();
  await _tap(tester, taskButton);
  await _pumpUntil(tester, find.text('Fix the active-job filter'));

  await _enterText(
    tester,
    find.byKey(const ValueKey('javascript-bugfix-note')),
    'The starter includes inactive jobs, so I checked whether the predicate compares or assigns the flag.',
  );
  await _tap(tester, find.byKey(const ValueKey('javascript-bugfix-run')));
  await _pumpUntil(tester, find.text('Checks: 1/3 passed'));

  await _enterText(
    tester,
    find.byKey(const ValueKey('javascript-bugfix-code')),
    '''
function solve(input) {
  return input.jobs.filter((job) => job.active === true);
}
''',
  );
  await _enterText(
    tester,
    find.byKey(const ValueKey('javascript-bugfix-note')),
    'I replaced the assignment with strict equality, then checked inactive-only and mixed inputs.',
  );
  await _tap(tester, find.byKey(const ValueKey('javascript-bugfix-run')));
  await _pumpUntil(tester, find.text('Checks: 3/3 passed'));
  await _tap(tester, find.byKey(const ValueKey('javascript-bugfix-finish')));
  await _pumpUntil(tester, find.text('100 / 100'));
  expect(
    find.textContaining('does not change your JavaScript test result'),
    findsOneWidget,
  );

  await _tap(tester, find.text('Watch replay'));
  await _pumpUntil(tester, find.text('Struggle Replay'));
  expect(find.text('Task: active job filter'), findsOneWidget);
  await _tap(tester, find.byTooltip('Next'));
  await _pumpUntil(
    tester,
    find.text(
      'What I changed: I replaced the assignment with strict equality, then checked inactive-only and mixed inputs.',
    ),
  );
  await tester.pageBack();
  await tester.pumpAndSettle();
  await tester.pageBack();
  await _pumpUntil(tester, find.text('Skill Tests'));
}

Future<_JavascriptOutcome> _completeJavascriptTest(
  WidgetTester tester, {
  required int correctAnswers,
  required String solution,
}) async {
  for (var index = 0; index < javascriptMcqs.length; index++) {
    final question = javascriptMcqs[index];
    final answerIndex = index < correctAnswers
        ? question.correctIndex
        : (question.correctIndex + 1) % question.options.length;
    await _tap(tester, find.text(question.options[answerIndex]).last);
    final action = index == javascriptMcqs.length - 1
        ? 'Review answers'
        : 'Next';
    await _tap(tester, find.text(action));
    await tester.pumpAndSettle();
  }
  await _tap(tester, find.text('Continue to coding'));
  await _pumpUntil(tester, find.text('JavaScript code'));
  await _enterText(tester, find.byType(TextField).first, solution);
  await _tap(tester, find.text('Run'));
  await _pumpUntil(tester, find.text('Case 6'));
  await _ensureVisible(tester, find.text('Continue to explain-back'));
  await tester.pumpAndSettle();
  await _tap(tester, find.text('Continue to explain-back'));
  await _pumpUntil(tester, find.text('Explain-Back'));
  final fallbackButton = find.text('Continue without AI scoring');
  final answerField = find.byWidgetPredicate(
    (widget) =>
        widget is TextField && widget.decoration?.labelText == 'Your answer',
  );
  await _pumpUntilEither(
    tester,
    answerField,
    fallbackButton,
    timeout: const Duration(seconds: 80),
  );
  if (answerField.evaluate().isEmpty) {
    await _tap(tester, fallbackButton);
    await _pumpUntil(tester, answerField);
  }
  final answerFields = find.byType(TextField);
  await _enterText(tester, answerFields.at(0), 'I track distinct values.');
  await _enterText(
    tester,
    answerFields.at(1),
    'I return null if there are fewer than two.',
  );
  await _tap(tester, find.text('Finish'));
  final resultPage = find.text('JavaScript result');
  await _pumpUntilEither(
    tester,
    resultPage,
    fallbackButton,
    timeout: const Duration(seconds: 80),
  );
  if (resultPage.evaluate().isEmpty) {
    await _tap(tester, fallbackButton);
    await _tap(tester, find.text('Finish'));
  }
  await _pumpUntil(tester, find.text('JavaScript result'));
  final scoreFinder = find.byWidgetPredicate(
    (widget) =>
        widget is Text && RegExp(r'^\d+ / 100$').hasMatch(widget.data ?? ''),
  );
  expect(scoreFinder, findsOneWidget);
  final total = int.parse(
    tester.widget<Text>(scoreFinder).data!.split(' ').first,
  );
  final explanationScoreFinder = find.byWidgetPredicate(
    (widget) =>
        widget is Text &&
        RegExp(r'^Explanation: \d+$').hasMatch(widget.data ?? ''),
  );
  final explanationScore = explanationScoreFinder.evaluate().isEmpty
      ? null
      : int.parse(
          tester
              .widget<Text>(explanationScoreFinder)
              .data!
              .replaceFirst('Explanation: ', ''),
        );
  if (explanationScore == null) {
    expect(find.text('Explanation not scored'), findsOneWidget);
  }
  expect(
    find.text(
      total >= 40
          ? 'Your JavaScript skill was verified.'
          : 'Keep practising and try again.',
    ),
    findsOneWidget,
  );
  return _JavascriptOutcome(total: total, explanationScore: explanationScore);
}

void _expectExplanationOnProofCard(
  WidgetTester tester,
  _JavascriptOutcome outcome,
) {
  final proofCard = find.ancestor(
    of: find.text('Proof Card · JavaScript'),
    matching: find.byType(ProofCard),
  );
  if (outcome.explanationScore == null) {
    expect(
      find.descendant(
        of: proofCard,
        matching: find.text('Explanation not scored'),
      ),
      findsOneWidget,
    );
  } else {
    expect(
      find.descendant(
        of: proofCard,
        matching: find.text('Explanation: ${outcome.explanationScore}/100'),
      ),
      findsOneWidget,
    );
  }
}

Future<void> _pumpUntilEither(
  WidgetTester tester,
  Finder first,
  Finder second, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (first.evaluate().isEmpty &&
      second.evaluate().isEmpty &&
      DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(
    first.evaluate().isNotEmpty || second.evaluate().isNotEmpty,
    isTrue,
    reason:
        'Neither expected element appeared. Page text: ${tester.allWidgets.whereType<Text>().map((text) => text.data).whereType<String>().toList()}',
  );
}

Future<void> _expectSavedResult(
  String skill,
  int expectedScore, {
  required bool verified,
}) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  expect(uid, isNotNull);

  final firestore = FirebaseFirestore.instance;
  final result = await firestore
      .collection('testResults')
      .doc(skillResultDocumentId(uid!, skill))
      .get();
  expect(result.data()?['total'], expectedScore);
  final expectedMethod =
      skill == 'JavaScript' || practicalTaskSets.containsKey(skill)
      ? 'practical'
      : 'mcq';
  expect(result.data()?['method'], expectedMethod);

  final user = await firestore.collection('users').doc(uid).get();
  final rawVerifiedSkills = user.data()?['verifiedSkills'];
  final rawSkill = rawVerifiedSkills is Map
      ? rawVerifiedSkills[skillKey(skill)]
      : null;
  if (verified) {
    expect(rawSkill, isA<Map>());
    if (rawSkill is Map) {
      expect(rawSkill['score'], expectedScore);
      expect(rawSkill['method'], expectedMethod);
    }
  } else {
    expect(rawSkill, isNull);
  }
}

Future<void> _selectStudentDestination(
  WidgetTester tester,
  String destination,
) async {
  if (find.byType(NavigationBar).evaluate().isNotEmpty) {
    if (['Home', 'Jobs', 'Skill Test', 'My Skills'].contains(destination)) {
      await _tap(tester, find.text(destination).last);
    } else {
      await _tap(tester, find.text('More'));
      await tester.pumpAndSettle();
      await _tap(tester, find.text(destination).last);
    }
  } else {
    await _tap(tester, find.text(destination).first);
  }
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget, reason: 'Missing tappable element.');
  await tester.tap(finder);
}

Future<void> _scrollToProofCard(
  WidgetTester tester,
  String skill,
  int score, {
  bool expectsBadge = true,
}) async {
  final proofCard = find.text('Proof Card · $skill');
  final listView = find.byType(ListView).last;
  for (
    var attempt = 0;
    attempt < 12 && proofCard.evaluate().isEmpty;
    attempt++
  ) {
    await tester.drag(listView, const Offset(0, -600));
    await tester.pumpAndSettle();
  }
  await _pumpUntil(tester, proofCard);
  await _ensureVisible(tester, proofCard);
  await _pumpUntil(tester, proofCard);
  if (expectsBadge) {
    expect(
      find.textContaining('$skill · $score ·').last,
      findsWidgets,
      reason: 'Missing verified $skill badge.',
    );
  } else {
    expect(find.text('Total: $score/100'), findsWidgets);
  }
}

Future<void> _scrollToText(WidgetTester tester, Finder finder) async {
  final listView = find.byType(ListView).last;
  for (var attempt = 0; attempt < 12 && finder.evaluate().isEmpty; attempt++) {
    await tester.drag(listView, const Offset(0, -600));
    await tester.pumpAndSettle();
  }
  await _pumpUntil(tester, finder);
  await _ensureVisible(tester, finder);
  await tester.pumpAndSettle();
}

Future<void> _ensureVisible(WidgetTester tester, Finder finder) async {
  expect(
    finder,
    findsOneWidget,
    reason: 'Missing element to scroll into view.',
  );
  await tester.ensureVisible(finder);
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

Future<void> _pumpUntilMissing(WidgetTester tester, Finder finder) async {
  final end = DateTime.now().add(const Duration(seconds: 30));
  while (finder.evaluate().isNotEmpty && DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(
    finder,
    findsNothing,
    reason:
        'Unexpected widget remains: ${tester.allWidgets.whereType<Text>().map((text) => text.data).whereType<String>().toList()}',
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

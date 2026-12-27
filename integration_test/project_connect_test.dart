// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:skillsight/data/skills.dart';
import 'package:skillsight/firebase_options.dart';
import 'package:skillsight/models/app_user.dart';
import 'package:skillsight/models/test_result.dart';
import 'package:skillsight/screens/hr/projects_page.dart';
import 'package:skillsight/screens/student/project_connect_page.dart';

const _hrEmail = 'hr-seed@skillsight.test';
const _studentEmail = 'student-seed@skillsight.test';
const _password = 'SkillSightTest123!';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('HR project interest is visible with the student Proof Card', (
    tester,
  ) async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);

    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: _studentEmail,
      password: _password,
    );
    final student = FirebaseAuth.instance.currentUser!;
    final studentData = <String, dynamic>{
      'name': 'Integration Student',
      'email': _studentEmail,
      'role': 'student',
      'hrVisible': true,
      'onboardingComplete': true,
      'verifiedSkills': {
        'JavaScript': {'score': 85, 'level': 'Strong', 'method': 'practical'},
      },
    };
    final resultId = skillResultDocumentId(student.uid, 'JavaScript');
    await FirebaseFirestore.instance
        .collection('testResults')
        .doc(resultId)
        .set(
          TestResult(
            documentId: resultId,
            uid: student.uid,
            skill: 'JavaScript',
            method: 'practical',
            mcqScore: 80,
            codeScore: 90,
            explainScore: null,
            explainStatus: 'not_scored',
            total: 85,
            level: 'Strong',
            attempts: const [],
            pasteCount: 0,
            questions: const [],
            answers: const [],
            feedback: '',
            journeySummary: '',
            createdAt: DateTime.now(),
          ).toMap(),
        );

    await FirebaseAuth.instance.signOut();
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: _hrEmail,
      password: _password,
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HrProjectsPage())),
    );

    final projectTitle =
        'Chrome project ${DateTime.now().millisecondsSinceEpoch}';
    await _pumpUntil(tester, find.text('Post project'));
    await _tap(tester, find.byKey(const ValueKey('create-project')));
    await _pumpUntil(tester, find.text('Post a project'));
    await tester.enterText(
      find.byKey(const ValueKey('project-title')),
      projectTitle,
    );
    await tester.enterText(
      find.byKey(const ValueKey('project-description')),
      'Build a practical JavaScript dashboard.',
    );
    await _tap(tester, find.widgetWithText(FilterChip, 'JavaScript'));
    await _tap(tester, find.byKey(const ValueKey('save-project')));
    await _pumpUntilMissing(tester, find.text('Post a project'));
    await _pumpUntil(tester, find.text(projectTitle));

    final projectId = await FirebaseFirestore.instance
        .collection('projects')
        .where('hrId', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
        .where('title', isEqualTo: projectTitle)
        .get()
        .then((snapshot) => snapshot.docs.single.id);

    await FirebaseAuth.instance.signOut();
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: _studentEmail,
      password: _password,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProjectConnectPage(
            user: AppUser.fromMap(studentData, student.uid),
          ),
        ),
      ),
    );

    final interestButton = find.byKey(ValueKey('project-interest-$projectId'));
    final interestedLabel = find.descendant(
      of: interestButton,
      matching: find.text('Interested'),
    );
    final withdrawLabel = find.descendant(
      of: interestButton,
      matching: find.text('Withdraw interest'),
    );
    await _pumpUntil(tester, find.text(projectTitle));
    await _pumpUntil(tester, interestedLabel);
    await _tap(tester, interestButton);
    await _pumpUntil(tester, withdrawLabel);
    await _tap(tester, interestButton);
    await _pumpUntil(tester, interestedLabel);
    await _tap(tester, interestButton);
    await _pumpUntil(tester, withdrawLabel);

    await FirebaseAuth.instance.signOut();
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: _hrEmail,
      password: _password,
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HrProjectsPage())),
    );
    final hrProject = find.byKey(ValueKey('hr-project-$projectId'));
    await _pumpUntil(
      tester,
      find.descendant(
        of: hrProject,
        matching: find.text('Interested students (1)'),
      ),
    );
    await _pumpUntil(
      tester,
      find.descendant(
        of: hrProject,
        matching: find.text('Integration Student'),
      ),
    );
    await _pumpUntil(
      tester,
      find.descendant(
        of: hrProject,
        matching: find.text('Proof Card · JavaScript'),
      ),
    );
    expect(find.text('Verified (practical)'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(
    finder,
    findsWidgets,
    reason: tester.allWidgets
        .whereType<Text>()
        .map((text) => text.data)
        .whereType<String>()
        .join(' | '),
  );
}

Future<void> _pumpUntilMissing(WidgetTester tester, Finder finder) async {
  final deadline = DateTime.now().add(const Duration(seconds: 30));
  while (finder.evaluate().isNotEmpty && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsNothing);
}

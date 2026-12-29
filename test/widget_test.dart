// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:skillsight/screens/auth_screen.dart';
import 'package:skillsight/models/app_user.dart';
import 'package:skillsight/models/test_result.dart';
import 'package:skillsight/screens/student/profile_page.dart';
import 'package:skillsight/theme/app_theme.dart';
import 'package:skillsight/widgets/explain_back_step.dart';
import 'package:skillsight/widgets/proof_card.dart';
import 'package:skillsight/widgets/role_selector.dart';

void main() {
  testWidgets('app theme renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: const Scaffold(body: Center(child: Text('SkillSight AI'))),
      ),
    );

    expect(find.text('SkillSight AI'), findsOneWidget);
  });

  testWidgets('login selector switches role and shows mismatch error',
      (WidgetTester tester) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          body: Column(
            children: [
              RoleSelector(
                selectedRole: 'student',
                onChanged: (role) => selected = role,
              ),
              const RoleErrorMessage(
                message: 'This is a student account.',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('This is a student account.'), findsOneWidget);
    final selector = tester.widget<SegmentedButton<String>>(
      find.byType(SegmentedButton<String>),
    );
    expect(
      selector.style?.foregroundColor?.resolve({WidgetState.selected}),
      Colors.white,
    );
    await tester.tap(find.text('HR'));
    await tester.pump();

    expect(selected, 'hr');
  });

  testWidgets('failed sign-in stays on login screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: AuthScreen(
          initialRole: 'student',
          authUser: null,
          onRoleVerified: (_) {},
          signIn: (_, _) async {
            throw FirebaseAuthException(
              code: 'wrong-password',
              message: 'bad password',
            );
          },
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'student@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password',
    );
    await tester.ensureVisible(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('Explain-Back offers continuing without AI after failure',
      (WidgetTester tester) async {
    var continuedWithoutAi = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          body: ExplainBackStep(
            questions: const [],
            answerControllers: const [],
            isLoading: false,
            isSubmitting: false,
            error: 'AI request timed out.',
            onRetry: () {},
            canContinueWithoutAi: true,
            usingStaticQuestions: false,
            onContinueWithoutAi: () => continuedWithoutAi = true,
            onFinish: () {},
            onAnswerChanged: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('Continue without AI scoring'));

    expect(continuedWithoutAi, isTrue);
  });

  testWidgets('Proof Card clearly labels an unscored explanation',
      (WidgetTester tester) async {
    final result = TestResult.fromMap(<String, dynamic>{
      'uid': 'student-1',
      'skill': 'JavaScript',
      'explainStatus': 'not_scored',
      'proctoringMode': 'tab_only',
      'proctorWarnings': 2,
      'questions': ['Question one', 'Question two'],
      'answers': ['Answer one', 'Answer two'],
    }, 'student-1_javascript');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          body: ListView(children: [ProofCard(result: result)]),
        ),
      ),
    );

    expect(find.text('Explanation not scored'), findsOneWidget);
    expect(find.text('Explanation: null/100'), findsNothing);
    expect(find.text('Proctoring: Tab monitoring only'), findsOneWidget);
    expect(find.text('Proctor warnings: 2'), findsOneWidget);
  });

  testWidgets('role mismatch signs out and resets selection on the login',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: const _RoleMismatchHarness(),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'student@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password',
    );
    await tester.ensureVisible(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(
      find.text('This is a student account. Select Student and sign in again.'),
      findsOneWidget,
    );
    expect(
      tester.widget<RoleSelector>(find.byType(RoleSelector)).selectedRole,
      'student',
    );
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('profile view fits a narrow screen', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const user = AppUser(
      uid: 'uid-1',
      name: 'Student Name',
      email: 'student@example.com',
      role: 'student',
      phone: '123',
      city: 'City',
      college: 'College',
      degree: 'BSc',
      year: '3',
      cgpa: 8.5,
      skills: {'JavaScript': 'Intermediate'},
      certifications: ['Certificate'],
      projects: [
        UserProject(
          title: 'Project',
          desc: 'Description',
          link: 'https://example.com',
        ),
      ],
      languages: ['English'],
      preferredRoles: ['Frontend Developer'],
      jobPreference: 'job',
      preferredLocations: ['Remote'],
      verifiedSkills: {},
      hrVisible: false,
      onboardingStep: 0,
      onboardingComplete: true,
      weeklyPlans: {},
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: const Scaffold(body: ProfilePage(user: user)),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Edit profile'), findsOneWidget);
  });
}

class _RoleMismatchHarness extends StatefulWidget {
  const _RoleMismatchHarness();

  @override
  State<_RoleMismatchHarness> createState() => _RoleMismatchHarnessState();
}

class _RoleMismatchHarnessState extends State<_RoleMismatchHarness> {
  User? _user;

  @override
  Widget build(BuildContext context) {
    return AuthScreen(
      initialRole: 'hr',
      authUser: _user,
      onRoleVerified: (_) {},
      signIn: (_, _) async {
        setState(() {
          _user = _TestUser();
        });
        return 'test-uid';
      },
      loadRole: (_) async => 'student',
      signOut: () async {
        setState(() {
          _user = null;
        });
      },
    );
  }
}

class _TestUser implements User {
  @override
  String get uid => 'test-uid';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

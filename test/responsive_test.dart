// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/models/app_user.dart';
import 'package:skillsight/models/demo_job.dart';
import 'package:skillsight/screens/auth_screen.dart';
import 'package:skillsight/screens/student/profile_page.dart';
import 'package:skillsight/screens/student/student_home_page.dart';
import 'package:skillsight/theme/app_theme.dart';
import 'package:skillsight/widgets/app_widgets.dart';

final _responsiveUser = AppUser.fromMap({
  'name': 'Riya Student',
  'role': 'student',
  'skills': {'JavaScript': 'Intermediate'},
  'verifiedSkills': {
    'JavaScript': {'score': 82, 'level': 'Strong', 'method': 'practical'},
  },
  'preferredRoles': ['Frontend Developer'],
  'onboardingComplete': true,
}, 'responsive-student');

const _destinations = <AppDestination>[
  AppDestination(
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
  ),
  AppDestination(
    label: 'Jobs',
    icon: Icons.work_outline,
    selectedIcon: Icons.work,
  ),
  AppDestination(
    label: 'Skill Test',
    icon: Icons.quiz_outlined,
    selectedIcon: Icons.quiz,
  ),
  AppDestination(
    label: 'My Skills',
    icon: Icons.workspace_premium_outlined,
    selectedIcon: Icons.workspace_premium,
  ),
  AppDestination(
    label: 'Profile',
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
  ),
];

void main() {
  for (final width in [390.0, 1280.0]) {
    testWidgets('login layout has no overflow at ${width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: AuthScreen(
            initialRole: 'student',
            authUser: null,
            onRoleVerified: (_) {},
            signIn: (_, _) async => null,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('SkillSight AI'), findsOneWidget);
      expect(find.text('Build skills. Prove what you know.'), findsOneWidget);
      expect(find.text('Proof Card · Sample'), findsNothing);
      expect(find.text('Welcome back'), findsOneWidget);
      final cardRect = tester.getRect(find.byType(SectionCard));
      expect(cardRect.width, lessThanOrEqualTo(440));
      expect(cardRect.center.dx, closeTo(width / 2, 1));
    });

    testWidgets('app shell adapts navigation at ${width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: AppShell(
            title: 'Home',
            destinations: _destinations,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            onSignOut: () async {},
            child: ListView(
              padding: EdgeInsets.all(24),
              children: [
                PageHeader(title: 'Home'),
                SectionCard(child: Text('Responsive content')),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      if (width < 800) {
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.text('More'), findsOneWidget);
      } else {
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.text('SkillSight AI'), findsOneWidget);
      }
    });

    testWidgets('student home and profile fit at ${width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: Scaffold(
            body: StudentHomePage(
              user: _responsiveUser,
              onOpenJobs: () {},
              onCompleteProfile: () {},
              onLearnNext: () {},
              onStartStarterTest: (_) {},
              onStartProjectViva: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: Scaffold(body: ProfilePage(user: _responsiveUser)),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('student home in app shell fits at ${width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: AppShell(
            title: 'SkillSight AI',
            destinations: _destinations,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
            onSignOut: () async {},
            child: StudentHomePage(
              user: _responsiveUser,
              onOpenJobs: () {},
              onCompleteProfile: () {},
              onLearnNext: () {},
              onStartStarterTest: (_) {},
              onStartProjectViva: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('job card fits at ${width.toInt()}px', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final job = DemoJob(
        id: 'responsive-job',
        title: 'Frontend Software Engineer',
        role: 'Frontend Developer',
        company: 'SkillSight',
        location: 'Remote',
        type: 'job',
        stipendOrSalary: '',
        requiredSkills: ['JavaScript', 'HTML & CSS'],
        description: 'Build accessible product experiences.',
        applyUrl: '',
        deadline: DateTime(2030),
        isDemo: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: Scaffold(
            body: ListView(
              children: [
                JobCard(
                  job: job,
                  matchPercent: 75,
                  matchedSkills: const ['JavaScript'],
                  missingSkills: const ['HTML & CSS'],
                  onApply: () {},
                  onPrepare: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('loading skeleton fits a constrained panel', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(height: 212, child: LoadingSkeleton()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/screens/auth_screen.dart';
import 'package:skillsight/theme/app_theme.dart';
import 'package:skillsight/widgets/app_widgets.dart';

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
      expect(find.text('Proof Card · Sample'), findsOneWidget);
      expect(find.text('Welcome back'), findsOneWidget);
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
  }
}

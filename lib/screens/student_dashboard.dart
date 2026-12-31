// ignore_for_file: deprecated_member_use

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/user_service.dart';
import 'student/jobs_page.dart';
import 'student/proctored_skill_test_page.dart';
import 'student/mcq_skill_test_page.dart';
import 'student/javascript_skill_test_page.dart';
import 'student/my_skills_page.dart';
import 'student/profile_page.dart';
import 'student/project_viva_page.dart';
import 'student/skill_map_page.dart';
import 'student/skill_test_page.dart';
import 'student/student_home_page.dart';
import 'student/study_guide_page.dart';
import '../data/seed.dart';
import '../widgets/app_widgets.dart';
import '../widgets/page_state.dart';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedIndex = 0;

  static const _destinations = <AppDestination>[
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
    AppDestination(
      label: 'Skill Map',
      icon: Icons.map_outlined,
      selectedIcon: Icons.map,
    ),
    AppDestination(
      label: 'Study Guide',
      icon: Icons.menu_book_outlined,
      selectedIcon: Icons.menu_book,
    ),
  ];

  void _selectDestination(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _startStarterTest(String skill) {
    if (skill == 'JavaScript') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProctoredSkillTestPage(
            title: 'JavaScript skill test',
            onEnded: _returnToSkillTests,
            testBuilder: (session) =>
                JavascriptSkillTestPage(proctoring: session),
          ),
        ),
      );
      return;
    }
    final test = mcqSkillTests.where((test) => test.skill == skill);
    if (test.isEmpty) {
      throw StateError('No starter test is available for $skill.');
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProctoredSkillTestPage(
          title: '${test.first.skill} skill test',
          onEnded: _returnToSkillTests,
          testBuilder: (session) =>
              McqSkillTestPage(test: test.first, proctoring: session),
        ),
      ),
    );
  }

  void _returnToSkillTests() {
    if (mounted) {
      setState(() {
        _selectedIndex = 2;
      });
    }
  }

  void _startProjectViva(UserProject project) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProjectVivaPage(project: project),
      ),
    );
  }

  Widget _pageForIndex(int index, AppUser user) {
    switch (index) {
      case 0:
        return StudentHomePage(
          user: user,
          onOpenJobs: () => _selectDestination(1),
          onCompleteProfile: () => _selectDestination(4),
          onLearnNext: () => _selectDestination(6),
          onStartStarterTest: _startStarterTest,
          onStartProjectViva: _startProjectViva,
        );
      case 1:
        return JobsPage(onTakeTest: () => _selectDestination(2));
      case 2:
        return SkillTestPage(user: user);
      case 3:
        return MySkillsPage(
          user: user,
          onTakeTest: () => _selectDestination(2),
        );
      case 4:
        return ProfilePage(
          user: user,
          onOpenStudyGuide: () => _selectDestination(6),
        );
      case 5:
        return SkillMapPage(onTakeTest: () => _selectDestination(2));
      case 6:
        return StudyGuidePage(onTakeTest: () => _selectDestination(2));
      default:
        return ProfilePage(user: user);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: UserService().streamCurrentUser(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingSkeleton());
        }
        if (snapshot.hasError) {
          logPageError(
            'Student dashboard',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return Scaffold(
            body: ErrorState(
              message: 'Unable to load your profile.',
              onRetry: () => setState(() {}),
            ),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return const Scaffold(
            body: EmptyState(message: 'Your profile was not found.'),
          );
        }

        return AppShell(
          title: _destinations[_selectedIndex].label,
          destinations: _destinations,
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectDestination,
          onSignOut: FirebaseAuth.instance.signOut,
          child: _pageForIndex(_selectedIndex, user),
        );
      },
    );
  }
}

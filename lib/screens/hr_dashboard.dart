// ignore_for_file: deprecated_member_use

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'hr/projects_page.dart';
import 'hr/search_students_page.dart';
import '../widgets/app_widgets.dart';

class HrDashboard extends StatefulWidget {
  const HrDashboard({super.key});

  @override
  State<HrDashboard> createState() => _HrDashboardState();
}

class _HrDashboardState extends State<HrDashboard> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    const destinations = <AppDestination>[
      AppDestination(
        label: 'Find students',
        icon: Icons.people_outline,
        selectedIcon: Icons.people,
      ),
      AppDestination(
        label: 'Projects',
        icon: Icons.work_outline,
        selectedIcon: Icons.work,
      ),
    ];
    return AppShell(
      title: destinations[_selectedIndex].label,
      destinations: destinations,
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) => setState(() {
        _selectedIndex = index;
      }),
      onSignOut: FirebaseAuth.instance.signOut,
      child: _selectedIndex == 0
          ? const SearchStudentsPage()
          : const HrProjectsPage(),
    );
  }
}

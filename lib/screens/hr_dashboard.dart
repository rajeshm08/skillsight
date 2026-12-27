// ignore_for_file: deprecated_member_use

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'hr/search_students_page.dart';
import '../widgets/app_widgets.dart';

class HrDashboard extends StatefulWidget {
  const HrDashboard({super.key});

  @override
  State<HrDashboard> createState() => _HrDashboardState();
}

class _HrDashboardState extends State<HrDashboard> {
  @override
  Widget build(BuildContext context) {
    const destinations = <AppDestination>[
      AppDestination(
        label: 'Find students',
        icon: Icons.people_outline,
        selectedIcon: Icons.people,
      ),
    ];
    return AppShell(
      title: 'Find students',
      destinations: destinations,
      selectedIndex: 0,
      onDestinationSelected: (_) {},
      onSignOut: FirebaseAuth.instance.signOut,
      child: const SearchStudentsPage(),
    );
  }
}

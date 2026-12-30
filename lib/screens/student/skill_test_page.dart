// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../../data/seed.dart';
import '../../models/app_user.dart';
import '../../theme/app_theme.dart';
import 'javascript_bug_fix_task_page.dart';
import 'javascript_skill_test_page.dart';
import 'mcq_skill_test_page.dart';
import 'proctored_skill_test_page.dart';
import 'reverse_viva_page.dart';

class SkillTestPage extends StatelessWidget {
  const SkillTestPage({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.sidebar,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Skill Tests',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(color: AppColors.onPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                'Build evidence through focused tests. You can retake any test.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.sidebarText),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _TestCard(
          title: 'JavaScript',
          method: 'Practical',
          description: 'MCQs, coding tests, and explain-back.',
          status: _testStatus(user, 'JavaScript'),
          level: user.verifiedSkills['JavaScript']?.level ?? '—',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProctoredSkillTestPage(
                  title: 'JavaScript skill test',
                  testBuilder: (session) =>
                      JavascriptSkillTestPage(proctoring: session),
                ),
              ),
            );
          },
        ),
        _TestCard(
          title: 'JavaScript bug-fix (optional)',
          method: 'Optional practice',
          secondaryAction: true,
          description: 'Repair a separate active-job filter bug and review your changes.',
          buttonLabel: 'Try optional bug-fix',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const JavascriptBugFixTaskPage(),
              ),
            );
          },
        ),
        _TestCard(
          title: 'Reverse Viva · Code Reviewer',
          method: 'Separate practice',
          secondaryAction: true,
          description: 'Review five JavaScript snippets, find each deliberate bug, and explain why.',
          buttonLabel: 'Start review practice',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const ReverseVivaPage()),
            );
          },
        ),
        ...mcqSkillTests.map(
          (test) => _TestCard(
            title: test.skill,
            method: 'MCQ',
            description: '10 questions · retake anytime',
            status: _testStatus(user, test.skill),
            level: user.verifiedSkills[test.skill]?.level ?? '—',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ProctoredSkillTestPage(
                    title: '${test.skill} skill test',
                    testBuilder: (session) =>
                        McqSkillTestPage(test: test, proctoring: session),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String _testStatus(AppUser user, String skill) {
    if (user.verifiedSkills.containsKey(skill)) {
      return 'Verified';
    }
    if (user.skills.containsKey(skill)) {
      return 'Claimed';
    }
    return 'Not tested';
  }
}

class _TestCard extends StatelessWidget {
  const _TestCard({
    required this.title,
    required this.method,
    required this.description,
    required this.onPressed,
    this.secondaryAction = false,
    this.buttonLabel = 'Take test',
    this.status,
    this.level,
  });

  final String title;
  final String method;
  final String description;
  final VoidCallback onPressed;
  final bool secondaryAction;
  final String buttonLabel;
  final String? status;
  final String? level;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(description),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(label: Text(method)),
                        if (status != null) Chip(label: Text(status!)),
                        if (level != null) Chip(label: Text('Level: $level')),
                      ],
                    ),
                  ],
                ),
              ),
              if (secondaryAction)
                OutlinedButton(onPressed: onPressed, child: Text(buttonLabel))
              else
                FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
            ],
          ),
        ),
      ),
    );
  }
}

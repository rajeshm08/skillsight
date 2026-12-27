// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../../data/seed.dart';
import '../../widgets/app_widgets.dart';
import 'javascript_bug_fix_task_page.dart';
import 'javascript_skill_test_page.dart';
import 'mcq_skill_test_page.dart';
import 'proctored_skill_test_page.dart';

class SkillTestPage extends StatelessWidget {
  const SkillTestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const PageHeader(
          title: 'Skill Tests',
          subtitle:
              'Build evidence through focused tests. You can retake any test.',
        ),
        _TestCard(
          title: 'JavaScript',
          method: 'Practical',
          description: 'MCQs, coding tests, and explain-back.',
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
        ...mcqSkillTests.map(
          (test) => _TestCard(
            title: test.skill,
            method: 'MCQ',
            description: '10 questions · retake anytime',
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
}

class _TestCard extends StatelessWidget {
  const _TestCard({
    required this.title,
    required this.method,
    required this.description,
    required this.onPressed,
    this.buttonLabel = 'Take test',
  });

  final String title;
  final String method;
  final String description;
  final VoidCallback onPressed;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(description),
                  const SizedBox(height: 8),
                  Chip(label: Text(method)),
                ],
              ),
            ),
            FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
          ],
        ),
      ),
    );
  }
}

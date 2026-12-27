// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:web/web.dart' hide Text;

import '../../domain/career_data.dart';
import '../../domain/career_matching.dart';
import '../../models/app_user.dart';
import '../../services/user_service.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';

class StudyGuidePage extends StatelessWidget {
  const StudyGuidePage({
    super.key,
    required this.onTakeTest,
  });

  final VoidCallback onTakeTest;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: UserService().streamCurrentUser(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const PageLoading();
        }
        if (snapshot.hasError) {
          logPageError('Study Guide', snapshot.error!, snapshot.stackTrace);
          return const PageError(message: 'Unable to load study guide.');
        }
        final user = snapshot.data;
        if (user == null) {
          return const PageEmpty(message: 'Your profile was not found.');
        }
        final nextSkill = nextStudySkill(
          user.verifiedSkills,
          user.dreamRole,
        );
        final missing = studyGuideEntries
            .where((entry) => !user.verifiedSkills.containsKey(entry.skill))
            .toList()
          ..sort((left, right) {
            if (left.skill == nextSkill) {
              return -1;
            }
            if (right.skill == nextSkill) {
              return 1;
            }
            return 0;
          });

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const PageHeader(
              title: 'Study Guide',
              subtitle: 'A practical learning path for each skill you want to grow.',
            ),
            if (missing.isEmpty)
              const EmptyState(message: 'No missing skills in the guide.')
            else
              ...missing.map(
                (entry) => SectionCard(
                  title: entry.skill,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (entry.skill == nextSkill)
                        const Chip(label: Text('Start here')),
                      const SizedBox(height: 8),
                      for (var i = 0; i < entry.learnInOrder.length; i++)
                        Text('${i + 1}. ${entry.learnInOrder[i]}'),
                      const SizedBox(height: 8),
                      Text('Practice project: ${entry.practiceProject}'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonal(
                            onPressed: () {
                              window.open(entry.docsUrl, '_blank');
                            },
                            child: const Text('Official docs'),
                          ),
                          if (entry.testSkill != null)
                            FilledButton(
                              onPressed: onTakeTest,
                              child: const Text('Take test'),
                            )
                          else
                            const Chip(label: Text('Test coming soon')),
                        ],
                      ),
                    ],
                    ),
                ),
              ),
          ],
        );
      },
    );
  }
}

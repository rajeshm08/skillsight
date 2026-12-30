// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:web/web.dart' hide Text, Navigator;

import '../../data/skills.dart';
import '../../domain/career_data.dart';
import '../../domain/career_matching.dart';
import '../../domain/study_guide_practice.dart';
import '../../models/app_user.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';
import 'study_guide_practice_page.dart';

class StudyGuidePage extends StatelessWidget {
  const StudyGuidePage({super.key, required this.onTakeTest});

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
        final nextSkill = nextStudySkill(user.verifiedSkills, user.dreamRole);

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.sidebar,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Study Guide',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: AppColors.onPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Short lessons and practice for every skill you want to grow.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.sidebarText),
                  ),
                  const SizedBox(height: 16),
                  Chip(
                    label: const Text('Practice, does not affect verification'),
                    backgroundColor: AppColors.activeSidebar,
                    labelStyle: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: AppColors.sidebarText),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ...studyGuideEntries.map((entry) {
              final topics = studyGuideTopicLessons[entry.skill]!;
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: SectionCard(
                  title: entry.skill,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (entry.skill == nextSkill) ...[
                        const Chip(label: Text('Start here')),
                        const SizedBox(height: 8),
                      ],
                      ...topics.map((topic) {
                        final progress =
                            user.studyGuideProgress[entry.skill]?[topic
                                .title] ??
                            const StudyGuideTopicProgress();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  topic.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(topic.lesson),
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: SelectableText(
                                    topic.example,
                                    style: AppTextStyles.code.copyWith(
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            progress.completedPractices == 0
                                                ? 'Not practiced yet'
                                                : '${progress.completedPractices} practice${progress.completedPractices == 1 ? '' : 's'} · latest ${progress.lastScore}%',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: AppColors.muted,
                                                ),
                                          ),
                                          const SizedBox(height: 6),
                                          LinearProgressIndicator(
                                            value:
                                                progress.completedPractices == 0
                                                ? 0
                                                : progress.lastScore / 100,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    FilledButton.tonal(
                                      key: ValueKey(
                                        'study-practice-${skillKey(entry.skill)}-${topic.title}',
                                      ),
                                      onPressed: () => _openPractice(
                                        context,
                                        entry.skill,
                                        topic,
                                        progress,
                                      ),
                                      child: const Text('Practice'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      Text('Practice project: ${entry.practiceProject}'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () =>
                                window.open(entry.docsUrl, '_blank'),
                            child: const Text('Official docs'),
                          ),
                          if (hasSkillTest(entry.skill))
                            OutlinedButton(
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
              );
            }),
          ],
        );
      },
    );
  }

  void _openPractice(
    BuildContext context,
    String skill,
    StudyGuideTopic topic,
    StudyGuideTopicProgress progress,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyGuidePracticePage(
          skill: skill,
          topic: topic,
          initialProgress: progress,
          onCompleted: (updatedProgress) =>
              UserService().updateProfile(<String, dynamic>{
                'studyGuideProgress': <String, dynamic>{
                  skillKey(skill): <String, dynamic>{
                    topic.title: updatedProgress.toMap(),
                  },
                },
              }),
        ),
      ),
    );
  }
}

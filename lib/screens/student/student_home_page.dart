// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../../domain/career_matching.dart';
import '../../domain/profile_logic.dart';
import '../../models/app_user.dart';
import '../../models/demo_job.dart';
import '../../services/demo_jobs_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';
import '../../widgets/strength_discovery_card.dart';

class StudentHomePage extends StatefulWidget {
  const StudentHomePage({
    super.key,
    required this.user,
    required this.onOpenJobs,
    required this.onLearnNext,
    required this.onStartStarterTest,
  });

  final AppUser user;
  final VoidCallback onOpenJobs;
  final VoidCallback onLearnNext;
  final ValueChanged<String> onStartStarterTest;

  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  late Future<List<DemoJob>> _jobsFuture;

  @override
  void initState() {
    super.initState();
    _jobsFuture = DemoJobsService().loadOpenJobs();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final verified = user.verifiedSkills.values.toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    final strong = verified.where((skill) => skill.score >= 70).toList();
    final weak = verified.where((skill) => skill.score < 40).toList();
    final nextSkill = nextStudySkill(user.verifiedSkills, user.dreamRole);

    return FutureBuilder<List<DemoJob>>(
      future: _jobsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const PageLoading();
        }
        if (snapshot.hasError) {
          logPageError(
            'Student Home jobs',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return PageError(
            message: 'Unable to load matching jobs.',
            onRetry: () {
              setState(() {
                _jobsFuture = DemoJobsService().loadOpenJobs();
              });
            },
          );
        }
        final jobs = snapshot.data ?? <DemoJob>[];
        final matchedJobs =
            jobs
                .map(
                  (job) => (
                    job: job,
                    match: demoJobSkillMatchPercent(user.verifiedSkills, job),
                  ),
                )
                .toList()
              ..sort((a, b) {
                final aMatch = a.match ?? -1;
                final bMatch = b.match ?? -1;
                return bMatch.compareTo(aMatch);
              });
        final topJobs = matchedJobs.take(5).toList();

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            PageHeader(
              title: 'Welcome, ${user.name.isEmpty ? 'Student' : user.name}',
              subtitle: 'A clear view of your skills and next career steps.',
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final tileWidth = constraints.maxWidth >= 760
                    ? (constraints.maxWidth - 32) / 3
                    : constraints.maxWidth >= 330
                    ? (constraints.maxWidth - 16) / 2
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: tileWidth,
                      child: SectionCard(
                        title: 'Profile completion',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LinearProgressIndicator(
                              value: profileCompletionPercent(user) / 100,
                            ),
                            const SizedBox(height: 8),
                            Text('${profileCompletionPercent(user)}% complete'),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: tileWidth,
                      child: _SummaryTile(
                        label: 'Verified skills',
                        value: '${verified.length}',
                        icon: Icons.verified_outlined,
                      ),
                    ),
                    SizedBox(
                      width: tileWidth,
                      child: _SummaryTile(
                        label: 'Open jobs',
                        value: '${jobs.length}',
                        icon: Icons.work_outline,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            StrengthDiscoveryCard(onStartTest: widget.onStartStarterTest),
            const SizedBox(height: 24),
            Text(
              'Verified skills',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (verified.isEmpty)
              const EmptyState(
                message: 'Take a test to verify your first skill.',
                icon: Icons.workspace_premium_outlined,
              )
            else
              SectionCard(
                child: Column(
                  children: verified
                      .map(
                        (skill) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: SkillMeter(
                            label:
                                '${skill.skill} · ${skill.method == 'practical' ? 'Verified (practical)' : 'Verified (MCQ)'}',
                            score: skill.score,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            const SizedBox(height: 24),
            Text(
              'Strong and weak areas',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 300,
                  child: SectionCard(
                    title: 'Strong',
                    child: Wrap(
                      spacing: 8,
                      children: strong
                          .map(
                            (skill) => SkillBadge(
                              label: skill.skill,
                              score: skill.score,
                              level: skill.level,
                              method: skill.method,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                SizedBox(
                  width: 300,
                  child: SectionCard(
                    title: 'Needs practice',
                    child: Wrap(
                      spacing: 8,
                      children: weak
                          .map(
                            (skill) => SkillBadge(
                              label: skill.skill,
                              score: skill.score,
                              level: skill.level,
                              method: skill.method,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SectionCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Chip(label: Text('LEARN NEXT')),
                  Text(
                    nextSkill,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Build this skill one step at a time with an official guide and a focused project.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: widget.onLearnNext,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Open study guide'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            PageHeader(
              title: 'Top matching jobs',
              trailing: TextButton(
                onPressed: widget.onOpenJobs,
                child: const Text('View all jobs'),
              ),
            ),
            if (topJobs.isEmpty)
              const EmptyState(
                message: 'No open demo jobs are available.',
                icon: Icons.work_outline,
              )
            else
              ...topJobs.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: SectionCard(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.job.title,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${item.job.company} · ${item.job.location}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item.match == null
                                    ? 'Skills not listed'
                                    : '${item.match}% skill match',
                                style: const TextStyle(color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        MatchRing(percent: item.match, size: 60),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(height: 12),
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

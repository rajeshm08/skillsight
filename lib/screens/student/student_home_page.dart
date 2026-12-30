// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/career_matching.dart';
import '../../domain/profile_logic.dart';
import '../../domain/project_viva.dart';
import '../../domain/today_step.dart';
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
    required this.onCompleteProfile,
    required this.onLearnNext,
    required this.onStartStarterTest,
    required this.onStartProjectViva,
  });

  final AppUser user;
  final VoidCallback onOpenJobs;
  final VoidCallback onCompleteProfile;
  final VoidCallback onLearnNext;
  final ValueChanged<String> onStartStarterTest;
  final ValueChanged<UserProject> onStartProjectViva;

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
        final completion = profileCompletionPercent(user);

        return LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 600;
            final verifiedSection = _buildVerifiedSkills(context, verified);
            final areasSection = _buildStrengthAreas(context, strong, weak);
            final learnNextSection = _buildLearnNext(context, nextSkill);
            final strengthSection = StrengthDiscoveryCard(
              onStartTest: widget.onStartStarterTest,
            );
            final jobsSection = _buildTopJobs(context, topJobs);
            final dashboard = constraints.maxWidth >= 1000
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            verifiedSection,
                            const SizedBox(height: 24),
                            areasSection,
                            const SizedBox(height: 24),
                            jobsSection,
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            learnNextSection,
                            const SizedBox(height: 24),
                            strengthSection,
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      verifiedSection,
                      const SizedBox(height: 24),
                      areasSection,
                      const SizedBox(height: 24),
                      learnNextSection,
                      const SizedBox(height: 24),
                      strengthSection,
                      const SizedBox(height: 24),
                      jobsSection,
                    ],
                  );

            return ListView(
              padding: EdgeInsets.all(compact ? 16 : 24),
              children: [
                _buildHero(
                  context,
                  user,
                  completion,
                  _buildTodayStep(context, user),
                ),
                const SizedBox(height: 16),
                _buildStats(context, completion, verified.length, jobs.length),
                const SizedBox(height: 24),
                dashboard,
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTodayStep(BuildContext context, AppUser user) {
    final priorityStep = choosePriorityTodayStep(user);
    if (priorityStep != null) {
      return _todayStepCard(context, priorityStep);
    }

    final importedProjects = user.projects
        .where((project) => project.source == 'github')
        .toList();
    if (importedProjects.isEmpty) {
      return _todayStepCard(
        context,
        chooseTodayStep(user, explainedProjectLinks: const <String>{}),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('projectVivas')
          .doc(user.uid)
          .collection('attempts')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          logPageError(
            'Student Home daily step',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return _todayStepStatus(
            context,
            message: 'Unable to choose your next step.',
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _todayStepStatus(context, isLoading: true);
        }

        final explainedLinks = <String>{};
        for (final document in snapshot.data?.docs ?? []) {
          final data = document.data();
          final link = data['projectLink'];
          final score = data['score'];
          if (link is! String ||
              link.isEmpty ||
              score is! int ||
              score < 0 ||
              score > 100) {
            return _todayStepStatus(
              context,
              message: 'Project Viva history contains invalid data.',
            );
          }
          if (earnsProjectVivaBadge(score)) {
            explainedLinks.add(link);
          }
        }
        return _todayStepCard(
          context,
          chooseTodayStep(user, explainedProjectLinks: explainedLinks),
        );
      },
    );
  }

  Widget _todayStepCard(BuildContext context, TodayStep step) {
    final VoidCallback onPressed = switch (step.action) {
      TodayStepAction.completeProfile ||
      TodayStepAction.importGitHubProject => widget.onCompleteProfile,
      TodayStepAction.takeTest => () => widget.onStartStarterTest(step.skill!),
      TodayStepAction.studyGuide => widget.onLearnNext,
      TodayStepAction.projectViva => () => widget.onStartProjectViva(
        step.project!,
      ),
      TodayStepAction.openJobs => widget.onOpenJobs,
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.activeSidebar,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "TODAY'S 1 STEP",
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.sidebarText, letterSpacing: 0.8),
          ),
          const SizedBox(height: 8),
          Text(
            step.title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: AppColors.onPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            step.reason,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.sidebarText),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.arrow_forward),
            label: Text(step.buttonLabel),
          ),
        ],
      ),
    );
  }

  Widget _todayStepStatus(
    BuildContext context, {
    String? message,
    bool isLoading = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.activeSidebar,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "TODAY'S 1 STEP",
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.sidebarText, letterSpacing: 0.8),
          ),
          const SizedBox(height: 8),
          if (isLoading)
            const LinearProgressIndicator(
              backgroundColor: AppColors.sidebarText,
              color: AppColors.onPrimary,
            )
          else
            Text(
              message ?? 'Unable to choose your next step.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.sidebarText),
            ),
        ],
      ),
    );
  }

  Widget _buildHero(
    BuildContext context,
    AppUser user,
    int completion,
    Widget todayStep,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.sidebar,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 440;
              final greeting = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, ${user.name.isEmpty ? 'Student' : user.name}',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(color: AppColors.onPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'A clear view of your skills and next career steps.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.sidebarText),
                  ),
                ],
              );
              final readiness = SizedBox(
                width: 76,
                height: 76,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: completion / 100,
                        strokeWidth: 7,
                        backgroundColor: AppColors.sidebarText.withValues(
                          alpha: 0.28,
                        ),
                        color: AppColors.onPrimary,
                      ),
                    ),
                    Text(
                      '$completion%',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: greeting),
                        const SizedBox(width: 12),
                        readiness,
                      ],
                    ),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: greeting),
                  const SizedBox(width: 20),
                  readiness,
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          todayStep,
        ],
      ),
    );
  }

  Widget _buildStats(
    BuildContext context,
    int completion,
    int verifiedCount,
    int openJobs,
  ) {
    final tiles = [
      _SummaryTile(
        label: 'Profile',
        value: '$completion%',
        detail: 'complete',
        icon: Icons.person_outline,
      ),
      _SummaryTile(
        label: 'Verified skills',
        value: '$verifiedCount',
        icon: Icons.verified_outlined,
      ),
      _SummaryTile(
        label: 'Open jobs',
        value: '$openJobs',
        icon: Icons.work_outline,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return Column(
            children: [
              for (var index = 0; index < tiles.length; index++) ...[
                if (index > 0) const SizedBox(height: 8),
                tiles[index],
              ],
            ],
          );
        }
        return Row(
          children: [
            for (var index = 0; index < tiles.length; index++) ...[
              if (index > 0) const SizedBox(width: 16),
              Expanded(child: tiles[index]),
            ],
          ],
        );
      },
    );
  }

  Widget _buildVerifiedSkills(
    BuildContext context,
    List<VerifiedSkill> verified,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(context, 'Verified skills'),
        const SizedBox(height: 16),
        _HomePanel(
          child: verified.isEmpty
              ? const EmptyState(
                  message: 'Take a test to verify your first skill.',
                  icon: Icons.workspace_premium_outlined,
                )
              : Column(
                  children: [
                    for (var index = 0; index < verified.length; index++)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: index == verified.length - 1 ? 0 : 16,
                        ),
                        child: SkillMeter(
                          label:
                              '${verified[index].skill} · ${verified[index].method == 'practical' ? 'Verified (practical)' : 'Verified (MCQ)'}',
                          score: verified[index].score,
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildStrengthAreas(
    BuildContext context,
    List<VerifiedSkill> strong,
    List<VerifiedSkill> weak,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(context, 'Strong and weak areas'),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final strongCard = _buildAreaCard(
              context,
              title: 'Strong',
              skills: strong,
              emptyMessage: 'No strong skills yet. Keep building your scores.',
            );
            final practiceCard = _buildAreaCard(
              context,
              title: 'Needs practice',
              skills: weak,
              emptyMessage:
                  'Nothing needs practice right now. Keep your skills fresh.',
            );
            if (constraints.maxWidth < 680) {
              return Column(
                children: [
                  strongCard,
                  const SizedBox(height: 16),
                  practiceCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: strongCard),
                const SizedBox(width: 16),
                Expanded(child: practiceCard),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildAreaCard(
    BuildContext context, {
    required String title,
    required List<VerifiedSkill> skills,
    required String emptyMessage,
  }) {
    return _HomePanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          if (skills.isEmpty)
            Text(
              emptyMessage,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.muted),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill in skills)
                  SkillBadge(
                    label: skill.skill,
                    score: skill.score,
                    level: skill.level,
                    method: skill.method,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildLearnNext(BuildContext context, String nextSkill) {
    return _HomePanel(
      color: AppColors.primarySoft,
      borderColor: AppColors.primary.withValues(alpha: 0.18),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Chip(
            label: const Text('LEARN NEXT'),
            backgroundColor: AppColors.primary.withValues(alpha: 0.10),
            labelStyle: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(nextSkill, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Build this skill one step at a time with an official guide and a focused project.',
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: widget.onLearnNext,
            icon: const Icon(Icons.arrow_forward),
            label: const Text('Open study guide'),
          ),
        ],
      ),
    );
  }

  Widget _buildTopJobs(
    BuildContext context,
    List<({DemoJob job, int? match})> topJobs,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _sectionHeading(context, 'Top matching jobs')),
            TextButton(
              onPressed: widget.onOpenJobs,
              child: const Text('View all jobs'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (topJobs.isEmpty)
          const EmptyState(
            message: 'No open demo jobs are available.',
            icon: Icons.work_outline,
          )
        else
          for (var index = 0; index < topJobs.length; index++) ...[
            if (index > 0) const SizedBox(height: 16),
            _HomeJobCard(item: topJobs[index]),
          ],
      ],
    );
  }

  Widget _sectionHeading(BuildContext context, String title) {
    return Text(title, style: Theme.of(context).textTheme.titleLarge);
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.icon,
    this.detail,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 104,
      child: _HomePanel(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(value, style: Theme.of(context).textTheme.headlineSmall),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomePanel extends StatelessWidget {
  const _HomePanel({
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      shadowColor: AppColors.shadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _HomeJobCard extends StatefulWidget {
  const _HomeJobCard({required this.item});

  final ({DemoJob job, int? match}) item;

  @override
  State<_HomeJobCard> createState() => _HomeJobCardState();
}

class _HomeJobCardState extends State<_HomeJobCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final job = widget.item.job;
    final companyInitial = job.company.trim().isEmpty
        ? '?'
        : job.company.trim().substring(0, 1).toUpperCase();

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: const Border.fromBorderSide(
            BorderSide(color: AppColors.border),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: _hovered ? 0.8 : 0.4),
              blurRadius: _hovered ? 16 : 8,
              offset: Offset(0, _hovered ? 5 : 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primary.withValues(alpha: 0.10),
                child: Text(
                  companyInitial,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text('${job.company} · ${job.location}'),
                    const SizedBox(height: 8),
                    Text(
                      widget.item.match == null
                          ? 'Skills not listed'
                          : '${widget.item.match}% skill match',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              MatchRing(percent: widget.item.match, size: 56),
            ],
          ),
        ),
      ),
    );
  }
}

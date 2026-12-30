// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:web/web.dart' hide Text, Navigator;

import '../../domain/career_matching.dart';
import '../../models/app_user.dart';
import '../../models/demo_job.dart';
import '../../services/demo_jobs_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';
import 'job_guide_screen.dart';
import 'project_connect_page.dart';

class JobsPage extends StatefulWidget {
  const JobsPage({super.key, required this.onTakeTest});

  final VoidCallback onTakeTest;

  @override
  State<JobsPage> createState() => _JobsPageState();
}

class _JobsPageState extends State<JobsPage> {
  String _type = 'All';
  String _location = 'All';
  String _query = '';
  String? _selectedJobId;
  int _selectedJobTab = 0;
  late Future<List<DemoJob>> _jobsFuture;

  @override
  void initState() {
    super.initState();
    _jobsFuture = DemoJobsService().loadOpenJobs();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: UserService().streamCurrentUser(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const PageLoading();
        }
        if (userSnapshot.hasError) {
          logPageError(
            'Jobs profile',
            userSnapshot.error!,
            userSnapshot.stackTrace,
          );
          return PageError(
            message: 'Unable to load your profile.',
            onRetry: () => setState(() {}),
          );
        }
        final user = userSnapshot.data;
        if (user == null) {
          return const PageEmpty(message: 'Your profile was not found.');
        }

        return FutureBuilder<List<DemoJob>>(
          future: _jobsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const PageLoading();
            }
            if (snapshot.hasError) {
              logPageError('Demo jobs', snapshot.error!, snapshot.stackTrace);
              return PageError(
                message: 'Unable to load demo jobs.',
                onRetry: () {
                  setState(() {
                    _jobsFuture = DemoJobsService().loadOpenJobs();
                  });
                },
              );
            }
            final jobs = snapshot.data ?? <DemoJob>[];
            final locations = jobs.map((job) => job.location).toSet().toList()
              ..sort();
            final filtered = jobs.where((job) {
              final typeMatches = _type == 'All' || job.type == _type;
              final locationMatches =
                  _location == 'All' || job.location == _location;
              final query = _query.trim().toLowerCase();
              final queryMatches =
                  query.isEmpty ||
                  job.title.toLowerCase().contains(query) ||
                  job.company.toLowerCase().contains(query) ||
                  job.location.toLowerCase().contains(query);
              return typeMatches && locationMatches && queryMatches;
            }).toList();
            final skillMatches =
                filtered
                    .map(
                      (job) => (
                        job: job,
                        match: demoJobSkillMatchPercent(
                          user.verifiedSkills,
                          job,
                        ),
                      ),
                    )
                    .toList()
                  ..sort((a, b) {
                    final aMatch = a.match ?? -1;
                    final bMatch = b.match ?? -1;
                    return bMatch.compareTo(aMatch);
                  });
            final interestMatches =
                filtered
                    .map(
                      (job) => (
                        job: job,
                        match: demoJobInterestMatchPercent(user, job),
                      ),
                    )
                    .toList()
                  ..sort((a, b) => b.match.compareTo(a.match));

            return DefaultTabController(
              length: 3,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const PageHeader(
                    title: 'Jobs',
                    subtitle: 'Explore listings and connect with HR projects.',
                  ),
                  if (_selectedJobTab != 2) ...[
                    const Chip(label: Text('Demo data')),
                    const SizedBox(height: 16),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Search title, company, or location',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) => setState(() {
                        _query = value;
                      }),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: 220,
                          child: DropdownButtonFormField<String>(
                            initialValue: _type,
                            decoration: const InputDecoration(
                              labelText: 'Type',
                              border: OutlineInputBorder(),
                            ),
                            items: const ['All', 'internship', 'job']
                                .map(
                                  (type) => DropdownMenuItem(
                                    value: type,
                                    child: Text(type),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _type = value;
                                });
                              }
                            },
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: DropdownButtonFormField<String>(
                            initialValue: _location,
                            decoration: const InputDecoration(
                              labelText: 'Location',
                              border: OutlineInputBorder(),
                            ),
                            items: ['All', ...locations]
                                .map(
                                  (location) => DropdownMenuItem(
                                    value: location,
                                    child: Text(location),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() {
                                  _location = value;
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  TabBar(
                    onTap: (index) => setState(() {
                      _selectedJobTab = index;
                    }),
                    tabs: [
                      Tab(text: 'Matches my skills'),
                      Tab(text: 'Matches my interests'),
                      Tab(text: 'HR projects'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 560,
                    child: _selectedJobTab == 2
                        ? ProjectConnectPage(user: user)
                        : _JobList(
                            items: _selectedJobTab == 0
                                ? skillMatches
                                : interestMatches,
                            verifiedSkills: user.verifiedSkills,
                            skillTab: _selectedJobTab == 0,
                            onTakeTest: widget.onTakeTest,
                            selectedJobId: _selectedJobId,
                            onSelectJob: (job) => setState(() {
                              _selectedJobId = job.id;
                            }),
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _JobList extends StatelessWidget {
  const _JobList({
    required this.items,
    required this.verifiedSkills,
    required this.skillTab,
    required this.onTakeTest,
    required this.selectedJobId,
    required this.onSelectJob,
  });

  final List<({DemoJob job, int? match})> items;
  final Map<String, VerifiedSkill> verifiedSkills;
  final bool skillTab;
  final VoidCallback onTakeTest;
  final String? selectedJobId;
  final ValueChanged<DemoJob> onSelectJob;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const PageEmpty(message: 'No open demo jobs match.');
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final selected =
            items.where((item) => item.job.id == selectedJobId).firstOrNull ??
            items.first;
        if (constraints.maxWidth >= 900) {
          return Row(
            children: [
              SizedBox(
                width: 340,
                child: ListView(
                  children: items.map((item) {
                    final isSelected = selected.job.id == item.job.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        color: isSelected
                            ? AppColors.primarySoft
                            : AppColors.surface,
                        child: ListTile(
                          selected: isSelected,
                          selectedTileColor: AppColors.primarySoft,
                          selectedColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          title: Text(item.job.title),
                          subtitle: Text(
                            '${item.job.company} · ${item.job.location}',
                          ),
                          trailing: MatchRing(percent: item.match, size: 48),
                          onTap: () => onSelectJob(item.job),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: _DemoJobCard(
                    job: selected.job,
                    match: selected.match,
                    verifiedSkills: verifiedSkills,
                    skillTab: skillTab,
                    onTakeTest: onTakeTest,
                  ),
                ),
              ),
            ],
          );
        }
        return ListView(
          children: items
              .map(
                (item) => _DemoJobCard(
                  job: item.job,
                  match: item.match,
                  verifiedSkills: verifiedSkills,
                  skillTab: skillTab,
                  onTakeTest: onTakeTest,
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _DemoJobCard extends StatelessWidget {
  const _DemoJobCard({
    required this.job,
    required this.match,
    required this.verifiedSkills,
    required this.skillTab,
    required this.onTakeTest,
  });

  final DemoJob job;
  final int? match;
  final Map<String, VerifiedSkill> verifiedSkills;
  final bool skillTab;
  final VoidCallback onTakeTest;

  @override
  Widget build(BuildContext context) {
    final matched = job.requiredSkills
        .where((skill) => verifiedSkills.containsKey(skill))
        .toList();
    final missing = job.requiredSkills
        .where((skill) => !verifiedSkills.containsKey(skill))
        .toList();
    return JobCard(
      job: job,
      matchPercent: match,
      matchedSkills: matched,
      missingSkills: missing,
      matchLabel: skillTab ? 'skill match' : 'interest match',
      onApply: () {
        if (job.isDemo) {
          final isRemote = job.location.trim().toLowerCase() == 'remote';
          final linkedInUrl = Uri.https(
            'www.linkedin.com',
            '/jobs/search/',
            <String, String>{
              'keywords': isRemote ? '${job.title} remote' : job.title,
              'location': isRemote ? 'India' : job.location,
            },
          );
          final googleUrl = Uri.https(
            'www.google.com',
            '/search',
            <String, String>{'q': '${job.title} ${job.location} apply'},
          );
          showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              content: const Text(
                'Demo listing. See real openings for this role:',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    window.open(linkedInUrl.toString(), '_blank');
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('LinkedIn'),
                ),
                FilledButton(
                  onPressed: () {
                    window.open(googleUrl.toString(), '_blank');
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Google'),
                ),
              ],
            ),
          );
        } else {
          window.open(job.applyUrl, '_blank');
        }
      },
      onPrepare: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => JobGuideScreen(job: job, onTakeTest: onTakeTest),
          ),
        );
      },
    );
  }
}

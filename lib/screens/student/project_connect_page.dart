// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../domain/project_matching.dart';
import '../../models/app_user.dart';
import '../../models/project.dart';
import '../../services/project_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';

class ProjectConnectPage extends StatelessWidget {
  const ProjectConnectPage({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Project>>(
      stream: ProjectService().watchOpenProjects(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const PageLoading();
        }
        if (snapshot.hasError) {
          logPageError(
            'Student projects',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return const ErrorState(message: 'Unable to load HR projects.');
        }
        final projects = snapshot.data ?? <Project>[];
        projects.sort((a, b) {
          final aMatch = projectSkillMatch(user, a).percent;
          final bMatch = projectSkillMatch(user, b).percent;
          return bMatch.compareTo(aMatch);
        });
        if (projects.isEmpty) {
          return const PageEmpty(message: 'No open HR projects are available.');
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
          children: [
            const Text(
              'HR projects',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'Match is based on your verified skills.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            ...projects.map(
              (project) => _StudentProjectCard(project: project, user: user),
            ),
          ],
        );
      },
    );
  }
}

class _StudentProjectCard extends StatefulWidget {
  const _StudentProjectCard({required this.project, required this.user});

  final Project project;
  final AppUser user;

  @override
  State<_StudentProjectCard> createState() => _StudentProjectCardState();
}

class _StudentProjectCardState extends State<_StudentProjectCard> {
  bool _isSaving = false;
  String? _error;

  Future<void> _updateInterest(bool isInterested) async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final service = ProjectService();
      if (isInterested) {
        await service.withdrawInterest(widget.project.id);
      } else {
        await service.expressInterest(widget.project.id);
      }
    } catch (error, stackTrace) {
      logPageError('Project interest', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error is StateError
            ? error.message
            : 'Unable to update your project interest.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final match = projectSkillMatch(widget.user, widget.project);
    return Card(
      key: ValueKey('student-project-${widget.project.id}'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.project.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Deadline: ${widget.project.deadline.toLocal().toIso8601String().substring(0, 10)}',
                      ),
                    ],
                  ),
                ),
                MatchRing(percent: match.percent, size: 56),
              ],
            ),
            const SizedBox(height: 16),
            Text(widget.project.description),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...match.matchedSkills.map(
                  (skill) => Chip(label: Text('Verified: $skill')),
                ),
                ...match.missingSkills.map(
                  (skill) => Chip(label: Text('Needed: $skill')),
                ),
              ],
            ),
            const SizedBox(height: 8),
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: ProjectService().watchInterest(widget.project.id),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  logPageError(
                    'Project interest status',
                    snapshot.error!,
                    snapshot.stackTrace,
                  );
                  return const Text('Unable to load your interest status.');
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                final isInterested = snapshot.data?.exists ?? false;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!widget.user.hrVisible)
                      const Text(
                        'Turn on HR visibility in Profile to express interest. Your profile and Proof Cards stay hidden from HR until then.',
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    FilledButton(
                      key: ValueKey('project-interest-${widget.project.id}'),
                      onPressed: !widget.user.hrVisible || _isSaving
                          ? null
                          : () => _updateInterest(isInterested),
                      child: Text(
                        _isSaving
                            ? 'Saving…'
                            : isInterested
                            ? 'Withdraw interest'
                            : 'Interested',
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

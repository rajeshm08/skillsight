// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../domain/company_challenge.dart';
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.sidebar,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'HR projects',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(color: AppColors.onPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Match is based on your verified skills.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.sidebarText),
                  ),
                ],
              ),
            ),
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
      clipBehavior: Clip.antiAlias,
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
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                MatchRing(percent: match.percent, size: 56),
              ],
            ),
            const SizedBox(height: 16),
            Text(widget.project.description),
            if (widget.project.isChallenge) ...[
              const SizedBox(height: 8),
              const Chip(
                avatar: Icon(Icons.flag_outlined, size: 16),
                label: Text('Company Challenge'),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...match.matchedSkills.map(
                  (skill) => Chip(
                    label: Text('Verified: $skill'),
                    backgroundColor: AppColors.pass.withValues(alpha: 0.1),
                    labelStyle: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: AppColors.pass),
                  ),
                ),
                ...match.missingSkills.map(
                  (skill) => Chip(
                    avatar: const Icon(
                      Icons.circle,
                      size: 12,
                      color: AppColors.partial,
                    ),
                    label: Text('Needed: $skill'),
                    backgroundColor: AppColors.partial.withValues(alpha: 0.1),
                    labelStyle: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: AppColors.text),
                  ),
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
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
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
            if (widget.project.isChallenge) ...[
              const SizedBox(height: 12),
              _StudentChallengeSubmission(
                project: widget.project,
                user: widget.user,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StudentChallengeSubmission extends StatefulWidget {
  const _StudentChallengeSubmission({
    required this.project,
    required this.user,
  });

  final Project project;
  final AppUser user;

  @override
  State<_StudentChallengeSubmission> createState() =>
      _StudentChallengeSubmissionState();
}

class _StudentChallengeSubmissionState
    extends State<_StudentChallengeSubmission> {
  final _explanationController = TextEditingController();
  final _repoLinkController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _explanationController.dispose();
    _repoLinkController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ProjectService().submitChallenge(
        projectId: widget.project.id,
        explanation: _explanationController.text,
        repoLink: _repoLinkController.text,
      );
    } catch (error, stackTrace) {
      logPageError('Company Challenge submission', error, stackTrace);
      if (mounted) {
        setState(() {
          _error = error is StateError || error is FormatException
              ? error.toString().replaceFirst('Bad state: ', '')
              : 'Unable to submit this challenge.';
        });
      }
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
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: ProjectService().watchChallengeSubmission(widget.project.id),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          logPageError(
            'Company Challenge submission status',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return const ErrorState(
            message: 'Unable to load your challenge submission status.',
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator();
        }
        final document = snapshot.data;
        if (document?.exists == true) {
          try {
            final submission = ChallengeSubmission.fromMap(document!.data()!);
            return SectionCard(
              title: 'Challenge submission',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(
                    label: Text(
                      submission.reviewStatus ?? 'Submitted · one-time',
                    ),
                  ),
                  Text(submission.explanation),
                  const SizedBox(height: 8),
                  SelectableText(submission.repoLink),
                ],
              ),
            );
          } on FormatException catch (error, stackTrace) {
            logPageError(
              'Company Challenge submission data',
              error,
              stackTrace,
            );
            return const ErrorState(
              message: 'Your challenge submission contains invalid data.',
            );
          }
        }

        return SectionCard(
          title: 'Submit challenge once',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.user.hrVisible)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Turn on HR visibility in Profile to submit. HR will only '
                    'see this submission while visibility is on.',
                  ),
                ),
              TextField(
                controller: _explanationController,
                maxLength: 1000,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Short explanation',
                  hintText: 'What would you build or contribute?',
                ),
              ),
              TextField(
                controller: _repoLinkController,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Public GitHub repository URL',
                  hintText: 'https://github.com/owner/repository',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 8),
              FilledButton(
                onPressed: !widget.user.hrVisible || _isSaving ? null : _submit,
                child: Text(_isSaving ? 'Submitting...' : 'Submit once'),
              ),
            ],
          ),
        );
      },
    );
  }
}

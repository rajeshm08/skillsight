// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:web/web.dart' hide Text;

import '../../domain/career_data.dart';
import '../../models/app_user.dart';
import '../../models/demo_job.dart';
import '../../services/ai_service.dart';
import '../../services/user_service.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';

class JobGuideScreen extends StatefulWidget {
  const JobGuideScreen({
    super.key,
    required this.job,
    required this.onTakeTest,
  });

  final DemoJob job;
  final VoidCallback onTakeTest;

  @override
  State<JobGuideScreen> createState() => _JobGuideScreenState();
}

class _JobGuideScreenState extends State<JobGuideScreen> {
  bool _isGenerating = false;
  String? _error;
  List<String> _plan = <String>[];

  Future<void> _generatePlan(AppUser user) async {
    setState(() {
      _isGenerating = true;
      _error = null;
    });
    try {
      final missing = widget.job.requiredSkills
          .where((skill) => !user.verifiedSkills.containsKey(skill))
          .toList();
      final staticGuide = missing.map((skill) {
        final entry = studyGuideEntries.where((item) => item.skill == skill);
        return entry.isEmpty
            ? '$skill: Learn the official basics.'
            : '$skill: ${entry.first.learnInOrder.join(", ")}';
      }).toList();
      final plan = await AiService().generateWeeklyPlan(
        jobTitle: widget.job.title,
        missingSkills: missing,
        staticGuide: staticGuide,
      );
      if (!mounted) {
        return;
      }
      await UserService().updateProfile(<String, dynamic>{
        'weeklyPlans': <String, String>{
          widget.job.id: plan.join('\n'),
        },
      });
      if (!mounted) {
        return;
      }
      setState(() {
        _plan = plan;
      });
    } catch (error, stackTrace) {
      logPageError('Weekly plan', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Unable to create the weekly plan. Please retry.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.job.title)),
      body: StreamBuilder<AppUser?>(
        stream: UserService().streamCurrentUser(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const PageLoading();
          }
          if (snapshot.hasError) {
            logPageError(
              'Job guide profile',
              snapshot.error!,
              snapshot.stackTrace,
            );
            return PageError(
              message: 'Unable to load your profile.',
              onRetry: () => setState(() {}),
            );
          }
          final user = snapshot.data;
          if (user == null) {
            return const PageEmpty(message: 'Your profile was not found.');
          }
          final savedPlan = user.weeklyPlans[widget.job.id];
          final plan = savedPlan == null || savedPlan.isEmpty
              ? _plan
              : savedPlan.split('\n');
          final missing = widget.job.requiredSkills
              .where((skill) => !user.verifiedSkills.containsKey(skill))
              .toList();

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const PageHeader(
                title: 'Your learning path',
                subtitle: 'Use official material and a small project to prepare.',
              ),
              Text('${widget.job.title} · ${widget.job.company}'),
              const SizedBox(height: 16),
              if (missing.isEmpty)
                const EmptyState(
                  message: 'You already have every listed skill.',
                )
              else
                ...missing.map((skill) {
                  final entry = studyGuideEntries
                      .where((item) => item.skill == skill)
                      .firstOrNull;
                  return SectionCard(
                    title: skill,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (entry == null)
                            const Text('Learn the official basics in order.')
                          else ...[
                            for (var i = 0;
                                i < entry.learnInOrder.length;
                                i++)
                              Text('${i + 1}. ${entry.learnInOrder[i]}'),
                            const SizedBox(height: 8),
                            Text(
                              'Practice project: ${entry.practiceProject}',
                            ),
                            const SizedBox(height: 12),
                            FilledButton.tonal(
                              onPressed: () {
                                window.open(entry.docsUrl, '_blank');
                              },
                              child: const Text('Official docs'),
                            ),
                            const SizedBox(height: 8),
                            if (entry.testSkill == null)
                              const Chip(label: Text('Test coming soon'))
                            else
                              FilledButton(
                                onPressed: widget.onTakeTest,
                                child: const Text('Take test'),
                              ),
                          ],
                        ],
                    ),
                  );
                }),
              const SizedBox(height: 24),
              Text('Weekly plan', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (_isGenerating)
                const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LinearProgressIndicator(),
                    SizedBox(height: 8),
                    Text('Waiting for AI...'),
                  ],
                )
              else if (plan.isNotEmpty)
                ...plan.map((line) => Text('• $line'))
              else
                const Text('No weekly plan saved yet.'),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _isGenerating ? null : () => _generatePlan(user),
                child: Text(
                  plan.isEmpty
                      ? 'Create weekly plan'
                      : _error == null
                          ? 'Regenerate plan'
                          : 'Retry',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

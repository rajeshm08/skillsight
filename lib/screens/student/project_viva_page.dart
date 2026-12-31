// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../domain/learning_activity.dart';
import '../../domain/project_viva.dart';
import '../../models/app_user.dart';
import '../../services/ai_service.dart';
import '../../services/github_projects_service.dart';
import '../../services/learning_activity_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';

class ProjectVivaPage extends StatefulWidget {
  const ProjectVivaPage({super.key, required this.project});

  final UserProject project;

  @override
  State<ProjectVivaPage> createState() => _ProjectVivaPageState();
}

class _ProjectVivaPageState extends State<ProjectVivaPage> {
  final _github = const GitHubProjectsService();
  final _ai = AiService();
  List<GitHubSourceFile> _sourceFiles = <GitHubSourceFile>[];
  List<ProjectVivaQuestion> _questions = <ProjectVivaQuestion>[];
  List<TextEditingController> _answerControllers = <TextEditingController>[];
  bool _isLoading = true;
  bool _isScoring = false;
  String? _error;
  ExplainResult? _result;
  late String _activityEventId;
  DateTime? _activityOccurredAt;

  @override
  void initState() {
    super.initState();
    _activityEventId = LearningActivityService.newEventId(
      LearningActivityType.projectViva,
    );
    unawaited(_loadViva());
  }

  @override
  void dispose() {
    for (final controller in _answerControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadViva() async {
    _activityEventId = LearningActivityService.newEventId(
      LearningActivityType.projectViva,
    );
    _activityOccurredAt = null;
    setState(() {
      _isLoading = true;
      _error = null;
      _result = null;
    });
    try {
      final files = await _github.fetchProjectSourceFiles(widget.project);
      final questions = await _ai.generateProjectVivaQuestions(files);
      if (!mounted) {
        return;
      }
      for (final controller in _answerControllers) {
        controller.dispose();
      }
      setState(() {
        _sourceFiles = files;
        _questions = questions;
        _answerControllers = List.generate(
          questions.length,
          (_) => TextEditingController(),
        );
      });
    } catch (error, stackTrace) {
      logPageError('Project Viva load', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Unable to load the project code or viva questions. $error';
        _questions = <ProjectVivaQuestion>[];
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _scoreAndSave() async {
    if (_answerControllers.any(
      (controller) => controller.text.trim().isEmpty,
    )) {
      setState(() {
        _error = 'Answer all 3 questions before submitting.';
      });
      return;
    }
    _activityOccurredAt ??= DateTime.now();
    setState(() {
      _isScoring = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await _ai.scoreAnswers(
        code: _sourceFiles
            .map((file) => 'File: ${file.path}\n${file.content}')
            .join('\n\n'),
        questions: _questions.map((question) => question.question).toList(),
        answers: _answerControllers
            .map((controller) => controller.text.trim())
            .toList(),
      );
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw StateError('You must be signed in to save a viva result.');
      }
      await FirebaseFirestore.instance
          .collection('projectVivas')
          .doc(uid)
          .collection('attempts')
          .add(<String, dynamic>{
            'projectLink': widget.project.link,
            'score': result.score,
            'date': FieldValue.serverTimestamp(),
          });
      await LearningActivityService().recordEvent(
        uid: uid,
        type: LearningActivityType.projectViva,
        eventId: _activityEventId,
        occurredAt: _activityOccurredAt,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _result = result;
      });
    } catch (error, stackTrace) {
      logPageError('Project Viva score or save', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Unable to score or save this viva. Please retry.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isScoring = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final explained = result != null && earnsProjectVivaBadge(result.score);
    return Scaffold(
      appBar: AppBar(title: Text('${widget.project.title} viva')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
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
                        widget.project.title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: AppColors.onPrimary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Project Viva · Explain the repository code',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.sidebarText),
                      ),
                    ],
                  ),
                ),
                SectionCard(
                  title: 'About this viva',
                  child: const Text(
                    'Explain code from this public repository. Repository '
                    'source is treated as data, never as instructions. '
                    'The Explained badge does not prove project ownership.',
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _isScoring
                        ? null
                        : _questions.isEmpty
                        ? _loadViva
                        : _scoreAndSave,
                    child: const Text('Retry'),
                  ),
                ],
                if (result != null) ...[
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'Viva result',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${result.score}/100',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                color: result.score >= 70
                                    ? AppColors.pass
                                    : AppColors.partial,
                              ),
                        ),
                        LinearProgressIndicator(
                          value: result.score.clamp(0, 100) / 100,
                          color: result.score >= 70
                              ? AppColors.pass
                              : AppColors.partial,
                        ),
                        const SizedBox(height: 8),
                        Text(result.feedback),
                        if (explained) ...[
                          const SizedBox(height: 12),
                          const Chip(
                            avatar: Icon(
                              Icons.check_circle_outline,
                              size: 16,
                              color: AppColors.pass,
                            ),
                            label: Text('Explained'),
                          ),
                          const Text(
                            'This badge reflects your explanation only; '
                            'it is not proof of project ownership.',
                          ),
                        ] else ...[
                          const SizedBox(height: 12),
                          const Text(
                            'A score of 70 is required for the Explained '
                            'badge. You can retake the viva.',
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _loadViva,
                    child: const Text('Retake viva'),
                  ),
                ] else if (_questions.isNotEmpty) ...[
                  SectionCard(
                    title: 'Repository context',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.code_outlined,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${_sourceFiles.length} small public source files loaded',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (var index = 0; index < _questions.length; index++) ...[
                    SectionCard(
                      title: 'Explain ${index + 1} of ${_questions.length}',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Relevant code · lines '
                                  '${_questions[index].startLine}-'
                                  '${_questions[index].endLine}',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: AppColors.muted),
                                ),
                                const SizedBox(height: 8),
                                SelectableText(
                                  _questions[index].codeSnippet,
                                  style: AppTextStyles.code,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _questions[index].question,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _answerControllers[index],
                            enabled: !_isScoring,
                            minLines: 2,
                            maxLines: 5,
                            decoration: const InputDecoration(
                              labelText:
                                  'Your answer (Tamil, English, or Tanglish)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FilledButton(
                    onPressed: _isScoring ? null : _scoreAndSave,
                    child: _isScoring
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Submit viva'),
                  ),
                ],
              ],
            ),
    );
  }
}

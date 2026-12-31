// ignore_for_file: deprecated_member_use

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/practical_tasks.dart';
import '../../data/seed.dart';
import '../../data/skills.dart';
import '../../domain/proctoring_logic.dart';
import '../../domain/learning_activity.dart';
import '../../domain/test_logic.dart';
import '../../models/test_evidence.dart';
import '../../models/test_result.dart';
import '../../services/growth_timeline_service.dart';
import '../../services/learning_activity_service.dart';
import '../../services/practical_runner.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/html_css_preview.dart';
import 'mcq_skill_test_page.dart';

class PracticalSkillTestPage extends StatefulWidget {
  const PracticalSkillTestPage({
    super.key,
    required this.test,
    required this.mcqScore,
    required this.mcqAnswers,
    this.activityEventId,
    this.proctoring,
  });

  final McqSkillTest test;
  final int mcqScore;
  final List<String> mcqAnswers;
  final String? activityEventId;
  final ProctoringSession? proctoring;

  @override
  State<PracticalSkillTestPage> createState() => _PracticalSkillTestPageState();
}

class _PracticalSkillTestPageState extends State<PracticalSkillTestPage> {
  final _scrollController = ScrollController();
  final _codeController = TextEditingController();
  final _cssController = TextEditingController();
  final _changeNoteController = TextEditingController();
  late final List<PracticalSkillTask> _tasks;
  late final List<PracticalRunResult?> _latestRuns;
  final List<CodeAttempt> _attempts = [];
  late final List<String> _draftCode;
  late final List<String> _draftCss;
  int _taskIndex = 0;
  bool _isRunning = false;
  bool _isSaving = false;
  bool _showResult = false;
  int _practicalScore = 0;
  int _totalScore = 0;
  String _level = '';
  String? _error;
  String? _saveError;
  late String _activityEventId;
  DateTime? _activityOccurredAt;

  PracticalSkillTask get _task => _tasks[_taskIndex];

  int get _testCount =>
      _tasks.fold<int>(0, (total, task) => total + _checkCount(task));

  int get _passedCount => _latestRuns.whereType<PracticalRunResult>().fold(
    0,
    (total, result) => total + result.passedCount,
  );

  @override
  void initState() {
    super.initState();
    _activityEventId =
        widget.activityEventId ??
        LearningActivityService.newEventId(LearningActivityType.skillTest);
    _tasks = practicalTaskSets[widget.test.skill]!;
    _latestRuns = List<PracticalRunResult?>.filled(_tasks.length, null);
    _draftCode = _tasks.map((task) => task.starterCode).toList();
    _draftCss = _tasks.map((task) => task.starterCss).toList();
    _loadTask();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _codeController.dispose();
    _cssController.dispose();
    _changeNoteController.dispose();
    super.dispose();
  }

  int _checkCount(PracticalSkillTask task) {
    return switch (task.kind) {
      PracticalTaskKind.htmlCss => task.htmlChecks.length,
      PracticalTaskKind.sql => 1,
      PracticalTaskKind.python => task.pythonCases.length,
      PracticalTaskKind.javascript => task.javascriptCases.length,
    };
  }

  String _checkLabel(PracticalSkillTask task, int index) {
    return switch (task.kind) {
      PracticalTaskKind.htmlCss when index < task.htmlChecks.length =>
        task.htmlChecks[index].label,
      PracticalTaskKind.sql => 'Query result',
      PracticalTaskKind.python when index < task.pythonCases.length =>
        task.pythonCases[index].label.isEmpty
            ? 'Case ${index + 1}'
            : task.pythonCases[index].label,
      PracticalTaskKind.javascript when index < task.javascriptCases.length =>
        task.javascriptCases[index].label.isEmpty
            ? 'Case ${index + 1}'
            : task.javascriptCases[index].label,
      _ => 'Check ${index + 1}',
    };
  }

  void _loadTask() {
    _codeController.text = _draftCode[_taskIndex];
    _cssController.text = _draftCss[_taskIndex];
    _changeNoteController.clear();
    _error = null;
  }

  void _invalidateCurrentRun() {
    setState(() {
      _latestRuns[_taskIndex] = null;
      _error = null;
    });
  }

  Future<void> _runTask() async {
    if (_changeNoteController.text.trim().isEmpty) {
      setState(() {
        _error = 'Add a replay note before running the checks.';
      });
      return;
    }
    setState(() {
      _isRunning = true;
      _error = null;
    });
    final stopwatch = Stopwatch()..start();
    late final PracticalRunResult result;
    try {
      result = await const PracticalRunner().run(
        _task,
        code: _codeController.text,
        css: _cssController.text,
      );
    } on Object catch (error, stackTrace) {
      debugPrint('Practical ${_task.kind.name} run error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'Practical worker stack');
      result = PracticalRunResult(
        error: error.toString(),
        checks: List<PracticalCheckResult>.generate(
          _checkCount(_task),
          (index) => PracticalCheckResult(
            label: _checkLabel(_task, index),
            passed: false,
            expected: null,
            actual: null,
            error: error.toString(),
          ),
        ),
      );
    } finally {
      stopwatch.stop();
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _isRunning = false;
      _latestRuns[_taskIndex] = result;
      _error = result.error.isEmpty ? null : result.error;
      _attempts.add(
        CodeAttempt(
          code: _attemptCode(),
          seconds: stopwatch.elapsed.inSeconds,
          passedCount: result.passedCount,
          errorText: _attemptError(result),
          taskId: _task.id,
          testCount: result.checks.length,
          changeNote: _changeNoteController.text.trim(),
          failedCaseLabels: result.checks
              .where((check) => !check.passed)
              .map((check) => check.label)
              .toList(),
        ),
      );
    });
  }

  String _attemptCode() {
    if (_task.kind != PracticalTaskKind.htmlCss) {
      return _codeController.text;
    }
    return 'HTML\n${_codeController.text}\n\nCSS\n${_cssController.text}';
  }

  String _attemptError(PracticalRunResult result) {
    if (result.error.isNotEmpty) {
      return result.error;
    }
    return result.checks
        .where((check) => !check.passed)
        .map(
          (check) => check.error.isNotEmpty
              ? '${check.label}: ${check.error}'
              : '${check.label}: expected ${jsonEncode(check.expected)}, got ${jsonEncode(check.actual)}',
        )
        .join('; ');
  }

  void _nextTask() {
    setState(() {
      _taskIndex++;
      _loadTask();
    });
    _scrollToTaskStart();
  }

  void _scrollToTaskStart() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    });
  }

  Future<void> _finish() async {
    if (_latestRuns.any((run) => run == null)) {
      setState(() {
        _error = 'Run the checks for both tasks before finishing.';
      });
      return;
    }
    if (_isSaving) {
      return;
    }

    _activityOccurredAt ??= DateTime.now();
    _practicalScore = ((_passedCount / _testCount) * 100).round();
    _totalScore = calculatePracticalSkillTestScore(
      mcqScore: widget.mcqScore,
      practicalScore: _practicalScore,
    );
    _level = levelForScore(_totalScore);
    setState(() {
      _isSaving = true;
      _error = null;
      _saveError = null;
    });

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw FirebaseAuthException(
          code: 'no-current-user',
          message: 'You must be signed in to save a test result.',
        );
      }
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();
      final resultDocument = firestore
          .collection('testResults')
          .doc(skillResultDocumentId(uid, widget.test.skill));
      batch.set(resultDocument, <String, dynamic>{
        'uid': uid,
        'skill': widget.test.skill,
        'method': 'practical',
        'proctoringMode':
            widget.proctoring?.mode.storageValue ?? 'not_recorded',
        'proctorWarnings': widget.proctoring?.warningCount ?? 0,
        'mcqScore': widget.mcqScore,
        'codeScore': _practicalScore,
        'practicalScore': _practicalScore,
        'explainStatus': 'not_scored',
        'total': _totalScore,
        'level': _level,
        'testCount': _testCount,
        'attempts': _attempts.map((attempt) => attempt.toMap()).toList(),
        'pasteCount': 0,
        'questions': widget.test.questions
            .map((question) => question.question)
            .toList(),
        'answers': widget.mcqAnswers,
        'feedback': '',
        'journeySummary': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(firestore.collection('users').doc(uid), <String, dynamic>{
        'verifiedSkills.${skillKey(widget.test.skill)}': _totalScore >= 40
            ? <String, dynamic>{
                'score': _totalScore,
                'level': _level,
                'method': 'practical',
              }
            : FieldValue.delete(),
      });
      appendGrowthAttemptToBatch(
        firestore: firestore,
        batch: batch,
        uid: uid,
        skill: widget.test.skill,
        score: _totalScore,
      );
      final proctoring = widget.proctoring;
      if (proctoring != null) {
        await proctoring.finish();
        if (!mounted || proctoring.isEnded) {
          return;
        }
      }
      await batch.commit();
      await LearningActivityService().recordEvent(
        uid: uid,
        type: LearningActivityType.skillTest,
        eventId: _activityEventId,
        occurredAt: _activityOccurredAt,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _showResult = true;
      });
    } catch (error, stackTrace) {
      debugPrint('Practical result save error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'Practical save stack');
      if (!mounted) {
        return;
      }
      setState(() {
        _saveError = 'Unable to save test result: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _retake() {
    final proctoring = widget.proctoring;
    if (proctoring != null) {
      proctoring.requestRetake();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => McqSkillTestPage(test: widget.test),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.test.skill} practical test')),
      body: _showResult ? _buildResult() : _buildTask(),
    );
  }

  Widget _buildTask() {
    final result = _latestRuns[_taskIndex];
    final runButton = result == null
        ? FilledButton(
            key: const ValueKey('practical-run'),
            onPressed: _isRunning || _isSaving ? null : _runTask,
            child: Text(_isRunning ? 'Loading and running…' : 'Run checks'),
          )
        : OutlinedButton(
            key: const ValueKey('practical-run'),
            onPressed: _isRunning || _isSaving ? null : _runTask,
            child: Text(_isRunning ? 'Loading and running…' : 'Run checks'),
          );
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.all(24),
      children: [
        _testHero(
          title:
              '${widget.test.skill} · Task ${_taskIndex + 1} of ${_tasks.length}',
          subtitle: 'Your MCQ score: ${widget.mcqScore}/100',
          progress: (_taskIndex + 1) / _tasks.length,
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: _task.title,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_task.instructions),
              const SizedBox(height: 16),
              if (_task.kind == PracticalTaskKind.htmlCss) ...[
                _codeField(
                  label: 'HTML',
                  keyName: 'practical-html',
                  controller: _codeController,
                  onChanged: (value) => _draftCode[_taskIndex] = value,
                ),
                const SizedBox(height: 12),
                _codeField(
                  label: 'CSS',
                  keyName: 'practical-css',
                  controller: _cssController,
                  onChanged: (value) => _draftCss[_taskIndex] = value,
                ),
              ] else
                _codeField(
                  label: _task.kind == PracticalTaskKind.sql
                      ? 'SQL query'
                      : 'Python code',
                  keyName: 'practical-code',
                  controller: _codeController,
                  onChanged: (value) => _draftCode[_taskIndex] = value,
                ),
              const SizedBox(height: 12),
              TextField(
                key: ValueKey('practical-change-note-$_taskIndex'),
                controller: _changeNoteController,
                enabled: !_isRunning && !_isSaving,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'What did you check or change? (replay note)',
                ),
                onChanged: (_) {
                  if (_error != null) {
                    setState(() {
                      _error = null;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  runButton,
                  if (_isRunning)
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              if (_isRunning) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
                Text(
                  _task.kind == PracticalTaskKind.python
                      ? 'Loading the pinned Python runtime and running tests…'
                      : 'Running deterministic checks…',
                ),
              ],
              if (_task.kind == PracticalTaskKind.htmlCss) ...[
                const SizedBox(height: 16),
                HtmlCssPreview(
                  html: _codeController.text,
                  css: _cssController.text,
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.fail),
                ),
              ],
              if (result != null) ...[
                const SizedBox(height: 16),
                Text(
                  'Checks: ${result.passedCount}/${result.checks.length} passed',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                ...result.checks.map(_buildCheck),
              ],
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                children: [
                  if (_taskIndex > 0)
                    OutlinedButton(
                      onPressed: _isRunning || _isSaving
                          ? null
                          : () {
                              setState(() {
                                _taskIndex--;
                                _loadTask();
                              });
                              _scrollToTaskStart();
                            },
                      child: const Text('Previous task'),
                    ),
                  if (_taskIndex < _tasks.length - 1)
                    FilledButton(
                      key: const ValueKey('practical-next'),
                      onPressed: result == null || _isRunning || _isSaving
                          ? null
                          : _nextTask,
                      child: const Text('Next task'),
                    )
                  else
                    FilledButton(
                      key: const ValueKey('practical-finish'),
                      onPressed: _isRunning || _isSaving ? null : _finish,
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Finish practical test'),
                    ),
                ],
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _saveError!,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _codeField({
    required String label,
    required String keyName,
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      key: ValueKey('$keyName-$_taskIndex'),
      controller: controller,
      enabled: !_isRunning && !_isSaving,
      minLines: 8,
      maxLines: 18,
      autocorrect: false,
      enableSuggestions: false,
      style: AppTextStyles.code,
      decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
      onChanged: (value) {
        onChanged(value);
        _invalidateCurrentRun();
      },
    );
  }

  Widget _buildCheck(PracticalCheckResult check) {
    final detail = check.error.isNotEmpty
        ? check.error
        : 'Expected ${check.expected}; actual ${check.actual}';
    return Card(
      child: ListTile(
        leading: Icon(
          check.passed ? Icons.check_circle : Icons.cancel_outlined,
          color: check.passed ? AppColors.pass : AppColors.fail,
        ),
        title: Text(check.label),
        subtitle: Text(detail),
      ),
    );
  }

  Widget _buildResult() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(color: AppColors.sidebar),
                  child: Column(
                    children: [
                      Text(
                        '${widget.test.skill} result',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: AppColors.onPrimary),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '$_totalScore / 100',
                        key: const ValueKey('practical-score'),
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(color: AppColors.onPrimary),
                      ),
                      Text(
                        _level,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.sidebarText),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Chip(
                        label: Text(
                          _totalScore >= 40
                              ? 'Verified (practical)'
                              : 'Not verified',
                        ),
                        backgroundColor: _totalScore >= 40
                            ? AppColors.pass.withValues(alpha: 0.1)
                            : AppColors.fail.withValues(alpha: 0.1),
                      ),
                      LinearProgressIndicator(
                        value: _totalScore.clamp(0, 100) / 100,
                      ),
                      const SizedBox(height: 16),
                      Text('MCQ: ${widget.mcqScore}/100'),
                      Text('Practical: $_practicalScore/100'),
                      const SizedBox(height: 12),
                      Text(
                        _totalScore >= 40
                            ? '${widget.test.skill} was verified.'
                            : 'Keep practising and retake the test.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _retake,
                        child: const Text('Retake'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _testHero({
    required String title,
    required String subtitle,
    required double progress,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.sidebar,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppColors.onPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.sidebarText),
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: progress,
            color: AppColors.onPrimary,
            backgroundColor: AppColors.activeSidebar,
          ),
        ],
      ),
    );
  }
}

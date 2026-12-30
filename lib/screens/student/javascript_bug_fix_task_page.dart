// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../data/practical_tasks.dart';
import '../../domain/test_logic.dart';
import '../../models/test_evidence.dart';
import '../../models/test_result.dart';
import '../../services/practical_runner.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../shared/replay_screen.dart';

class JavascriptBugFixTaskPage extends StatefulWidget {
  const JavascriptBugFixTaskPage({super.key});

  @override
  State<JavascriptBugFixTaskPage> createState() =>
      _JavascriptBugFixTaskPageState();
}

class _JavascriptBugFixTaskPageState extends State<JavascriptBugFixTaskPage> {
  final _codeController = TextEditingController(
    text: javascriptBugFixTask.starterCode,
  );
  final _noteController = TextEditingController();
  final List<CodeAttempt> _attempts = [];
  PracticalRunResult? _result;
  bool _isRunning = false;
  bool _isComplete = false;
  int _score = 0;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _runChecks() async {
    final code = _codeController.text;
    final changeNote = _noteController.text.trim();
    if (changeNote.isEmpty) {
      setState(() {
        _error = 'Describe your investigation or fix in the replay note.';
      });
      return;
    }
    final stopwatch = Stopwatch()..start();
    setState(() {
      _isRunning = true;
      _result = null;
      _error = null;
    });

    late final PracticalRunResult result;
    try {
      result = await const PracticalRunner().run(
        javascriptBugFixTask,
        code: code,
        css: '',
      );
    } on Object catch (error, stackTrace) {
      debugPrint('Optional JavaScript bug-fix run error: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: 'Optional JavaScript worker stack',
      );
      result = PracticalRunResult(
        error: error.toString(),
        checks: List<PracticalCheckResult>.generate(
          javascriptBugFixTask.javascriptCases.length,
          (index) => PracticalCheckResult(
            label: javascriptBugFixTask.javascriptCases[index].label.isEmpty
                ? 'Case ${index + 1}'
                : javascriptBugFixTask.javascriptCases[index].label,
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
      _result = result;
      _isRunning = false;
      _attempts.add(
        CodeAttempt(
          code: code,
          seconds: stopwatch.elapsed.inSeconds,
          passedCount: result.passedCount,
          errorText: _attemptError(result),
          taskId: javascriptBugFixTask.id,
          testCount: result.checks.length,
          changeNote: changeNote,
          failedCaseLabels: result.checks
              .where((check) => !check.passed)
              .map((check) => check.label)
              .toList(),
        ),
      );
    });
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

  void _finish() {
    if (_result == null) {
      return;
    }
    setState(() {
      _score = ((_result!.passedCount / _result!.checks.length) * 100).round();
      _isComplete = true;
    });
  }

  TestEvidence _replayResult() {
    return TestResult(
      documentId: 'optional-javascript-${javascriptBugFixTask.id}',
      uid: '',
      skill: 'JavaScript',
      method: 'practical',
      mcqScore: 0,
      codeScore: _score,
      practicalScore: _score,
      attemptTestCount: javascriptBugFixTask.javascriptCases.length,
      explainScore: null,
      explainStatus: 'not_scored',
      total: _score,
      level: levelForScore(_score),
      attempts: List<CodeAttempt>.unmodifiable(_attempts),
      pasteCount: 0,
      questions: const [],
      answers: const [],
      feedback: '',
      journeySummary: '',
      createdAt: null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Optional JavaScript bug-fix')),
      body: _isComplete ? _buildResult() : _buildEditor(),
    );
  }

  Widget _buildEditor() {
    final result = _result;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _practiceHero(
          title: javascriptBugFixTask.title,
          subtitle: 'Optional practice. This task does not change your JavaScript test score or verification.',
        ),
        SectionCard(
          title: 'Investigate and repair',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(javascriptBugFixTask.instructions),
              const SizedBox(height: 16),
              TextField(
                key: const ValueKey('javascript-bugfix-code'),
                controller: _codeController,
                enabled: !_isRunning,
                minLines: 8,
                maxLines: 18,
                autocorrect: false,
                enableSuggestions: false,
                style: AppTextStyles.code,
                decoration: const InputDecoration(
                  labelText: 'JavaScript code',
                  alignLabelWithHint: true,
                ),
                onChanged: (_) {
                  setState(() {
                    _result = null;
                    _error = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('javascript-bugfix-note'),
                controller: _noteController,
                enabled: !_isRunning,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'How did you find and fix the bug?',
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
                children: [
                  FilledButton(
                    key: const ValueKey('javascript-bugfix-run'),
                    onPressed: _isRunning ? null : _runChecks,
                    child: Text(_isRunning ? 'Running checks…' : 'Run checks'),
                  ),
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
                const Text('Running deterministic JavaScript checks…'),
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
                ...result.checks.map(
                  (check) => Card(
                    child: ListTile(
                      leading: Icon(
                        check.passed
                            ? Icons.check_circle
                            : Icons.cancel_outlined,
                        color: check.passed ? AppColors.pass : AppColors.fail,
                      ),
                      title: Text(check.label),
                      subtitle: Text(
                        check.error.isEmpty
                            ? 'Expected ${check.expected}; actual ${check.actual}'
                            : check.error,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                key: const ValueKey('javascript-bugfix-finish'),
                onPressed: result == null || _isRunning ? null : _finish,
                child: const Text('Finish optional task'),
              ),
            ],
          ),
        ),
      ],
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
                  color: AppColors.sidebar,
                  child: Column(
                    children: [
                      Text(
                        'Code Reviewer practice',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: AppColors.onPrimary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$_score / 100',
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(color: AppColors.onPrimary),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Chip(
                        label: Text(
                          'Optional practice · no skill score impact',
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'This optional task does not change your JavaScript test result or verification.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          FilledButton(
                            onPressed: _attempts.isEmpty
                                ? null
                                : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ReplayScreen(
                                          result: _replayResult(),
                                        ),
                                      ),
                                    );
                                  },
                            child: const Text('Watch replay'),
                          ),
                          OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Back to Skill Tests'),
                          ),
                        ],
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

  Widget _practiceHero({required String title, required String subtitle}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.sidebar,
        borderRadius: BorderRadius.circular(20),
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
        ],
      ),
    );
  }
}

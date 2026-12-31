// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/seed.dart';
import '../../data/skills.dart';
import '../../domain/proctoring_logic.dart';
import '../../domain/test_logic.dart';
import '../../domain/learning_activity.dart';
import '../../services/ai_service.dart';
import '../../services/code_runner.dart';
import '../../services/growth_timeline_service.dart';
import '../../services/learning_activity_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/coding_step.dart';
import '../../widgets/explain_back_step.dart';
import 'what_changed_page.dart';

const _javascriptHelpHints = <String>[
  'Think about what makes a value distinct. Repeated copies should count only once.',
  'You can keep track of the largest and second-largest distinct values as you scan the input.',
  'When a value becomes the new largest, the old largest becomes second. Ignore values equal to the current largest, and return null if no second value exists.',
];

class JavascriptSkillTestPage extends StatefulWidget {
  const JavascriptSkillTestPage({super.key, this.proctoring});

  final ProctoringSession? proctoring;

  @override
  State<JavascriptSkillTestPage> createState() => _SkillTestPageState();
}

enum _TestStep { mcq, coding, explain, result }

class _Attempt {
  const _Attempt({
    required this.code,
    required this.seconds,
    required this.passedCount,
    required this.errorText,
    required this.failedCaseLabels,
  });

  final String code;
  final int seconds;
  final int passedCount;
  final String errorText;
  final List<String> failedCaseLabels;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'code': code,
      'seconds': seconds,
      'passedCount': passedCount,
      'errorText': errorText,
      'failedCaseLabels': failedCaseLabels,
    };
  }
}

class _SkillTestPageState extends State<JavascriptSkillTestPage> {
  final _codeController = TextEditingController(text: javascriptCodingStarter);
  final _answerControllers = List<TextEditingController>.generate(
    2,
    (_) => TextEditingController(),
  );

  _TestStep _step = _TestStep.mcq;
  final _mcqAnswers = List<int?>.filled(javascriptMcqs.length, null);
  List<CodeCaseResult> _codeResults = <CodeCaseResult>[];
  final List<_Attempt> _attempts = <_Attempt>[];
  int _mcqIndex = 0;
  bool _isReviewingMcqs = false;
  List<String> _questions = <String>[];
  bool _hasRun = false;
  bool _isRunning = false;
  bool _isGeneratingQuestions = false;
  bool _isScoring = false;
  bool _isSaving = false;
  bool _canContinueWithoutAi = false;
  bool _usingStaticQuestions = false;
  int _pasteCount = 0;
  final List<String> _helpHintsUsed = <String>[];
  String? _error;
  String? _saveError;
  int _mcqScore = 0;
  int _codeScore = 0;
  int? _explainScore;
  String _explainStatus = 'not_scored';
  int _total = 0;
  String _level = '';
  String _feedback = '';
  late DateTime _startedAt;
  late String _activityEventId;
  DateTime? _activityOccurredAt;
  int get mcqTotal => javascriptMcqs.length;
  int get codeTotal => javascriptTestCases.length;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _activityEventId = LearningActivityService.newEventId(
      LearningActivityType.skillTest,
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    for (final controller in _answerControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _resetTest() {
    _activityOccurredAt = null;
    _activityEventId = LearningActivityService.newEventId(
      LearningActivityType.skillTest,
    );
    _codeController.text = javascriptCodingStarter;
    _mcqAnswers.fillRange(0, _mcqAnswers.length, null);
    _mcqIndex = 0;
    _isReviewingMcqs = false;
    for (final controller in _answerControllers) {
      controller.clear();
    }
    _attempts.clear();
    _codeResults = <CodeCaseResult>[];
    _questions = <String>[];
    _hasRun = false;
    _isRunning = false;
    _isGeneratingQuestions = false;
    _isScoring = false;
    _isSaving = false;
    _canContinueWithoutAi = false;
    _usingStaticQuestions = false;
    _pasteCount = 0;
    _helpHintsUsed.clear();
    _error = null;
    _saveError = null;
    _mcqScore = 0;
    _codeScore = 0;
    _explainScore = null;
    _explainStatus = 'not_scored';
    _total = 0;
    _level = '';
    _feedback = '';
    _startedAt = DateTime.now();
    _step = _TestStep.mcq;
  }

  Future<bool> _runCode() async {
    setState(() {
      _isRunning = true;
      _error = null;
    });
    try {
      final results = await const CodeRunner().run(
        _codeController.text,
        javascriptTestCases,
      );
      if (!mounted) {
        return false;
      }
      final passedCount = results.where((result) => result.passed).length;
      final errorText = results
          .where((result) => result.error.isNotEmpty)
          .map((result) => result.error)
          .join('; ');
      setState(() {
        _codeResults = results;
        _hasRun = true;
        _attempts.add(
          _Attempt(
            code: _codeController.text,
            seconds: DateTime.now().difference(_startedAt).inSeconds,
            passedCount: passedCount,
            errorText: errorText,
            failedCaseLabels: results.indexed
                .where((entry) => !entry.$2.passed)
                .map((entry) => javascriptTestCases[entry.$1].label)
                .toList(),
          ),
        );
      });
      return true;
    } catch (error, stackTrace) {
      debugPrint('JavaScript code run error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'JavaScript runner stack');
      if (!mounted) {
        return false;
      }
      setState(() {
        _error = 'Unable to run code: $error';
      });
      return false;
    } finally {
      if (mounted) {
        setState(() {
          _isRunning = false;
        });
      }
    }
  }

  Future<void> _generateQuestions() async {
    setState(() {
      _step = _TestStep.explain;
      _isGeneratingQuestions = true;
      _canContinueWithoutAi = false;
      _usingStaticQuestions = false;
      _error = null;
    });
    try {
      final questions = await AiService().generateQuestions(
        javascriptCodingProblem,
        _codeController.text,
      );
      if (!mounted) {
        return;
      }

      setState(() {
        _questions = questions;
        _canContinueWithoutAi = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Explain-Back question error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'Explain question stack');
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Unable to generate explain-back questions: $error';
        _canContinueWithoutAi = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingQuestions = false;
        });
      }
    }
  }

  Future<void> _continueToExplain() async {
    if (!await _runCode()) {
      return;
    }
    if (!mounted) {
      return;
    }
    await _generateQuestions();
  }

  Future<void> _showHelpHint() async {
    if (_helpHintsUsed.length >= _javascriptHelpHints.length) {
      return;
    }
    final hintIndex = _helpHintsUsed.length;
    setState(() {
      _helpHintsUsed.add('hint_${hintIndex + 1}');
    });
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hint ${hintIndex + 1} of ${_javascriptHelpHints.length}'),
        content: Text(_javascriptHelpHints[hintIndex]),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _continueWithoutAi() {
    setState(() {
      _questions = javascriptStaticExplainQuestions;
      _usingStaticQuestions = true;
      _canContinueWithoutAi = false;
      _error = null;
      _saveError = null;
    });
  }

  Future<void> _finish() async {
    if (_answerControllers.any(
      (controller) => controller.text.trim().isEmpty,
    )) {
      setState(() {
        _error = 'Answer both explain-back questions.';
      });
      return;
    }

    _activityOccurredAt ??= DateTime.now();
    setState(() {
      _isScoring = true;
      _canContinueWithoutAi = false;
      _error = null;
      _saveError = null;
    });
    try {
      if (_usingStaticQuestions) {
        _explainScore = null;
        _explainStatus = 'not_scored';
        _feedback = '';
      } else {
        final result = await AiService().scoreAnswers(
          code: _codeController.text,
          questions: _questions,
          answers: _answerControllers
              .map((controller) => controller.text.trim())
              .toList(),
        );
        if (!mounted) {
          return;
        }
        _explainScore = result.score;
        _explainStatus = 'scored';
        _feedback = result.feedback;
      }
      if (!mounted || widget.proctoring?.isEnded == true) {
        return;
      }

      final mcqCorrect = _mcqAnswers
          .asMap()
          .entries
          .where(
            (entry) => entry.value == javascriptMcqs[entry.key].correctIndex,
          )
          .length;
      final codePassed = _codeResults.where((result) => result.passed).length;
      _mcqScore = mcqTotal == 0 ? 0 : ((mcqCorrect / mcqTotal) * 100).round();
      _codeScore = codeTotal == 0
          ? 0
          : ((codePassed / codeTotal) * 100).round();
      _total = _usingStaticQuestions
          ? calculateSkillTestScoreWithoutExplanation(
              mcqCorrect: mcqCorrect,
              mcqTotal: mcqTotal,
              codePassed: codePassed,
              codeTotal: codeTotal,
            )
          : calculateSkillTestScore(
              mcqCorrect: mcqCorrect,
              mcqTotal: mcqTotal,
              codePassed: codePassed,
              codeTotal: codeTotal,
              explainScore: _explainScore!,
            );
      _level = levelForScore(_total);
      final proctoring = widget.proctoring;
      if (proctoring != null) {
        await proctoring.finish();
        if (!mounted || proctoring.isEnded) {
          return;
        }
      }
      await _saveResult();
      if (!mounted) {
        return;
      }
      setState(() {
        _step = _TestStep.result;
      });
    } catch (error, stackTrace) {
      debugPrint('Explain-Back score or save error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'Explain score stack');
      if (!mounted) {
        return;
      }
      setState(() {
        if (_saveError == null && !_usingStaticQuestions) {
          _canContinueWithoutAi = true;
          _error = 'Unable to score your explanation: $error';
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _isScoring = false;
        });
      }
    }
  }

  Future<void> _saveResult() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'You must be signed in to save a test result.',
      );
    }

    setState(() {
      _isSaving = true;
      _saveError = null;
    });
    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();
      final resultDoc = firestore
          .collection('testResults')
          .doc(skillResultDocumentId(uid, 'JavaScript'));
      batch.set(resultDoc, <String, dynamic>{
        'uid': uid,
        'skill': 'JavaScript',
        'mcqScore': _mcqScore,
        'codeScore': _codeScore,
        if (_explainScore != null) 'explainScore': _explainScore,
        'explainStatus': _explainStatus,
        'total': _total,
        'level': _level,
        'attempts': _attempts.map((attempt) => attempt.toMap()).toList(),
        'pasteCount': _pasteCount,
        'helpHintsUsed': List<String>.unmodifiable(_helpHintsUsed),
        'allTestsPassed':
            _codeResults.length == codeTotal &&
            _codeResults.every((result) => result.passed),
        'questions': _questions,
        'answers': _answerControllers
            .map((controller) => controller.text.trim())
            .toList(),
        'feedback': _feedback,
        'method': 'practical',
        'proctoringMode':
            widget.proctoring?.mode.storageValue ?? 'not_recorded',
        'proctorWarnings': widget.proctoring?.warningCount ?? 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(firestore.collection('users').doc(uid), <String, dynamic>{
        'verifiedSkills.${skillKey('JavaScript')}': _total >= 40
            ? <String, dynamic>{
                'score': _total,
                'level': _level,
                'method': 'practical',
              }
            : FieldValue.delete(),
      });
      appendGrowthAttemptToBatch(
        firestore: firestore,
        batch: batch,
        uid: uid,
        skill: 'JavaScript',
        score: _total,
      );
      await batch.commit();
      await LearningActivityService().recordEvent(
        uid: uid,
        type: LearningActivityType.skillTest,
        eventId: _activityEventId,
        occurredAt: _activityOccurredAt,
      );
    } catch (error, stackTrace) {
      debugPrint('JavaScript result save error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'JavaScript save stack');
      if (!mounted) {
        return;
      }
      setState(() {
        _saveError = 'Unable to save test result: $error';
      });
      rethrow;
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _goToCoding() {
    if (_mcqAnswers.any((answer) => answer == null)) {
      setState(() {
        _error = 'Answer all 5 questions to continue.';
      });
      return;
    }
    setState(() {
      _step = _TestStep.coding;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('JavaScript skill test')),
      body: switch (_step) {
        _TestStep.mcq => _buildMcq(),
        _TestStep.coding => _buildCoding(),
        _TestStep.explain => _buildExplain(),
        _TestStep.result => _buildResult(),
      },
    );
  }

  Widget _buildMcq() {
    if (_isReviewingMcqs) {
      return _buildMcqReview();
    }
    final question = javascriptMcqs[_mcqIndex];
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _testHero(
          title: 'JavaScript · Question ${_mcqIndex + 1}',
          subtitle: 'Answer all five questions, then review before coding.',
          progress: (_mcqIndex + 1) / javascriptMcqs.length,
        ),
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                question.question,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ...question.options.asMap().entries.map(
                (option) => RadioListTile<int>(
                  value: option.key,
                  groupValue: _mcqAnswers[_mcqIndex],
                  title: Text(option.value),
                  onChanged: (value) {
                    setState(() {
                      _mcqAnswers[_mcqIndex] = value;
                      _error = null;
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: _mcqIndex == 0
                  ? null
                  : () => setState(() => _mcqIndex--),
              child: const Text('Previous'),
            ),
            FilledButton(
              onPressed: () {
                if (_mcqAnswers[_mcqIndex] == null) {
                  setState(() => _error = 'Choose an answer to continue.');
                  return;
                }
                setState(() {
                  _error = null;
                  if (_mcqIndex == javascriptMcqs.length - 1) {
                    _isReviewingMcqs = true;
                  } else {
                    _mcqIndex++;
                  }
                });
              },
              child: Text(
                _mcqIndex == javascriptMcqs.length - 1
                    ? 'Review answers'
                    : 'Next',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMcqReview() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _testHero(
          title: 'Review MCQs',
          subtitle: 'Change any answer before moving on to the coding problem.',
        ),
        ...javascriptMcqs.asMap().entries.map(
          (entry) => Card(
            child: ListTile(
              title: Text('${entry.key + 1}. ${entry.value.question}'),
              subtitle: Text(
                _mcqAnswers[entry.key] == null
                    ? 'Not answered'
                    : entry.value.options[_mcqAnswers[entry.key]!],
              ),
              trailing: TextButton(
                onPressed: () => setState(() {
                  _mcqIndex = entry.key;
                  _isReviewingMcqs = false;
                }),
                child: const Text('Change'),
              ),
            ),
          ),
        ),
        if (_error != null)
          Text(
            _error!,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => setState(() => _isReviewingMcqs = false),
              child: const Text('Back to questions'),
            ),
            FilledButton(
              onPressed: _goToCoding,
              child: const Text('Continue to coding'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCoding() {
    return CodingStep(
      controller: _codeController,
      problem: javascriptCodingProblem,
      results: _codeResults,
      hasRun: _hasRun,
      isRunning: _isRunning,
      pasteCount: _pasteCount,
      error: _error,
      onRun: _runCode,
      onContinue: _continueToExplain,
      onPaste: () {
        setState(() {
          _pasteCount++;
        });
      },
      hints: _javascriptHelpHints,
      hintsUsed: _helpHintsUsed.length,
      onHint: _showHelpHint,
    );
  }

  Widget _buildExplain() {
    return ExplainBackStep(
      questions: _questions,
      answerControllers: _answerControllers,
      isLoading: _isGeneratingQuestions,
      isSubmitting: _isScoring || _isSaving,
      error: _saveError ?? _error,
      onRetry: _generateQuestions,
      canContinueWithoutAi: _canContinueWithoutAi,
      usingStaticQuestions: _usingStaticQuestions,
      onContinueWithoutAi: _continueWithoutAi,
      onFinish: _finish,
      onAnswerChanged: () => setState(() {}),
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
                      Icon(
                        _total >= 40
                            ? Icons.verified_outlined
                            : Icons.school_outlined,
                        size: 52,
                        color: AppColors.onPrimary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'JavaScript result',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: AppColors.onPrimary),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '$_total / 100',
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
                      Text('MCQ: $_mcqScore'),
                      Text('Coding: $_codeScore'),
                      Text(
                        _explainScore == null
                            ? 'Explanation not scored'
                            : 'Explanation: $_explainScore',
                      ),
                      const SizedBox(height: 16),
                      if (_feedback.isNotEmpty) ...[
                        Text(_feedback, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        _total >= 40
                            ? 'Your JavaScript skill was verified.'
                            : 'Keep practising and try again.',
                        textAlign: TextAlign.center,
                      ),
                      if (_codeResults.length == codeTotal &&
                          _codeResults.every((result) => result.passed)) ...[
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => WhatChangedPage(
                                  initialCode: _codeController.text,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.change_circle_outlined),
                          label: const Text('Try changed requirement'),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () {
                          final proctoring = widget.proctoring;
                          if (proctoring == null) {
                            setState(_resetTest);
                          } else {
                            proctoring.requestRetake();
                          }
                        },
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
    double? progress,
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
          if (progress != null) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: progress,
              color: AppColors.onPrimary,
              backgroundColor: AppColors.activeSidebar,
            ),
          ],
        ],
      ),
    );
  }
}

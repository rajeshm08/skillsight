// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/practical_tasks.dart';
import '../../data/seed.dart';
import '../../data/skills.dart';
import '../../domain/proctoring_logic.dart';
import '../../domain/learning_activity.dart';
import '../../domain/test_logic.dart';
import '../../services/growth_timeline_service.dart';
import '../../services/learning_activity_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import 'practical_skill_test_page.dart';

class McqSkillTestPage extends StatefulWidget {
  const McqSkillTestPage({super.key, required this.test, this.proctoring});

  final McqSkillTest test;
  final ProctoringSession? proctoring;

  @override
  State<McqSkillTestPage> createState() => _McqSkillTestPageState();
}

class _McqSkillTestPageState extends State<McqSkillTestPage> {
  late List<int?> _answers;
  bool _isSaving = false;
  bool _showResult = false;
  bool _isReviewing = false;
  int _questionIndex = 0;
  int _score = 0;
  String _level = '';
  String? _error;
  late String _activityEventId;
  DateTime? _activityOccurredAt;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _activityOccurredAt = null;
    _activityEventId = LearningActivityService.newEventId(
      LearningActivityType.skillTest,
    );
    _answers = List<int?>.filled(widget.test.questions.length, null);
    _showResult = false;
    _isReviewing = false;
    _questionIndex = 0;
    _score = 0;
    _level = '';
    _error = null;
  }

  Future<void> _finish() async {
    if (_answers.any((answer) => answer == null)) {
      setState(() {
        _error = 'Answer all 10 questions.';
      });
      return;
    }
    _activityOccurredAt ??= DateTime.now();
    final correct = _answers
        .asMap()
        .entries
        .where(
          (entry) =>
              entry.value == widget.test.questions[entry.key].correctIndex,
        )
        .length;
    final score = ((correct / widget.test.questions.length) * 100).round();
    setState(() {
      _isSaving = true;
      _error = null;
      _score = score;
      _level = levelForScore(score);
    });

    if (practicalTaskSets.containsKey(widget.test.skill)) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PracticalSkillTestPage(
            test: widget.test,
            mcqScore: score,
            proctoring: widget.proctoring,
            mcqAnswers: _answers
                .map((answer) => answer?.toString() ?? '')
                .toList(),
            activityEventId: _activityEventId,
          ),
        ),
      );
      return;
    }

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw FirebaseAuthException(
          code: 'no-current-user',
          message: 'You must be signed in.',
        );
      }
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();
      final resultDoc = firestore
          .collection('testResults')
          .doc(skillResultDocumentId(uid, widget.test.skill));
      batch.set(resultDoc, <String, dynamic>{
        'uid': uid,
        'skill': widget.test.skill,
        'mcqScore': score,
        'codeScore': 0,
        'explainStatus': 'not_scored',
        'total': score,
        'level': _level,
        'method': 'mcq',
        'proctoringMode':
            widget.proctoring?.mode.storageValue ?? 'not_recorded',
        'proctorWarnings': widget.proctoring?.warningCount ?? 0,
        'attempts': <Map<String, dynamic>>[],
        'pasteCount': 0,
        'questions': widget.test.questions
            .map((question) => question.question)
            .toList(),
        'answers': _answers.map((answer) => answer?.toString() ?? '').toList(),
        'feedback': '',
        'journeySummary': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(firestore.collection('users').doc(uid), <String, dynamic>{
        'verifiedSkills.${skillKey(widget.test.skill)}': score >= 40
            ? <String, dynamic>{
                'score': score,
                'level': _level,
                'method': 'mcq',
              }
            : FieldValue.delete(),
      });
      appendGrowthAttemptToBatch(
        firestore: firestore,
        batch: batch,
        uid: uid,
        skill: widget.test.skill,
        score: score,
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
      debugPrint('MCQ test save error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'MCQ save stack');
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Unable to save test result: $error';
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
    return Scaffold(
      appBar: AppBar(title: Text('${widget.test.skill} MCQ')),
      body: _showResult ? _buildResult() : _buildQuestions(),
    );
  }

  Widget _buildQuestions() {
    if (_isReviewing) {
      return _buildReview();
    }
    final question = widget.test.questions[_questionIndex];
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _testHero(
          title: '${widget.test.skill} test',
          subtitle:
              'Question ${_questionIndex + 1} of ${widget.test.questions.length}',
          progress: (_questionIndex + 1) / widget.test.questions.length,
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
                  groupValue: _answers[_questionIndex],
                  title: Text(option.value),
                  onChanged: (value) {
                    setState(() {
                      _answers[_questionIndex] = value;
                      _error = null;
                    });
                  },
                ),
              ),
            ],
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
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: _questionIndex == 0
                  ? null
                  : () => setState(() => _questionIndex--),
              child: const Text('Previous'),
            ),
            FilledButton(
              onPressed: () {
                if (_answers[_questionIndex] == null) {
                  setState(() => _error = 'Choose an answer to continue.');
                  return;
                }
                setState(() {
                  _error = null;
                  if (_questionIndex == widget.test.questions.length - 1) {
                    _isReviewing = true;
                  } else {
                    _questionIndex++;
                  }
                });
              },
              child: Text(
                _questionIndex == widget.test.questions.length - 1
                    ? 'Review answers'
                    : 'Next',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildReview() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _testHero(
          title: 'Review your answers',
          subtitle: 'Change any answer before submitting the test.',
        ),
        ...widget.test.questions.asMap().entries.map(
          (entry) => Card(
            child: ListTile(
              title: Text('${entry.key + 1}. ${entry.value.question}'),
              subtitle: Text(
                _answers[entry.key] == null
                    ? 'Not answered'
                    : entry.value.options[_answers[entry.key]!],
              ),
              trailing: TextButton(
                onPressed: () => setState(() {
                  _questionIndex = entry.key;
                  _isReviewing = false;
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
              onPressed: () => setState(() => _isReviewing = false),
              child: const Text('Back to questions'),
            ),
            FilledButton(
              onPressed: _isSaving ? null : _finish,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Finish test'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildResult() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$_score / 100',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: _score.clamp(0, 100) / 100),
                const SizedBox(height: 8),
                Text(_level),
                const SizedBox(height: 16),
                Text(
                  _score >= 40
                      ? '${widget.test.skill} was verified.'
                      : 'Keep practising and retake the test.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    final proctoring = widget.proctoring;
                    if (proctoring == null) {
                      setState(_reset);
                    } else {
                      proctoring.requestRetake();
                    }
                  },
                  child: const Text('Retake'),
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

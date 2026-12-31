// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/learning_activity.dart';
import '../../domain/study_guide_practice.dart';
import '../../models/app_user.dart';
import '../../services/ai_service.dart';
import '../../services/learning_activity_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';

class StudyGuidePracticePage extends StatefulWidget {
  const StudyGuidePracticePage({
    super.key,
    required this.skill,
    required this.topic,
    required this.initialProgress,
    required this.onCompleted,
    this.initialQuestions,
    this.recentlyAsked = const <String>[],
  });

  final String skill;
  final StudyGuideTopic topic;
  final StudyGuideTopicProgress initialProgress;
  final Future<void> Function(StudyGuideTopicProgress progress) onCompleted;
  final List<StudyGuideQuestion>? initialQuestions;
  final List<String> recentlyAsked;

  @override
  State<StudyGuidePracticePage> createState() => _StudyGuidePracticePageState();
}

class _StudyGuidePracticePageState extends State<StudyGuidePracticePage> {
  List<StudyGuideQuestion> _questions = <StudyGuideQuestion>[];
  final List<int?> _answers = <int?>[];
  int _questionIndex = 0;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _offlineQuestions = false;
  String? _loadError;
  String? _progressError;
  StudyGuideTopicProgress? _completedProgress;
  late final String _activityEventId;
  DateTime? _activityOccurredAt;

  @override
  void initState() {
    super.initState();
    _activityEventId = LearningActivityService.newEventId(
      LearningActivityType.studyPractice,
    );
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    if (widget.initialQuestions case final initialQuestions?) {
      setState(() {
        _questions = List<StudyGuideQuestion>.from(initialQuestions);
        _answers
          ..clear()
          ..addAll(List<int?>.filled(_questions.length, null));
        _isLoading = false;
      });
      return;
    }
    try {
      final response = await AiService().generateStudyGuideQuestions(
        skill: widget.skill,
        topic: widget.topic.title,
        lesson: widget.topic.lesson,
        recentlyAsked: _recentQuestionHistory,
      );
      final questions = validateAndShuffleStudyQuestions(
        response,
        recentlyAsked: _recentQuestionHistory,
      );
      if (questions.length != 5) {
        throw const FormatException(
          'AI did not return five valid, new questions.',
        );
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _setQuestions(questions);
      });
    } catch (error, stackTrace) {
      logPageError('Study Guide practice questions', error, stackTrace);
      if (!mounted) {
        return;
      }
      final questions = fallbackStudyQuestions(
        widget.skill,
        recentlyAsked: _recentQuestionHistory,
      );
      if (questions.length != 5) {
        setState(() {
          _loadError = 'No offline questions are available for this skill.';
          _isLoading = false;
        });
        return;
      }
      setState(() {
        _offlineQuestions = true;
        _setQuestions(questions);
      });
    }
  }

  List<String> get _recentQuestionHistory {
    return <String>{
      ...widget.initialProgress.recentQuestions,
      ...widget.recentlyAsked,
    }.toList();
  }

  void _setQuestions(List<StudyGuideQuestion> questions) {
    _questions = questions;
    _answers
      ..clear()
      ..addAll(List<int?>.filled(questions.length, null));
    _isLoading = false;
    _loadError = null;
  }

  void _answer() {
    if (_answers[_questionIndex] == null) {
      return;
    }
    if (_questionIndex < _questions.length - 1) {
      setState(() {
        _questionIndex++;
      });
      return;
    }
    _finishPractice();
  }

  Future<void> _finishPractice() async {
    _activityOccurredAt ??= DateTime.now();
    final score =
        _answers.where((answer) => answer != null).indexed.where((entry) {
          return entry.$2 == _questions[entry.$1].answerIndex;
        }).length *
        100 ~/
        _questions.length;
    final history = <String>[
      ..._recentQuestionHistory,
      ..._questions.map((question) => question.question),
    ];
    final progress = StudyGuideTopicProgress(
      completedPractices: widget.initialProgress.completedPractices + 1,
      lastScore: score,
      recentQuestions: history.length <= 30
          ? history
          : history.sublist(history.length - 30),
    );
    setState(() {
      _isSaving = true;
      _progressError = null;
      _completedProgress = progress;
    });
    try {
      await widget.onCompleted(progress);
    } catch (error, stackTrace) {
      logPageError('Save Study Guide progress', error, stackTrace);
      if (mounted) {
        setState(() {
          _progressError =
              'Your practice finished, but progress could not be saved.';
        });
      }
    }
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw StateError('You must be signed in to record learning activity.');
      }
      await LearningActivityService().recordEvent(
        uid: uid,
        type: LearningActivityType.studyPractice,
        eventId: _activityEventId,
        occurredAt: _activityOccurredAt,
      );
    } catch (error, stackTrace) {
      logPageError('Save Study Guide activity', error, stackTrace);
      if (mounted) {
        setState(() {
          _progressError = _progressError == null
              ? 'Your practice finished, but its activity could not be saved.'
              : 'Your practice finished, but progress and activity could not be saved.';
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
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.topic.title)),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Preparing your questions…'),
            ],
          ),
        ),
      );
    }
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.topic.title)),
        body: PageError(message: _loadError!, onRetry: _loadQuestions),
      );
    }
    if (_completedProgress != null) {
      return _buildSummary();
    }
    return _buildQuestion();
  }

  Widget _buildQuestion() {
    final question = _questions[_questionIndex];
    final selectedAnswer = _answers[_questionIndex];
    final answered = selectedAnswer != null;
    final isCorrect = answered && selectedAnswer == question.answerIndex;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.skill} · ${widget.topic.title}')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _practiceHero(
            title:
                'Practice · Question ${_questionIndex + 1} of ${_questions.length}',
            subtitle: 'Practice, does not affect verification',
            progress: (_questionIndex + 1) / _questions.length,
          ),
          if (_offlineQuestions)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Chip(label: Text('Offline questions')),
              ),
            ),
          SectionCard(
            title: 'Question',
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
                    groupValue: selectedAnswer,
                    title: Text(option.value),
                    onChanged: answered
                        ? null
                        : (value) =>
                              setState(() => _answers[_questionIndex] = value),
                  ),
                ),
                if (answered) ...[
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    isCorrect ? 'Correct' : 'Wrong',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isCorrect ? AppColors.pass : AppColors.fail,
                    ),
                  ),
                  if (!isCorrect)
                    Text('Correct answer: ${question.correctAnswer}'),
                  const SizedBox(height: 4),
                  Text(question.explanation),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: selectedAnswer == null || _isSaving ? null : _answer,
              child: Text(
                !answered
                    ? 'Check answer'
                    : _questionIndex == _questions.length - 1
                    ? 'See summary'
                    : 'Next question',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final progress = _completedProgress!;
    final wrongIndexes = <int>[
      for (var index = 0; index < _questions.length; index++)
        if (_answers[index] != _questions[index].answerIndex) index,
    ];
    final score = progress.lastScore;
    return Scaffold(
      appBar: AppBar(title: const Text('Practice summary')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _practiceHero(
            title: '${widget.skill} · ${widget.topic.title}',
            subtitle: 'Practice, does not affect verification',
            progress: score / 100,
          ),
          SectionCard(
            title: 'Practice summary',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$score%',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: score >= 70 ? AppColors.pass : AppColors.partial,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${_answers.length - wrongIndexes.length} of ${_answers.length} correct',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: score / 100,
                  color: score >= 70 ? AppColors.pass : AppColors.partial,
                ),
                const SizedBox(height: 12),
                Text(
                  'Weak topic: ${wrongIndexes.isEmpty ? 'No weak topic found in this practice' : widget.topic.title}',
                ),
                if (_offlineQuestions) ...[
                  const SizedBox(height: 8),
                  const Chip(label: Text('Offline questions')),
                ],
                if (_progressError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _progressError!,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                if (_isSaving) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  const Text('Saving progress…'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (wrongIndexes.isEmpty)
            const EmptyState(
              message: 'You got every question right. Great work!',
            )
          else ...[
            Text(
              'Review your mistakes',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ...wrongIndexes.map((index) {
              final question = _questions[index];
              final answerIndex = _answers[index]!;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SectionCard(
                  title: 'Question ${index + 1}',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(question.question),
                      const SizedBox(height: 8),
                      Text('Your answer: ${question.options[answerIndex]}'),
                      Text('Correct answer: ${question.correctAnswer}'),
                      const SizedBox(height: 8),
                      Text('Why: ${question.explanation}'),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton(
                onPressed: wrongIndexes.isEmpty || _isSaving
                    ? null
                    : _practiceMistakes,
                child: const Text('Practice my mistakes'),
              ),
              FilledButton(
                onPressed: _isSaving ? null : _newQuestions,
                child: const Text('New questions'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _practiceHero({
    required String title,
    required String subtitle,
    required double progress,
  }) {
    return Container(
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
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              color: AppColors.onPrimary,
              backgroundColor: AppColors.activeSidebar,
            ),
          ),
        ],
      ),
    );
  }

  void _practiceMistakes() {
    final progress = _completedProgress!;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => StudyGuidePracticePage(
          skill: widget.skill,
          topic: widget.topic,
          initialProgress: progress,
          recentlyAsked: _questions
              .map((question) => question.question)
              .toList(),
          initialQuestions: [
            for (var index = 0; index < _questions.length; index++)
              if (_answers[index] != _questions[index].answerIndex)
                _questions[index],
          ],
          onCompleted: widget.onCompleted,
        ),
      ),
    );
  }

  void _newQuestions() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => StudyGuidePracticePage(
          skill: widget.skill,
          topic: widget.topic,
          initialProgress: _completedProgress!,
          recentlyAsked: _questions
              .map((question) => question.question)
              .toList(),
          onCompleted: widget.onCompleted,
        ),
      ),
    );
  }
}

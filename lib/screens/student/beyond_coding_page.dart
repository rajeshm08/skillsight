// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../domain/learning_activity.dart';
import '../../domain/beyond_coding.dart';
import '../../services/learning_activity_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';

class BeyondCodingPage extends StatefulWidget {
  const BeyondCodingPage({super.key, required this.area});

  final BeyondCodingArea area;

  @override
  State<BeyondCodingPage> createState() => _BeyondCodingPageState();
}

class _BeyondCodingPageState extends State<BeyondCodingPage> {
  late final List<ScenarioQuestion> _questions =
      beyondCodingQuestions[widget.area]!;
  late final List<int?> _answers = List<int?>.filled(_questions.length, null);
  int _questionIndex = 0;
  int? _score;
  bool _revealed = false;
  bool _isSaving = false;
  bool _saved = false;
  String? _saveError;
  DateTime? _activityOccurredAt;
  late final String _activityEventId = LearningActivityService.newEventId(
    LearningActivityType.beyondCoding,
  );

  Future<void> _finish() async {
    _activityOccurredAt ??= DateTime.now();
    final score = scoreBeyondCoding(widget.area, _answers);
    setState(() {
      _score = score;
      _isSaving = true;
      _saveError = null;
      _saved = false;
    });
    await _saveScore(score);
  }

  Future<void> _saveScore(int score) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() {
        _saveError = 'You must be signed in to save this result.';
        _isSaving = false;
      });
      return;
    }
    try {
      await FirebaseFirestore.instance
          .collection('beyondCoding')
          .doc(uid)
          .collection('results')
          .doc(widget.area.id)
          .set(<String, dynamic>{
            'area': widget.area.id,
            'score': score,
            'date': FieldValue.serverTimestamp(),
          });
      await LearningActivityService().recordEvent(
        uid: uid,
        type: LearningActivityType.beyondCoding,
        eventId: _activityEventId,
        occurredAt: _activityOccurredAt,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _saved = true;
      });
    } catch (error, stackTrace) {
      logPageError('Beyond Coding save', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _saveError = 'Unable to save this result. Retry to save it.';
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
    final score = _score;
    if (score != null) {
      return Scaffold(
        appBar: AppBar(title: Text('${widget.area.label} scenario task')),
        body: Center(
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
                            '${widget.area.label} result',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(color: AppColors.onPrimary),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$score/100',
                            style: Theme.of(context).textTheme.displaySmall
                                ?.copyWith(color: AppColors.onPrimary),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LinearProgressIndicator(
                            value: score.clamp(0, 100) / 100,
                            color: score >= 70
                                ? AppColors.pass
                                : AppColors.partial,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'This task has its own badge and does not affect '
                            'coding scores, verification, or job matching.',
                          ),
                          if (_saved && earnsBeyondCodingBadge(score)) ...[
                            const SizedBox(height: 12),
                            Chip(
                              avatar: const Icon(
                                Icons.verified_outlined,
                                color: AppColors.pass,
                                size: 18,
                              ),
                              label: Text(widget.area.label),
                              backgroundColor: AppColors.pass.withValues(
                                alpha: 0.1,
                              ),
                            ),
                          ] else if (_saved) ...[
                            const SizedBox(height: 12),
                            const Text(
                              'A score of 70 or higher earns this area badge.',
                            ),
                          ],
                          if (_saveError != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _saveError!,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: _isSaving
                                  ? null
                                  : () => _saveScore(score),
                              child: const Text('Retry save'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final question = _questions[_questionIndex];
    final answer = _answers[_questionIndex];
    final isCorrect = answer == question.answerIndex;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.area.label} scenario task')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _practiceHero(
            title: widget.area.label,
            subtitle:
                'Question ${_questionIndex + 1} of ${_questions.length} · '
                'Static scenarios with deterministic scoring.',
            progress: (_questionIndex + 1) / _questions.length,
          ),
          SectionCard(
            title: 'Scenario',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.prompt,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                ...question.options.asMap().entries.map(
                  (option) => RadioListTile<int>(
                    value: option.key,
                    groupValue: answer,
                    title: Text(option.value),
                    onChanged: _revealed
                        ? null
                        : (value) {
                            setState(() {
                              _answers[_questionIndex] = value;
                            });
                          },
                  ),
                ),
                if (_revealed) ...[
                  const SizedBox(height: 8),
                  Text(
                    isCorrect ? 'Correct' : 'Not quite',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isCorrect ? AppColors.pass : AppColors.fail,
                    ),
                  ),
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
              onPressed: _isSaving
                  ? null
                  : _revealed
                  ? _questionIndex == _questions.length - 1
                        ? _finish
                        : () => setState(() {
                            _questionIndex++;
                            _revealed = false;
                          })
                  : answer == null
                  ? null
                  : () => setState(() => _revealed = true),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _revealed
                          ? _questionIndex == _questions.length - 1
                                ? 'Finish task'
                                : 'Next question'
                          : 'Check answer',
                    ),
            ),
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
}

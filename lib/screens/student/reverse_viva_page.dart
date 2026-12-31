// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../domain/learning_activity.dart';
import '../../domain/reverse_viva.dart';
import '../../services/learning_activity_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class ReverseVivaPage extends StatefulWidget {
  const ReverseVivaPage({super.key});

  @override
  State<ReverseVivaPage> createState() => _ReverseVivaPageState();
}

class _ReverseVivaPageState extends State<ReverseVivaPage> {
  final _fixController = TextEditingController();
  final _selectedLines = List<int?>.filled(reverseVivaQuestions.length, null);
  final _selectedReasons = List<int?>.filled(reverseVivaQuestions.length, null);
  int _index = 0;
  bool _reviewed = false;
  bool _isSaving = false;
  String? _error;
  ReverseVivaScore? _score;
  DateTime? _activityOccurredAt;
  late final String _activityEventId = LearningActivityService.newEventId(
    LearningActivityType.reverseViva,
  );

  @override
  void dispose() {
    _fixController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _error = 'Sign in to save your Code Reviewer result.');
      return;
    }
    final score = scoreReverseViva(
      selectedLines: _selectedLines.cast<int>(),
      selectedReasons: _selectedReasons.cast<int>(),
    );
    _activityOccurredAt ??= DateTime.now();
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await FirebaseFirestore.instance
          .collection('reverseViva')
          .doc(uid)
          .collection('attempts')
          .add(<String, dynamic>{
            'score': score.score,
            'lineCorrectCount': score.lineCorrectCount,
            'reasonCorrectCount': score.reasonCorrectCount,
            'date': FieldValue.serverTimestamp(),
          });
      await LearningActivityService().recordEvent(
        uid: uid,
        type: LearningActivityType.reverseViva,
        eventId: _activityEventId,
        occurredAt: _activityOccurredAt,
      );
      if (mounted) {
        setState(() => _score = score);
      }
    } catch (error, stackTrace) {
      debugPrint('Reverse Viva save failed: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'Reverse Viva save');
      if (mounted) {
        setState(() {
          _error = 'Unable to save the Code Reviewer result. Please retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final score = _score;
    if (score != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reverse Viva')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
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
                            'Code Reviewer result',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(color: AppColors.onPrimary),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${score.score}/100',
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
                            value: score.score.clamp(0, 100) / 100,
                            color: score.score >= 70
                                ? AppColors.pass
                                : AppColors.partial,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Buggy lines: ${score.lineCorrectCount}/${score.questionCount}',
                          ),
                          Text(
                            'Reasons: ${score.reasonCorrectCount}/${score.questionCount}',
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'This practice result is separate from skill '
                            'verification and job matching.',
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Done'),
                          ),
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

    final question = reverseVivaQuestions[_index];
    final isLast = _index == reverseVivaQuestions.length - 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Reverse Viva · Code Reviewer')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _practiceHero(
            title: question.title,
            subtitle:
                'Snippet ${_index + 1} of ${reverseVivaQuestions.length} · '
                'Find the bug, explain it, and optionally suggest a fix.',
            progress: (_index + 1) / reverseVivaQuestions.length,
          ),
          SectionCard(
            title: 'Choose the buggy line',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (
                  var lineIndex = 0;
                  lineIndex < question.lines.length;
                  lineIndex++
                )
                  RadioListTile<int>(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: lineIndex,
                    groupValue: _selectedLines[_index],
                    title: Text(
                      '${lineIndex + 1}: ${question.lines[lineIndex]}',
                      style: AppTextStyles.code,
                    ),
                    onChanged: _reviewed
                        ? null
                        : (value) => setState(() {
                            _selectedLines[_index] = value;
                          }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Identify the cause',
            child: Column(
              children: [
                for (
                  var reasonIndex = 0;
                  reasonIndex < question.reasons.length;
                  reasonIndex++
                )
                  RadioListTile<int>(
                    contentPadding: EdgeInsets.zero,
                    value: reasonIndex,
                    groupValue: _selectedReasons[_index],
                    title: Text(question.reasons[reasonIndex]),
                    onChanged: _reviewed
                        ? null
                        : (value) => setState(() {
                            _selectedReasons[_index] = value;
                          }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Your possible fix',
            child: TextField(
              controller: _fixController,
              enabled: !_reviewed,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Write a short correction in your own words.',
              ),
            ),
          ),
          if (_reviewed) ...[
            const SizedBox(height: 16),
            SectionCard(
              title: 'Review',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(question.explanation),
                  const SizedBox(height: 8),
                  Text(
                    'Example fix: ${question.fixExample}',
                    style: AppTextStyles.code,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Line: ${_selectedLines[_index] == question.buggyLine ? 'correct' : 'not quite'} · '
                    'Reason: ${_selectedReasons[_index] == question.correctReason ? 'correct' : 'not quite'}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (!_reviewed)
                FilledButton(
                  onPressed:
                      _selectedLines[_index] == null ||
                          _selectedReasons[_index] == null
                      ? null
                      : () => setState(() {
                          _reviewed = true;
                          _error = null;
                        }),
                  child: const Text('Check answer'),
                )
              else if (!isLast)
                FilledButton(
                  onPressed: () => setState(() {
                    _index++;
                    _reviewed = false;
                    _fixController.clear();
                    _error = null;
                  }),
                  child: const Text('Next snippet'),
                )
              else
                FilledButton(
                  onPressed: _isSaving ? null : _finish,
                  child: Text(_isSaving ? 'Saving' : 'Finish practice'),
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
}

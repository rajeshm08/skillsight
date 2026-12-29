// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../domain/beyond_coding.dart';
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

  Future<void> _finish() async {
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
              child: SectionCard(
                title: '${widget.area.label} result',
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Score: $score/100'),
                    const SizedBox(height: 8),
                    const Text(
                      'This task has its own badge and does not affect '
                      'coding scores, verification, or job matching.',
                    ),
                    if (_saved && earnsBeyondCodingBadge(score)) ...[
                      const SizedBox(height: 12),
                      Chip(label: Text(widget.area.label)),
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
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _isSaving ? null : () => _saveScore(score),
                        child: const Text('Retry save'),
                      ),
                    ],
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
          PageHeader(
            title: widget.area.label,
            subtitle:
                'Question ${_questionIndex + 1} of ${_questions.length} · '
                'Static scenarios with deterministic scoring.',
          ),
          LinearProgressIndicator(
            value: (_questionIndex + 1) / _questions.length,
          ),
          const SizedBox(height: 16),
          SectionCard(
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
                  Text(isCorrect ? 'Correct' : 'Not quite'),
                  const SizedBox(height: 4),
                  Text(question.explanation),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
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
        ],
      ),
    );
  }
}

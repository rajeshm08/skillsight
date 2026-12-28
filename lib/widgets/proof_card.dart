// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../domain/proof_card_insights.dart';
import '../models/test_evidence.dart';
import '../screens/shared/replay_screen.dart';
import '../services/ai_service.dart';
import '../theme/app_theme.dart';
import 'page_state.dart';

class ProofCard extends StatefulWidget {
  const ProofCard({
    super.key,
    required this.result,
    this.canGenerateSummary = true,
  });

  final TestEvidence result;
  final bool canGenerateSummary;

  @override
  State<ProofCard> createState() => _ProofCardState();
}

class _ProofCardState extends State<ProofCard> {
  late String _journeySummary;
  bool _isGenerating = false;
  String? _summaryError;

  @override
  void initState() {
    super.initState();
    _journeySummary = widget.result.journeySummary;
    if (widget.canGenerateSummary &&
        _journeySummary.isEmpty &&
        widget.result.attempts.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _generateSummary();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant ProofCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result.documentId != widget.result.documentId ||
        oldWidget.result.journeySummary != widget.result.journeySummary) {
      _journeySummary = widget.result.journeySummary;
    }
  }

  Future<void> _generateSummary() async {
    setState(() {
      _isGenerating = true;
      _summaryError = null;
    });
    try {
      final lines = await AiService().summarizeJourney(
        widget.result.attempts.map((attempt) {
          final data = attempt.toMap();
          data.remove('failedCaseLabels');
          return data;
        }).toList(),
      );
      if (!mounted) {
        return;
      }
      final summary = lines.join('\n');
      await FirebaseFirestore.instance
          .collection('testResults')
          .doc(widget.result.documentId)
          .update(<String, dynamic>{'journeySummary': summary});
      if (!mounted) {
        return;
      }
      setState(() {
        _journeySummary = summary;
      });
    } catch (error, stackTrace) {
      logPageError('Proof Card journey summary', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _summaryError = 'Unable to summarize the journey: $error';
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
    final result = widget.result;
    final insights = buildProofCardInsights(
      result.attempts,
      testCount: result.testCount,
    );
    final totalTime = result.attempts.fold<int>(
      0,
      (total, attempt) => total + attempt.seconds,
    );
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.primary, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Proof Card · ${result.skill}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (result.total != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Score', style: Theme.of(context).textTheme.bodySmall),
                    Text(
                      '${result.total}/100',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: result.total!.clamp(0, 100) / 100,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (result.level != null)
                  Chip(label: Text('Level: ${result.level}')),
                if (result.total != null)
                  Chip(label: Text('Total: ${result.total}/100')),
                Chip(
                  label: Text(
                    result.method == 'practical'
                        ? 'Verified (practical)'
                        : 'Verified (MCQ)',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              result.mcqScore == null
                  ? 'MCQ: not saved'
                  : 'MCQ: ${result.mcqScore}/100',
            ),
            Text(
              result.practicalScore == null
                  ? 'Coding: ${result.codeScore}/100'
                  : 'Practical: ${result.practicalScore}/100',
            ),
            Text(
              result.explainStatus == 'not_scored'
                  ? 'Explanation not scored'
                  : result.explainScore == null
                  ? 'Explanation score unavailable'
                  : 'Explanation: ${result.explainScore}/100',
            ),
            Text('Proctoring: ${_proctoringModeLabel(result.proctoringMode)}'),
            Text('Proctor warnings: ${result.proctorWarnings}'),
            const SizedBox(height: 12),
            Text('Runs: ${result.attempts.length}'),
            Text('Total time: ${totalTime}s'),
            Text('Paste count: ${result.pasteCount} (information only)'),
            if (result.attempts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Attempt dots',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: result.attempts.asMap().entries.map((entry) {
                  final index = entry.key;
                  final attempt = entry.value;
                  final testCount = attempt.testCount ?? result.testCount ?? 0;
                  final color = attempt.passedCount == 0
                      ? AppColors.fail
                      : attempt.passedCount >= testCount
                      ? AppColors.pass
                      : AppColors.partial;
                  return Tooltip(
                    message:
                        '${attempt.passedCount}/$testCount passed · ${attempt.seconds}s',
                    child: Container(
                      width: 68,
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: color.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            testCount > 0 && attempt.passedCount >= testCount
                                ? Icons.check_circle
                                : Icons.circle,
                            size: 14,
                            color: color,
                          ),
                          const SizedBox(width: 4),
                          Text('${index + 1}'),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Explain-Back',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < result.questions.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Q${i + 1}: ${result.questions[i]}\n'
                  'A${i + 1}: ${i < result.answers.length ? result.answers[i] : ""}',
                ),
              ),
            if (result.feedback.isNotEmpty)
              Text('AI feedback: ${result.feedback}'),
            const SizedBox(height: 16),
            Text(
              'Struggle Replay summary',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_journeySummary.isNotEmpty)
              Text(_journeySummary)
            else if (_isGenerating) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text('Waiting for AI...'),
            ] else
              Text(
                'A summary has not been generated yet.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (_summaryError != null) ...[
              const SizedBox(height: 8),
              Text(
                _summaryError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            Text('Insights', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = 0; index < insights.length; index++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: index == insights.length - 1 ? 0 : 8,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Icon(
                              Icons.circle,
                              size: 6,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(insights[index])),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ReplayScreen(result: result),
                      ),
                    );
                  },
                  icon: const Icon(Icons.play_circle_outline),
                  label: const Text('Watch replay'),
                ),
                if (widget.canGenerateSummary && _journeySummary.isEmpty)
                  OutlinedButton(
                    onPressed: _isGenerating ? null : _generateSummary,
                    child: Text(
                      _isGenerating
                          ? 'Generating...'
                          : _summaryError == null
                          ? 'Generate summary'
                          : 'Retry',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _proctoringModeLabel(String mode) => switch (mode) {
    'camera_and_tab' => 'Camera + tab monitoring',
    'tab_only' => 'Tab monitoring only',
    _ => 'Not recorded',
  };
}

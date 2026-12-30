// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../domain/mcq_answer_review.dart';
import '../domain/proof_card_insights.dart';
import '../models/test_evidence.dart';
import '../screens/shared/replay_screen.dart';
import '../services/ai_service.dart';
import '../services/public_proof_service.dart';
import '../theme/app_theme.dart';
import 'page_state.dart';

class ProofCard extends StatefulWidget {
  const ProofCard({
    super.key,
    required this.result,
    this.canGenerateSummary = true,
    this.isHrView = false,
  });

  final TestEvidence result;
  final bool canGenerateSummary;
  final bool isHrView;

  @override
  State<ProofCard> createState() => _ProofCardState();
}

class _ProofCardState extends State<ProofCard> {
  PublicProofService? _publicProofService;
  late String _journeySummary;
  late bool _isOwner;
  bool _isGenerating = false;
  bool _isLoadingShare = false;
  bool _isCreatingShare = false;
  bool _isStoppingShare = false;
  bool _shareLookupFailed = false;
  String? _summaryError;
  String? _shareId;
  String? _shareError;

  String _mcqScoreLabel(TestEvidence result) {
    if (result.mcqScore == null) {
      return 'MCQ: not saved';
    }
    final summary = widget.isHrView
        ? summarizeMcqScore(skill: result.skill, score: result.mcqScore)
        : null;
    return summary == null
        ? 'MCQ: ${result.mcqScore}/100'
        : 'MCQ: ${result.mcqScore}/100 · '
              '${summary.correct} of ${summary.total} correct';
  }

  PublicProofService get _proofService =>
      _publicProofService ??= PublicProofService();

  @override
  void initState() {
    super.initState();
    _journeySummary = widget.result.journeySummary;
    _isOwner = _currentUserOwnsResult;
    if (_isOwner) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadExistingShare();
        }
      });
    }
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
    if (oldWidget.result.documentId != widget.result.documentId ||
        oldWidget.result.uid != widget.result.uid) {
      _shareId = null;
      _shareError = null;
      _shareLookupFailed = false;
      _isOwner = _currentUserOwnsResult;
      if (_isOwner) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _loadExistingShare();
          }
        });
      }
    }
  }

  bool get _currentUserOwnsResult => _currentUid == widget.result.uid;

  String? get _currentUid =>
      Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;

  Future<void> _loadExistingShare() async {
    final ownerUid = widget.result.uid;
    final resultDocumentId = widget.result.documentId;
    setState(() {
      _isLoadingShare = true;
      _shareError = null;
      _shareLookupFailed = false;
    });
    try {
      final proofId = await _proofService.findShareId(
        ownerUid: ownerUid,
        resultDocumentId: resultDocumentId,
      );
      if (!mounted ||
          widget.result.uid != ownerUid ||
          widget.result.documentId != resultDocumentId) {
        return;
      }
      setState(() {
        _shareId = proofId;
      });
    } catch (error, stackTrace) {
      logPageError('Proof Card share lookup', error, stackTrace);
      if (mounted &&
          widget.result.uid == ownerUid &&
          widget.result.documentId == resultDocumentId) {
        setState(() {
          _shareError = 'Unable to check the sharing status. Please retry.';
          _shareLookupFailed = true;
        });
      }
    } finally {
      if (mounted &&
          widget.result.uid == ownerUid &&
          widget.result.documentId == resultDocumentId) {
        setState(() {
          _isLoadingShare = false;
        });
      }
    }
  }

  Future<void> _createShare() async {
    final result = widget.result;
    final ownerUid = _currentUid;
    if (!_isOwner || ownerUid == null || ownerUid != result.uid) {
      return;
    }
    if (result.total == null || result.level == null) {
      setState(() {
        _shareError = 'This Proof Card is missing its score or level.';
      });
      return;
    }

    setState(() {
      _isCreatingShare = true;
      _shareError = null;
    });
    try {
      final proofId = await _proofService.createShare(
        ownerUid: ownerUid,
        resultDocumentId: result.documentId,
        skill: result.skill,
        score: result.total!,
        level: result.level!,
        method: result.method,
        testDate: result.createdAt,
        proctoringMode: result.proctoringMode,
        proctorWarnings: result.proctorWarnings,
        insights: buildProofCardInsights(
          result.attempts,
          testCount: result.testCount,
        ),
      );
      if (mounted && widget.result.documentId == result.documentId) {
        setState(() {
          _shareId = proofId;
        });
      }
    } catch (error, stackTrace) {
      logPageError('Proof Card share create', error, stackTrace);
      if (mounted) {
        setState(() {
          _shareError = error is StateError
              ? error.message.toString()
              : 'Unable to create a share link. Please retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCreatingShare = false;
        });
      }
    }
  }

  Future<void> _stopSharing() async {
    final proofId = _shareId;
    final ownerUid = _currentUid;
    if (proofId == null || ownerUid == null || !_isOwner) {
      return;
    }
    final shouldStop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop sharing this Proof Card?'),
        content: const Text('The public link and QR code will stop working.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Stop sharing'),
          ),
        ],
      ),
    );
    if (shouldStop != true || !mounted) {
      return;
    }

    setState(() {
      _isStoppingShare = true;
      _shareError = null;
    });
    try {
      await _proofService.stopSharing(ownerUid: ownerUid, proofId: proofId);
      if (mounted && _shareId == proofId) {
        setState(() {
          _shareId = null;
        });
      }
    } catch (error, stackTrace) {
      logPageError('Proof Card share delete', error, stackTrace);
      if (mounted) {
        setState(() {
          _shareError = 'Unable to stop sharing. Please retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isStoppingShare = false;
        });
      }
    }
  }

  Future<void> _copyShareLink(String link) async {
    try {
      await Clipboard.setData(ClipboardData(text: link));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Share link copied.')));
      }
    } on PlatformException catch (error, stackTrace) {
      _showCopyError(error, stackTrace);
    } on MissingPluginException catch (error, stackTrace) {
      _showCopyError(error, stackTrace);
    }
  }

  void _showCopyError(Object error, StackTrace stackTrace) {
    logPageError('Copy Proof Card link', error, stackTrace);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to copy the link. Select it to copy instead.'),
        ),
      );
    }
  }

  Widget _shareSection(BuildContext context) {
    final proofId = _shareId;
    final shareUrl = proofId == null
        ? null
        : Uri.base.replace(queryParameters: {'proof': proofId}).toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Share Proof Card',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (_shareError != null) ...[
          Text(
            _shareError!,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
          const SizedBox(height: 8),
        ],
        if (_isLoadingShare && proofId == null)
          const LinearProgressIndicator()
        else if (_shareLookupFailed && proofId == null)
          OutlinedButton(
            onPressed: _loadExistingShare,
            child: const Text('Retry'),
          )
        else if (proofId == null) ...[
          const Text(
            'Anyone with the link can view the shared score and insights.',
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _isCreatingShare ? null : _createShare,
            icon: _isCreatingShare
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.qr_code_2),
            label: Text(
              _isCreatingShare ? 'Creating link...' : 'Share Proof Card',
            ),
          ),
        ] else ...[
          SelectableText(shareUrl!),
          const SizedBox(height: 12),
          Center(
            child: QrImageView(
              data: shareUrl,
              version: QrVersions.auto,
              size: 200,
              semanticsLabel: 'QR code for the public Proof Card',
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _copyShareLink(shareUrl),
                icon: const Icon(Icons.copy),
                label: const Text('Copy link'),
              ),
              TextButton.icon(
                onPressed: _isStoppingShare ? null : _stopSharing,
                icon: const Icon(Icons.link_off),
                label: Text(_isStoppingShare ? 'Stopping...' : 'Stop sharing'),
              ),
            ],
          ),
        ],
      ],
    );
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
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.primary, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Proof Card · ${result.skill}',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: AppColors.text),
            ),
            if (result.total != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.sidebar,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'VERIFIED SCORE',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.sidebarText,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '${result.total}/100',
                      style: Theme.of(context).textTheme.displaySmall
                          ?.copyWith(color: AppColors.onPrimary),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: result.total!.clamp(0, 100) / 100,
                        color: result.total! >= 70
                            ? AppColors.pass
                            : result.total! >= 40
                            ? AppColors.partial
                            : AppColors.fail,
                        backgroundColor: AppColors.activeSidebar,
                      ),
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
            Text(_mcqScoreLabel(result)),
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
            if (result.allTestsPassed == true && result.helpHintsUsed != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  result.helpHintsUsed!.isEmpty
                      ? 'Solved without hints'
                      : 'Used ${result.helpHintsUsed!.length} hints, then solved it',
                ),
              ),
            if (result.attempts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Attempt trail',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: result.attempts.asMap().entries.map((entry) {
                    final index = entry.key;
                    final attempt = entry.value;
                    final testCount =
                        attempt.testCount ?? result.testCount ?? 0;
                    final color = attempt.passedCount == 0
                        ? AppColors.fail
                        : attempt.passedCount >= testCount
                        ? AppColors.pass
                        : AppColors.partial;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Tooltip(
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
                                  testCount > 0 &&
                                          attempt.passedCount >= testCount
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
                        ),
                        if (index < result.attempts.length - 1)
                          Container(
                            width: 20,
                            height: 2,
                            color: color.withValues(alpha: 0.45),
                          ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
            if (result.method == 'mcq') ...[
              if (!widget.isHrView && result.questions.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'MCQ answers',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final (index, answer) in reviewSavedMcqAnswers(
                  skill: result.skill,
                  questions: result.questions,
                  answers: result.answers,
                ).indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Q${index + 1}: ${answer.question}\n'
                      'Your answer: ${answer.answerText}'
                      '${answer.isCorrect == null
                          ? ''
                          : answer.isCorrect!
                          ? ' · Correct'
                          : ' · Wrong'}',
                    ),
                  ),
              ],
            ] else if (result.questions.isNotEmpty ||
                result.feedback.isNotEmpty) ...[
              const SizedBox(height: 16),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                title: const Text('Explanation'),
                children: [
                  for (final (index, question) in result.questions.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Q${index + 1}: $question\n'
                          'Your answer: ${index < result.answers.length ? result.answers[index] : 'No saved answer'}',
                        ),
                      ),
                    ),
                  if (result.feedback.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Feedback: ${result.feedback}'),
                    ),
                ],
              ),
            ],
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
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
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
                borderRadius: BorderRadius.circular(14),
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
            if (_isOwner) ...[
              const SizedBox(height: 16),
              _shareSection(context),
            ],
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

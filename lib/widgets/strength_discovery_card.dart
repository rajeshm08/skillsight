// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../domain/strength_discovery.dart';
import '../theme/app_theme.dart';

class StrengthDiscoveryCard extends StatefulWidget {
  const StrengthDiscoveryCard({super.key, required this.onStartTest});

  final ValueChanged<String> onStartTest;

  @override
  State<StrengthDiscoveryCard> createState() => _StrengthDiscoveryCardState();
}

class _StrengthDiscoveryCardState extends State<StrengthDiscoveryCard> {
  List<StrengthAreaScore>? _scores;

  Future<void> _startPuzzles() async {
    final scores = await showDialog<List<StrengthAreaScore>>(
      context: context,
      builder: (_) => const _StrengthPuzzleDialog(),
    );
    if (scores != null && mounted) {
      setState(() {
        _scores = scores;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scores = _scores;
    return Card(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      shadowColor: const Color(0x12000000),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Discover My Strength',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            const Chip(label: Text('Suggestion, not a certificate')),
            const SizedBox(height: 8),
            if (scores == null) ...[
              const Text(
                'Try 12 short puzzles across Logic, Design, Data, Communication, and Building. Your results are scored on this device.',
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                key: const ValueKey('start-strength-discovery'),
                onPressed: _startPuzzles,
                child: const Text('Try the puzzles'),
              ),
            ] else ...[
              const Text('Your top areas and why:'),
              const SizedBox(height: 8),
              ...scores
                  .take(2)
                  .map(
                    (score) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${score.area.label} · ${score.correct}/${score.total} correct',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(score.area.reason),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            key: ValueKey('starter-test-${score.area.label}'),
                            onPressed: () =>
                                widget.onStartTest(score.area.starterSkill),
                            child: Text(
                              'Try ${score.area.starterSkill} starter test',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              TextButton(
                onPressed: _startPuzzles,
                child: const Text('Try the puzzles again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StrengthPuzzleDialog extends StatefulWidget {
  const _StrengthPuzzleDialog();

  @override
  State<_StrengthPuzzleDialog> createState() => _StrengthPuzzleDialogState();
}

class _StrengthPuzzleDialogState extends State<_StrengthPuzzleDialog> {
  final List<int?> _answers = List<int?>.filled(strengthPuzzles.length, null);
  int _index = 0;

  void _continue() {
    if (_answers[_index] == null) {
      return;
    }
    if (_index == strengthPuzzles.length - 1) {
      Navigator.of(context).pop(scoreStrengthPuzzles(_answers));
    } else {
      setState(() {
        _index++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final puzzle = strengthPuzzles[_index];
    return AlertDialog(
      title: Text(
        'Puzzle ${_index + 1} of ${strengthPuzzles.length} · ${puzzle.area.label}',
      ),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(
              value: (_index + 1) / strengthPuzzles.length,
            ),
            const SizedBox(height: 16),
            Text(puzzle.prompt),
            const SizedBox(height: 12),
            ...puzzle.options.asMap().entries.map(
              (entry) => ListTile(
                key: ValueKey('strength-answer-$_index-${entry.key}'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _answers[_index] == entry.key
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                title: Text(entry.value),
                onTap: () {
                  setState(() {
                    _answers[_index] = entry.key;
                  });
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _index == 0
              ? null
              : () {
                  setState(() {
                    _index--;
                  });
                },
          child: const Text('Back'),
        ),
        FilledButton(
          onPressed: _answers[_index] == null ? null : _continue,
          child: Text(
            _index == strengthPuzzles.length - 1 ? 'See suggestions' : 'Next',
          ),
        ),
      ],
    );
  }
}

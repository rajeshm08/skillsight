// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/test_evidence.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class ReplayScreen extends StatefulWidget {
  const ReplayScreen({super.key, required this.result});

  final TestEvidence result;

  @override
  State<ReplayScreen> createState() => _ReplayScreenState();
}

class _ReplayScreenState extends State<ReplayScreen> {
  int _index = 0;
  bool _playing = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setIndex(int index) {
    final count = widget.result.attempts.length;
    if (count == 0) {
      return;
    }
    setState(() {
      _index = index.clamp(0, count - 1);
    });
  }

  void _togglePlay() {
    if (widget.result.attempts.length < 2) {
      return;
    }
    if (_playing) {
      _timer?.cancel();
      setState(() {
        _playing = false;
      });
      return;
    }

    setState(() {
      _playing = true;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (!mounted) {
        return;
      }
      if (_index >= widget.result.attempts.length - 1) {
        _timer?.cancel();
        setState(() {
          _playing = false;
        });
        return;
      }
      _setIndex(_index + 1);
    });
  }

  String _labelForIndex(int index) {
    final attempts = widget.result.attempts;
    if (index == 0) {
      return 'First run';
    }
    final maxPassed = attempts
        .map((attempt) => attempt.passedCount)
        .reduce((a, b) => a > b ? a : b);
    if (widget.result.codeScore == 100 &&
        attempts[index].passedCount == maxPassed) {
      return 'Solved';
    }
    if (index >= 2 &&
        attempts[index].passedCount == attempts[index - 1].passedCount &&
        attempts[index - 1].passedCount == attempts[index - 2].passedCount) {
      return 'Stuck';
    }

    var largestIncrease = -1;
    var breakthroughIndex = -1;
    for (var i = 1; i < attempts.length; i++) {
      final increase = attempts[i].passedCount - attempts[i - 1].passedCount;
      if (increase > largestIncrease) {
        largestIncrease = increase;
        breakthroughIndex = i;
      }
    }
    if (index == breakthroughIndex && largestIncrease > 0) {
      return 'Breakthrough';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final attempts = widget.result.attempts;
    if (attempts.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Struggle Replay')),
        body: const Center(child: Text('No code attempts were saved.')),
      );
    }

    final attempt = attempts[_index];
    final previousAttempt = attempts
        .take(_index)
        .where((previous) => previous.taskId == attempt.taskId)
        .lastOrNull;
    final previousLines = previousAttempt == null
        ? <String>[]
        : previousAttempt.code.split('\n');
    final currentLines = attempt.code.split('\n');
    final changedLines = _changedLineIndexes(previousLines, currentLines);
    final testCount = attempt.testCount ?? widget.result.testCount;

    return Scaffold(
      appBar: AppBar(title: const Text('Struggle Replay')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _replayHero(
            title: 'Struggle Replay',
            subtitle: 'Attempt ${_index + 1} of ${attempts.length}',
            progress: (_index + 1) / attempts.length,
          ),
          Wrap(
            spacing: 8,
            children: [
              if (attempt.taskId.isNotEmpty)
                Chip(
                  label: Text('Task: ${attempt.taskId.replaceAll('-', ' ')}'),
                ),
              Chip(label: Text('${attempt.seconds}s')),
              Chip(
                label: Text(
                  testCount == null
                      ? '${attempt.passedCount} passed'
                      : '${attempt.passedCount}/$testCount passed',
                ),
              ),
              if (_labelForIndex(_index).isNotEmpty)
                Chip(label: Text(_labelForIndex(_index))),
            ],
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Code at this attempt',
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var line = 0; line < currentLines.length; line++)
                  Container(
                    width: double.infinity,
                    color: changedLines.contains(line)
                        ? AppColors.primary.withValues(alpha: 0.1)
                        : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    child: Text(
                      '${line + 1}  ${currentLines[line]}',
                      style: AppTextStyles.code,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            attempt.errorText.isEmpty
                ? 'No error reported.'
                : attempt.errorText,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: attempt.errorText.isEmpty
                  ? AppColors.pass
                  : AppColors.fail,
            ),
          ),
          if (attempt.changeNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('What I changed: ${attempt.changeNote}'),
          ],
          const SizedBox(height: 24),
          Slider(
            value: _index.toDouble(),
            min: 0,
            max: (attempts.length - 1).toDouble(),
            divisions: attempts.length > 1 ? attempts.length - 1 : null,
            label: 'Attempt ${_index + 1}',
            onChanged: (value) => _setIndex(value.round()),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous',
                onPressed: _index == 0 ? null : () => _setIndex(_index - 1),
                icon: const Icon(Icons.skip_previous),
              ),
              IconButton(
                tooltip: _playing ? 'Pause' : 'Play',
                onPressed: attempts.length < 2 ? null : _togglePlay,
                icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
              ),
              IconButton(
                tooltip: 'Next',
                onPressed: _index == attempts.length - 1
                    ? null
                    : () => _setIndex(_index + 1),
                icon: const Icon(Icons.skip_next),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Timeline', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: attempts.asMap().entries.map((entry) {
              final passed = entry.value.passedCount;
              final attemptTestCount =
                  entry.value.testCount ?? widget.result.testCount ?? 0;
              final color = passed == 0
                  ? AppColors.fail
                  : passed >= attemptTestCount
                  ? AppColors.pass
                  : AppColors.partial;
              return Tooltip(
                message:
                    'Attempt ${entry.key + 1}: $passed/$attemptTestCount passed',
                child: InkWell(
                  onTap: () => _setIndex(entry.key),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: _index == entry.key
                          ? Border.all(
                              color: Theme.of(context).colorScheme.onSurface,
                              width: 3,
                            )
                          : null,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Set<int> _changedLineIndexes(List<String> previous, List<String> current) {
    final changed = <int>{};
    for (var i = 0; i < current.length; i++) {
      if (i >= previous.length || current[i] != previous[i]) {
        changed.add(i);
      }
    }
    return changed;
  }

  Widget _replayHero({
    required String title,
    required String subtitle,
    required double progress,
  }) {
    return Container(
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

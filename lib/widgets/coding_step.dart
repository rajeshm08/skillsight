// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../services/code_runner.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';

class CodingStep extends StatelessWidget {
  const CodingStep({
    super.key,
    required this.controller,
    required this.problem,
    required this.results,
    required this.hasRun,
    required this.isRunning,
    required this.pasteCount,
    required this.error,
    required this.onRun,
    required this.onContinue,
    required this.onPaste,
    required this.hints,
    required this.hintsUsed,
    required this.onHint,
  });

  final TextEditingController controller;
  final String problem;
  final List<CodeCaseResult> results;
  final bool hasRun;
  final bool isRunning;
  final int pasteCount;
  final String? error;
  final VoidCallback onRun;
  final VoidCallback onContinue;
  final VoidCallback onPaste;
  final List<String> hints;
  final int hintsUsed;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final problemCard = SectionCard(title: 'Problem', child: Text(problem));
        final editor = _editor(context);
        if (constraints.maxWidth >= 900) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 320, child: problemCard),
                const SizedBox(width: 16),
                Expanded(child: editor),
              ],
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const PageHeader(
              title: 'Coding problem',
              subtitle: 'Write, run, and review your solution.',
            ),
            problemCard,
            const SizedBox(height: 16),
            SizedBox(height: 680, child: editor),
          ],
        );
      },
    );
  }

  Widget _editor(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        SectionCard(
          title: 'Code editor',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: controller,
                minLines: 12,
                maxLines: 24,
                autocorrect: false,
                enableSuggestions: false,
                style: AppTextStyles.code,
                decoration: const InputDecoration(labelText: 'JavaScript code'),
                contextMenuBuilder: (context, editableTextState) {
                  final items = editableTextState.contextMenuButtonItems.map((
                    item,
                  ) {
                    if (item.kind != ContextMenuButtonKind.paste) {
                      return item;
                    }
                    return item.copyWith(
                      onPressed: () {
                        onPaste();
                        item.onPressed?.call();
                      },
                    );
                  }).toList();
                  return AdaptiveTextSelectionToolbar.buttonItems(
                    buttonItems: items,
                    anchors: editableTextState.contextMenuAnchors,
                  );
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: isRunning ? null : onRun,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Run'),
                  ),
                  OutlinedButton.icon(
                    onPressed: hintsUsed >= hints.length ? null : onHint,
                    icon: const Icon(Icons.lightbulb_outline),
                    label: Text('Hint ($hintsUsed/${hints.length})'),
                  ),
                  Text('Paste events: $pasteCount (information only)'),
                ],
              ),
              if (isRunning) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(
                  error!,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.fail),
                ),
              ],
              if (results.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Test results',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                ...results.asMap().entries.map(
                  (entry) => Card(
                    child: ListTile(
                      leading: Icon(
                        entry.value.passed
                            ? Icons.check_circle
                            : Icons.cancel_outlined,
                        color: entry.value.passed
                            ? AppColors.pass
                            : AppColors.fail,
                      ),
                      title: Text('Case ${entry.key + 1}'),
                      subtitle: Text(
                        entry.value.error.isNotEmpty
                            ? entry.value.error
                            : 'Expected ${entry.value.expected}, '
                                  'actual ${entry.value.actual}',
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: hasRun && !isRunning ? onContinue : null,
                child: const Text('Continue to explain-back'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

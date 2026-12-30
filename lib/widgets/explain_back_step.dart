// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_widgets.dart';

class ExplainBackStep extends StatelessWidget {
  const ExplainBackStep({
    super.key,
    required this.questions,
    required this.answerControllers,
    required this.isLoading,
    required this.isSubmitting,
    required this.error,
    required this.onRetry,
    required this.canContinueWithoutAi,
    required this.usingStaticQuestions,
    required this.onContinueWithoutAi,
    required this.onFinish,
    required this.onAnswerChanged,
  });

  final List<String> questions;
  final List<TextEditingController> answerControllers;
  final bool isLoading;
  final bool isSubmitting;
  final String? error;
  final VoidCallback onRetry;
  final bool canContinueWithoutAi;
  final bool usingStaticQuestions;
  final VoidCallback onContinueWithoutAi;
  final VoidCallback onFinish;
  final VoidCallback onAnswerChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.sidebar,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Explain-Back',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(color: AppColors.onPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                'Explain your code in Tamil, English or Tanglish. Language and grammar do not affect your score.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.sidebarText),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (usingStaticQuestions)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'AI scoring was skipped. Your answers will be saved but not scored.',
            ),
          ),
        if (isLoading)
          const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Waiting for AI...'),
              ],
            ),
          )
        else if (questions.length != 2)
          SectionCard(
            child: Column(
              children: [
                Text(error ?? 'Questions are unavailable.'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      onPressed: onRetry,
                      child: const Text('Retry'),
                    ),
                    if (canContinueWithoutAi)
                      OutlinedButton(
                        onPressed: onContinueWithoutAi,
                        child: const Text('Continue without AI scoring'),
                      ),
                  ],
                ),
              ],
            ),
          )
        else
          ...questions.asMap().entries.map(
            (entry) => SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.key + 1}. ${entry.value}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: answerControllers[entry.key],
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(labelText: 'Your answer'),
                    onChanged: (_) => onAnswerChanged(),
                  ),
                ],
              ),
            ),
          ),
        if (error != null && questions.length == 2)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              error!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.fail),
            ),
          ),
        const SizedBox(height: 16),
        if (questions.length == 2)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: isSubmitting ? null : onFinish,
                child: isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(error == null ? 'Finish' : 'Retry'),
              ),
              if (canContinueWithoutAi)
                OutlinedButton(
                  onPressed: isSubmitting ? null : onContinueWithoutAi,
                  child: const Text('Continue without AI scoring'),
                ),
            ],
          ),
      ],
    );
  }
}

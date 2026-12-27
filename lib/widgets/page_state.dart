// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app_widgets.dart';

void logPageError(String page, Object error, [StackTrace? stackTrace]) {
  if (error is FirebaseException) {
    debugPrint(
      'SkillSight Firebase error [$page]: '
      'plugin=${error.plugin}, code=${error.code}, message=${error.message}',
    );
  } else {
    debugPrint('SkillSight error [$page]: $error');
  }
  if (stackTrace != null) {
    debugPrintStack(stackTrace: stackTrace, label: 'SkillSight stack');
  }
}

class PageLoading extends StatelessWidget {
  const PageLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const LoadingSkeleton();
  }
}

class PageEmpty extends StatelessWidget {
  const PageEmpty({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return EmptyState(message: message);
  }
}

class PageError extends StatelessWidget {
  const PageError({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ErrorState(message: message, onRetry: onRetry);
  }
}

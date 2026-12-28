import '../models/test_evidence.dart';

const _errorTypes = <(String, String)>[
  ('indentationerror', 'indentation error'),
  ('zerodivisionerror', 'zero-division error'),
  ('referenceerror', 'reference error'),
  ('assertionerror', 'assertion error'),
  ('operationalerror', 'operational error'),
  ('syntaxerror', 'syntax error'),
  ('typeerror', 'type error'),
  ('nameerror', 'name error'),
  ('valueerror', 'value error'),
  ('keyerror', 'key error'),
  ('indexerror', 'index error'),
  ('rangeerror', 'range error'),
  ('importerror', 'import error'),
];

List<String> buildProofCardInsights(
  List<CodeAttempt> attempts, {
  int? testCount,
}) {
  if (attempts.isEmpty) {
    return const ['Not enough saved runs for insights yet.'];
  }

  final latestByTask = <String, CodeAttempt>{};
  final passedProgress = <int>[];
  for (final attempt in attempts) {
    latestByTask[attempt.taskId] = attempt;
    passedProgress.add(
      latestByTask.values.fold<int>(
        0,
        (total, latest) => total + latest.passedCount,
      ),
    );
  }

  final totalTests = _totalTestCount(latestByTask, testCount);
  final passed = passedProgress.last;
  final solved = totalTests != null && totalTests > 0 && passed >= totalTests;
  final totalSeconds = attempts.fold<int>(
    0,
    (total, attempt) => total + _nonNegativeSeconds(attempt),
  );
  final attemptLabel =
      '${attempts.length} '
      '${attempts.length == 1 ? 'attempt' : 'attempts'}';
  final outcome = solved
      ? 'Solved in $attemptLabel, ${_minutes(totalSeconds)}.'
      : totalTests == null || totalTests <= 0
      ? 'Reached $passed tests after $attemptLabel.'
      : 'Reached $passed/$totalTests tests after $attemptLabel.';

  if (attempts.length == 1) {
    return [outcome, 'More insights need at least two runs.'];
  }

  final insights = <String>[outcome];
  final fixedError = _fixedErrorInsight(attempts);
  if (fixedError != null) {
    insights.add(fixedError);
  }
  insights.add(_stuckInsight(attempts, passedProgress));
  insights.add(
    _nextToImprove(
      attempts,
      latestByTask,
      passed: passed,
      totalTests: totalTests,
      solved: solved,
    ),
  );
  return insights.take(4).toList(growable: false);
}

int? _totalTestCount(
  Map<String, CodeAttempt> latestByTask,
  int? fallbackTestCount,
) {
  if (latestByTask.isEmpty) {
    return fallbackTestCount;
  }
  final latest = latestByTask.values.toList();
  if (latest.every((attempt) => attempt.testCount != null)) {
    final total = latest.fold<int>(
      0,
      (count, attempt) => count + attempt.testCount!,
    );
    if (total > 0) {
      return total;
    }
  }
  if (latest.length == 1) {
    return latest.single.testCount ?? fallbackTestCount;
  }
  return fallbackTestCount;
}

String? _fixedErrorInsight(List<CodeAttempt> attempts) {
  for (var index = 0; index < attempts.length; index++) {
    final current = attempts[index];
    final errorText = current.errorText.toLowerCase();
    final errorType = _errorTypes.where((type) => errorText.contains(type.$1));
    if (errorType.isEmpty) {
      continue;
    }

    for (
      var laterIndex = index + 1;
      laterIndex < attempts.length;
      laterIndex++
    ) {
      final later = attempts[laterIndex];
      if (later.taskId != current.taskId) {
        continue;
      }
      if (!later.errorText.toLowerCase().contains(errorType.first.$1)) {
        final run = laterIndex == index + 1 ? 'the next run' : 'a later run';
        return 'Errors: Fixed a ${errorType.first.$2} in $run.';
      }
    }
  }
  return null;
}

String _stuckInsight(List<CodeAttempt> attempts, List<int> passedProgress) {
  var currentStart = -1;
  var bestStart = -1;
  var bestEnd = -1;

  for (var index = 1; index < passedProgress.length; index++) {
    if (passedProgress[index] <= passedProgress[index - 1]) {
      if (currentStart == -1) {
        currentStart = index - 1;
      }
      final currentLength = index - currentStart;
      final bestLength = bestStart == -1 ? 0 : bestEnd - bestStart;
      if (currentLength > bestLength) {
        bestStart = currentStart;
        bestEnd = index;
      }
    } else {
      currentStart = -1;
    }
  }

  if (bestStart == -1) {
    return 'Where stuck: every run increased passed tests.';
  }

  final seconds = attempts
      .skip(bestStart + 1)
      .take(bestEnd - bestStart)
      .fold<int>(0, (total, attempt) => total + _nonNegativeSeconds(attempt));
  final runs = bestEnd - bestStart;
  return 'Where stuck: no increase for $runs runs, ${_duration(seconds)}.';
}

String _nextToImprove(
  List<CodeAttempt> attempts,
  Map<String, CodeAttempt> latestByTask, {
  required int passed,
  required int? totalTests,
  required bool solved,
}) {
  final longestCase = _longestOutstandingCase(attempts, latestByTask);
  if (longestCase != null) {
    return 'Next to improve: $longestCase (longest outstanding case).';
  }
  if (solved) {
    return 'Next to improve: no saved tests remain failing.';
  }

  final currentError = latestByTask.values
      .where((attempt) => attempt.errorText.isNotEmpty)
      .lastOrNull;
  final currentErrorType = currentError == null
      ? null
      : _errorTypeLabel(currentError.errorText);
  if (currentErrorType != null) {
    return 'Next to improve: resolve the current $currentErrorType.';
  }
  if (totalTests == null || totalTests <= 0) {
    return 'Next to improve: get more saved tests passing.';
  }
  return 'Next to improve: pass more tests (${passed.clamp(0, totalTests)}/$totalTests).';
}

String? _longestOutstandingCase(
  List<CodeAttempt> attempts,
  Map<String, CodeAttempt> latestByTask,
) {
  final failedSeconds = <(String, String), int>{};
  for (final attempt in attempts) {
    for (final label in attempt.failedCaseLabels.toSet()) {
      final trimmedLabel = label.trim();
      if (trimmedLabel.isEmpty) {
        continue;
      }
      final key = (attempt.taskId, trimmedLabel);
      failedSeconds[key] =
          (failedSeconds[key] ?? 0) + _nonNegativeSeconds(attempt);
    }
  }

  (String, String)? longestKey;
  var longestSeconds = -1;
  for (final entry in latestByTask.entries) {
    for (final label in entry.value.failedCaseLabels.toSet()) {
      final trimmedLabel = label.trim();
      if (trimmedLabel.isEmpty) {
        continue;
      }
      final key = (entry.key, trimmedLabel);
      final seconds = failedSeconds[key] ?? 0;
      if (seconds > longestSeconds) {
        longestKey = key;
        longestSeconds = seconds;
      }
    }
  }
  return longestKey?.$2;
}

String? _errorTypeLabel(String errorText) {
  final normalized = errorText.toLowerCase();
  for (final type in _errorTypes) {
    if (normalized.contains(type.$1)) {
      return type.$2;
    }
  }
  return null;
}

int _nonNegativeSeconds(CodeAttempt attempt) =>
    attempt.seconds < 0 ? 0 : attempt.seconds;

String _minutes(int seconds) => '${(seconds + 59) ~/ 60} min';

String _duration(int seconds) =>
    seconds < 60 ? '${seconds}s' : _minutes(seconds);

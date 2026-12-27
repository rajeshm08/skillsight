import 'dart:async';

import 'package:flutter/foundation.dart';

class ProctoringWarningCounter {
  ProctoringWarningCounter({
    this.cameraViolationDuration = const Duration(seconds: 2),
    this.warningCooldown = const Duration(seconds: 5),
  });

  final Duration cameraViolationDuration;
  final Duration warningCooldown;
  DateTime? _lastWarningAt;
  DateTime? _cameraViolationStartedAt;
  String? _cameraViolationReason;
  bool _cameraViolationCounted = false;
  int warningCount = 0;

  int? recordTabViolation({DateTime? at}) {
    return _recordWarning(at ?? DateTime.now());
  }

  int? updateCameraViolation(String? reason, {DateTime? at}) {
    final now = at ?? DateTime.now();
    if (reason == null || reason.isEmpty) {
      _cameraViolationStartedAt = null;
      _cameraViolationReason = null;
      _cameraViolationCounted = false;
      return null;
    }

    if (_cameraViolationReason != reason) {
      _cameraViolationReason = reason;
      _cameraViolationStartedAt = now;
      _cameraViolationCounted = false;
      return null;
    }

    if (_cameraViolationCounted ||
        now.difference(_cameraViolationStartedAt!) < cameraViolationDuration) {
      return null;
    }

    final warning = _recordWarning(now);
    if (warning != null) {
      _cameraViolationCounted = true;
    }
    return warning;
  }

  void reset() {
    warningCount = 0;
    _lastWarningAt = null;
    _cameraViolationStartedAt = null;
    _cameraViolationReason = null;
    _cameraViolationCounted = false;
  }

  int? _recordWarning(DateTime now) {
    final lastWarning = _lastWarningAt;
    if (lastWarning != null && now.difference(lastWarning) < warningCooldown) {
      return null;
    }
    _lastWarningAt = now;
    warningCount++;
    return warningCount;
  }
}

enum ProctoringMode {
  notRecorded,
  cameraAndTab,
  tabOnly;

  String get storageValue => switch (this) {
    ProctoringMode.notRecorded => 'not_recorded',
    ProctoringMode.cameraAndTab => 'camera_and_tab',
    ProctoringMode.tabOnly => 'tab_only',
  };
}

class ProctoringSession extends ChangeNotifier {
  ProctoringSession({this.onFinish, this.onRetake});

  final ProctoringWarningCounter _warningCounter = ProctoringWarningCounter();
  Completer<void>? _modelRecovery;
  final Future<void> Function()? onFinish;
  final VoidCallback? onRetake;
  ProctoringMode mode = ProctoringMode.notRecorded;
  bool isFinished = false;
  bool isEnded = false;

  int get warningCount => _warningCounter.warningCount;

  int? recordTabViolation() {
    if (isFinished || isEnded) {
      return null;
    }
    final warning = _warningCounter.recordTabViolation();
    if (warning != null) {
      notifyListeners();
    }
    return warning;
  }

  int? updateCameraViolation(String? reason) {
    if (isFinished || isEnded) {
      return null;
    }
    final warning = _warningCounter.updateCameraViolation(reason);
    if (warning != null) {
      notifyListeners();
    }
    return warning;
  }

  void resumeWithMode(ProctoringMode value) {
    mode = value;
    final recovery = _modelRecovery;
    _modelRecovery = null;
    if (recovery != null && !recovery.isCompleted) {
      recovery.complete();
    }
    notifyListeners();
  }

  void pauseForModelFailure() {
    if (!isFinished && !isEnded) {
      _modelRecovery ??= Completer<void>();
    }
  }

  Future<void> finish() async {
    if (isFinished || isEnded) {
      return;
    }
    final recovery = _modelRecovery;
    if (recovery != null) {
      await recovery.future;
      if (isFinished || isEnded) {
        return;
      }
    }
    isFinished = true;
    notifyListeners();
    await onFinish?.call();
  }

  Future<void> end() async {
    if (isEnded) {
      return;
    }
    isEnded = true;
    final recovery = _modelRecovery;
    _modelRecovery = null;
    if (recovery != null && !recovery.isCompleted) {
      recovery.complete();
    }
    notifyListeners();
    await onFinish?.call();
  }

  void requestRetake() {
    onRetake?.call();
  }

  void prepareRetake() {
    _warningCounter.reset();
    _modelRecovery = null;
    mode = ProctoringMode.notRecorded;
    isFinished = false;
    isEnded = false;
    notifyListeners();
  }
}

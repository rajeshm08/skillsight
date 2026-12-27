import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/proctoring_logic.dart';

void main() {
  group('ProctoringWarningCounter', () {
    final startedAt = DateTime.utc(2030, 1, 1);

    test('requires two seconds and shares the five-second cooldown', () {
      final counter = ProctoringWarningCounter();

      expect(counter.recordTabViolation(at: startedAt), 1);
      expect(
        counter.updateCameraViolation(
          'No face is visible.',
          at: startedAt.add(const Duration(seconds: 1)),
        ),
        isNull,
      );
      expect(
        counter.updateCameraViolation(
          'No face is visible.',
          at: startedAt.add(const Duration(seconds: 3)),
        ),
        isNull,
      );
      expect(
        counter.updateCameraViolation(
          'No face is visible.',
          at: startedAt.add(const Duration(seconds: 5)),
        ),
        2,
      );
      expect(
        counter.updateCameraViolation(
          'No face is visible.',
          at: startedAt.add(const Duration(seconds: 7)),
        ),
        isNull,
      );
      expect(
        counter.recordTabViolation(
          at: startedAt.add(const Duration(seconds: 9)),
        ),
        isNull,
      );
      expect(
        counter.recordTabViolation(
          at: startedAt.add(const Duration(seconds: 10)),
        ),
        3,
      );
    });

    test('a cleared camera violation can count again after the cooldown', () {
      final counter = ProctoringWarningCounter();
      expect(
        counter.updateCameraViolation(
          'A cell phone is visible.',
          at: startedAt,
        ),
        isNull,
      );
      expect(
        counter.updateCameraViolation(
          'A cell phone is visible.',
          at: startedAt.add(const Duration(milliseconds: 1999)),
        ),
        isNull,
      );
      expect(
        counter.updateCameraViolation(
          'A cell phone is visible.',
          at: startedAt.add(const Duration(seconds: 2)),
        ),
        1,
      );
      counter.updateCameraViolation(
        null,
        at: startedAt.add(const Duration(seconds: 3)),
      );
      expect(
        counter.updateCameraViolation(
          'More than one person is visible.',
          at: startedAt.add(const Duration(seconds: 3)),
        ),
        isNull,
      );
      expect(
        counter.updateCameraViolation(
          'More than one person is visible.',
          at: startedAt.add(const Duration(seconds: 5)),
        ),
        null,
      );
      expect(
        counter.updateCameraViolation(
          'More than one person is visible.',
          at: startedAt.add(const Duration(seconds: 7)),
        ),
        2,
      );
    });
  });

  test('an ended proctoring session ignores warnings until retaken', () async {
    final session = ProctoringSession();

    expect(session.recordTabViolation(), 1);
    await session.end();
    expect(session.isEnded, isTrue);
    expect(session.recordTabViolation(), isNull);

    session.prepareRetake();
    expect(session.isEnded, isFalse);
    expect(session.warningCount, 0);
    expect(session.mode, ProctoringMode.notRecorded);
  });

  test('model failure pauses finish until recovery or abort', () async {
    var stopCount = 0;
    final pausedSession = ProctoringSession(
      onFinish: () async {
        stopCount++;
      },
    );
    pausedSession.pauseForModelFailure();
    final finishFuture = pausedSession.finish();
    await Future<void>.delayed(Duration.zero);
    expect(pausedSession.isFinished, isFalse);

    await pausedSession.end();
    await finishFuture;
    expect(pausedSession.isEnded, isTrue);
    expect(pausedSession.isFinished, isFalse);
    expect(stopCount, 1);

    final recoveredSession = ProctoringSession();
    recoveredSession.pauseForModelFailure();
    final recoveredFinish = recoveredSession.finish();
    recoveredSession.resumeWithMode(ProctoringMode.tabOnly);
    await recoveredFinish;
    expect(recoveredSession.isFinished, isTrue);
    expect(recoveredSession.mode, ProctoringMode.tabOnly);
  });
}

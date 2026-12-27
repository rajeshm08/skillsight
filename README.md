# skillsight

A new Flutter project.

## Practical skill checks

HTML & CSS tasks run in a scripts-disabled sandboxed preview. SQL tasks use
sql.js 1.17.0 in a Web Worker, and Python tasks use Pyodide 0.29.3 in a Web
Worker. For these three skills, the final score combines the MCQ and practical
scores equally; existing MCQ-only results remain readable.

The Skill Tests page also offers a separate optional JavaScript bug-fix task.
It has its own replay and does not change the scored JavaScript test result.

## Proctored skill tests

All scored skill tests require consent and browser camera permission. Face and
object checks use the pinned MediaPipe Tasks Vision 0.10.21 browser package;
video is processed locally and is never recorded or uploaded. Camera violations
must persist for two seconds, with a shared five-second warning cooldown.
Students receive two reasoned warnings; a third ends the test without saving a
score. If the detection models cannot load, students can retry or continue with
tab monitoring only. The selected mode and warning count are stored with the
test result and displayed on its Proof Card.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

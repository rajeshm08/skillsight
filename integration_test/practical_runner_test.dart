// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:skillsight/data/practical_tasks.dart';
import 'package:skillsight/data/seed.dart';
import 'package:skillsight/screens/student/practical_skill_test_page.dart';
import 'package:skillsight/services/practical_runner.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('practical bug-fix tasks fail first and pass after fixes', (
    tester,
  ) async {
    for (final entry in practicalTaskSets.entries) {
      for (var index = 0; index < entry.value.length; index++) {
        final task = entry.value[index];
        final broken = await const PracticalRunner().run(
          task,
          code: task.starterCode,
          css: task.starterCss,
        );
        expect(
          broken.passedCount,
          lessThan(broken.checks.length),
          reason: '${entry.key}/${task.id} starter code should have a bug.',
        );
        final result = await const PracticalRunner().run(
          task,
          code: _solutionFor(task.kind, index),
          css: _cssFor(task.kind, index),
        );
        expect(
          result.passedCount,
          result.checks.length,
          reason:
              '${entry.key}/${task.id}: ${result.checks.map((check) => '${check.label}: ${check.actual} ${check.error}').join('; ')}',
        );
      }
    }

    final javascriptBroken = await const PracticalRunner().run(
      javascriptBugFixTask,
      code: javascriptBugFixTask.starterCode,
      css: '',
    );
    expect(javascriptBroken.passedCount, lessThan(3));
    final javascriptFixed = await const PracticalRunner().run(
      javascriptBugFixTask,
      code: _solutionFor(PracticalTaskKind.javascript, 0),
      css: '',
    );
    expect(javascriptFixed.passedCount, javascriptFixed.checks.length);
  });

  testWidgets('Python task switching keeps each submitted solution', (
    tester,
  ) async {
    final pythonTest = mcqSkillTests.singleWhere(
      (test) => test.skill == 'Python',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PracticalSkillTestPage(
          test: pythonTest,
          mcqScore: 100,
          mcqAnswers: List<String>.filled(pythonTest.questions.length, '0'),
        ),
      ),
    );

    for (var index = 0; index < 2; index++) {
      if (index == 1) {
        await tester.ensureVisible(
          find.byKey(const ValueKey('practical-next')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('practical-next')));
        await tester.pumpAndSettle();
      }
      final code = _solutionFor(PracticalTaskKind.python, index);
      final field = find.byKey(ValueKey('practical-code-$index'));
      await tester.enterText(field, code);
      expect(tester.widget<TextField>(field).controller!.text, code);
      await tester.enterText(
        find.byKey(ValueKey('practical-change-note-$index')),
        'I identified the failing case and corrected the task logic.',
      );
      await tester.tap(find.byKey(const ValueKey('practical-run')));
      await _pumpUntilText(tester, 'Checks: 3/3 passed');
    }
  });
}

Future<void> _pumpUntilText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  final deadline = DateTime.now().add(const Duration(seconds: 120));
  while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(
    finder,
    findsOneWidget,
    reason:
        'Missing "$text". Visible text: ${tester.allWidgets.whereType<Text>().map((widget) => widget.data).whereType<String>().toList()}',
  );
}

String _solutionFor(PracticalTaskKind kind, int index) {
  return switch (kind) {
    PracticalTaskKind.htmlCss =>
      index == 0
          ? '''
<main>
  <h1>Student profile</h1>
  <article class="profile-card"><button>View profile</button></article>
</main>
'''
          : '''
<section class="filters">
  <label for="role">Role</label>
  <select id="role"><option>Developer</option></select>
  <button class="apply">Apply filters</button>
</section>
''',
    PracticalTaskKind.sql =>
      index == 0
          ? 'SELECT name FROM employees WHERE active = 1 ORDER BY name;'
          : '''
SELECT c.name, SUM(o.amount) AS total_spent
FROM customers c
JOIN orders o ON o.customer_id = c.id
GROUP BY c.id, c.name
ORDER BY c.name;
''',
    PracticalTaskKind.python =>
      index == 0
          ? '''
def normalize_names(names):
    return [name.strip().title() for name in names]
'''
          : '''
def count_by_status(records):
    counts = {}
    for record in records:
        status = record["status"]
        counts[status] = counts.get(status, 0) + 1
    return counts
''',
    PracticalTaskKind.javascript =>
      '''
function solve(input) {
  return input.jobs.filter((job) => job.active === true);
}
''',
  };
}

String _cssFor(PracticalTaskKind kind, int index) {
  if (kind != PracticalTaskKind.htmlCss) {
    return '';
  }
  return index == 0
      ? '.profile-card { display: flex; gap: 12px; }'
      : '.filters { display: grid; gap: 8px; }';
}

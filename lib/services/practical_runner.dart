import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../data/practical_tasks.dart';
import '../data/seed.dart';
import '../domain/html_css_sandbox.dart';
import 'code_runner.dart';

class PracticalCheckResult {
  const PracticalCheckResult({
    required this.label,
    required this.passed,
    required this.expected,
    required this.actual,
    this.error = '',
  });

  final String label;
  final bool passed;
  final dynamic expected;
  final dynamic actual;
  final String error;
}

class PracticalRunResult {
  const PracticalRunResult({required this.checks, this.error = ''});

  final List<PracticalCheckResult> checks;
  final String error;

  int get passedCount => checks.where((check) => check.passed).length;
}

class PracticalRunner {
  const PracticalRunner();

  Future<PracticalRunResult> run(
    PracticalSkillTask task, {
    required String code,
    required String css,
  }) {
    return switch (task.kind) {
      PracticalTaskKind.htmlCss => _runHtmlCss(task, code, css),
      PracticalTaskKind.sql => _runSql(task, code),
      PracticalTaskKind.python => _runPython(task, code),
      PracticalTaskKind.javascript => _runJavaScript(task, code),
    };
  }

  Future<PracticalRunResult> _runJavaScript(
    PracticalSkillTask task,
    String code,
  ) async {
    final results = await const CodeRunner().run(
      code,
      task.javascriptCases
          .map(
            (testCase) => CodingTestCase(
              input: testCase.input,
              expected: testCase.expected,
            ),
          )
          .toList(),
    );
    return PracticalRunResult(
      checks: results.indexed
          .map(
            (entry) => PracticalCheckResult(
              label: _caseLabel(task, entry.$1),
              passed: entry.$2.passed,
              expected: entry.$2.expected,
              actual: entry.$2.actual,
              error: entry.$2.error,
            ),
          )
          .toList(),
    );
  }

  Future<PracticalRunResult> _runHtmlCss(
    PracticalSkillTask task,
    String html,
    String css,
  ) async {
    final frame = web.HTMLIFrameElement()
      ..setAttribute('sandbox', 'allow-same-origin')
      ..setAttribute('title', 'Isolated HTML and CSS checks')
      ..style.position = 'fixed'
      ..style.left = '-10000px'
      ..style.width = '640px'
      ..style.height = '480px';
    final ready = Completer<void>();
    frame.addEventListener(
      'load',
      ((web.Event _) {
        if (!ready.isCompleted) {
          ready.complete();
        }
      }).toJS,
    );

    try {
      frame.srcdoc = sandboxedHtmlPreviewDocument.toJS;
      web.document.body?.appendChild(frame);
      await ready.future.timeout(const Duration(seconds: 5));
      final document = frame.contentDocument;
      if (document == null) {
        throw StateError('The sandboxed preview could not be read.');
      }
      applyHtmlCssToDocument(document, html: html, css: css);
      final contentWindow = frame.contentWindow;
      if (contentWindow == null) {
        throw StateError('The sandboxed preview window is unavailable.');
      }

      final checks = task.htmlChecks.map((check) {
        final element = document.querySelector(check.selector);
        if (element == null) {
          return PracticalCheckResult(
            label: check.label,
            passed: false,
            expected: check.textContains ?? check.expectedStyle,
            actual: null,
            error: 'No element matched ${check.selector}.',
          );
        }

        if (check.textContains case final expectedText?) {
          final actualText = element.textContent?.trim() ?? '';
          return PracticalCheckResult(
            label: check.label,
            passed: actualText.contains(expectedText),
            expected: expectedText,
            actual: actualText,
          );
        }

        final property = check.styleProperty;
        final expectedStyle = check.expectedStyle;
        if (property == null || expectedStyle == null) {
          throw StateError('The HTML/CSS check is missing an expectation.');
        }
        final actualStyle = contentWindow
            .getComputedStyle(element)
            .getPropertyValue(property)
            .trim();
        return PracticalCheckResult(
          label: check.label,
          passed: actualStyle == expectedStyle,
          expected: expectedStyle,
          actual: actualStyle,
        );
      }).toList();
      return PracticalRunResult(checks: checks);
    } finally {
      frame.remove();
    }
  }

  Future<PracticalRunResult> _runSql(PracticalSkillTask task, String code) {
    final expected = <String, dynamic>{
      'columns': task.expectedColumns,
      'rows': task.expectedRows,
    };
    return _runWorker(
      task,
      code,
      r'''
importScripts('https://cdn.jsdelivr.net/npm/sql.js@1.17.0/dist/sql-wasm.js');

self.onmessage = async function(event) {
  let database;
  try {
    const payload = JSON.parse(event.data);
    const SQL = await initSqlJs({
      locateFile: (file) =>
        'https://cdn.jsdelivr.net/npm/sql.js@1.17.0/dist/' + file
    });
    database = new SQL.Database();
    for (const statement of payload.setupSql) {
      database.run(statement);
    }
    const resultSets = database.exec(payload.code);
    if (resultSets.length === 0) {
      throw new Error('The query did not return rows.');
    }
    const result = resultSets[0];
    const actual = { columns: result.columns, rows: result.values };
    const passed =
      JSON.stringify(actual.columns) === JSON.stringify(payload.expected.columns) &&
      JSON.stringify(actual.rows) === JSON.stringify(payload.expected.rows);
    self.postMessage(JSON.stringify({
      checks: [{
        label: 'Query result',
        passed: passed,
        expected: payload.expected,
        actual: actual,
        error: ''
      }]
    }));
  } catch (error) {
    self.postMessage(JSON.stringify({
      error: error && error.message ? error.message : String(error)
    }));
  } finally {
    if (database) {
      database.close();
    }
  }
};
''',
      <String, dynamic>{
        'code': code,
        'setupSql': task.setupSql,
        'expected': expected,
      },
      timeout: const Duration(seconds: 30),
    );
  }

  Future<PracticalRunResult> _runPython(PracticalSkillTask task, String code) {
    final cases = task.pythonCases
        .map(
          (testCase) => <String, dynamic>{
            'input': testCase.input,
            'expected': testCase.expected,
          },
        )
        .toList();
    return _runWorker(
      task,
      code,
      r'''
importScripts('https://cdn.jsdelivr.net/pyodide/v0.29.3/full/pyodide.js');

self.onmessage = async function(event) {
  try {
    const payload = JSON.parse(event.data);
    const pyodide = await loadPyodide({
      indexURL: 'https://cdn.jsdelivr.net/pyodide/v0.29.3/full/'
    });
    pyodide.globals.set('payloadJson', JSON.stringify(payload));
    const result = pyodide.runPython(`
import json

payload = json.loads(payloadJson)
namespace = {}
exec(compile(payload["code"], "<submission>", "exec"), namespace, namespace)
function = namespace.get(payload["entryPoint"])
if not callable(function):
    raise ValueError("Define the required function: " + payload["entryPoint"])

checks = []
for index, case in enumerate(payload["cases"], start=1):
    try:
        actual = function(**case["input"])
        checks.append({
            "label": "Case " + str(index),
            "passed": actual == case["expected"],
            "expected": case["expected"],
            "actual": actual,
            "error": ""
        })
    except Exception as error:
        checks.append({
            "label": "Case " + str(index),
            "passed": False,
            "expected": case["expected"],
            "actual": None,
            "error": str(error)
        })
json.dumps({"checks": checks}, allow_nan=False)
`);
    self.postMessage(JSON.stringify(JSON.parse(result)));
  } catch (error) {
    self.postMessage(JSON.stringify({
      error: error && error.message ? error.message : String(error)
    }));
  }
};
''',
      <String, dynamic>{
        'code': code,
        'entryPoint': task.entryPoint,
        'cases': cases,
      },
      timeout: const Duration(seconds: 120),
    );
  }

  Future<PracticalRunResult> _runWorker(
    PracticalSkillTask task,
    String code,
    String workerScript,
    Map<String, dynamic> payload, {
    required Duration timeout,
  }) async {
    final blobParts = JSArray<web.BlobPart>();
    blobParts.add(workerScript.toJS);
    final blob = web.Blob(
      blobParts,
      web.BlobPropertyBag(type: 'application/javascript'),
    );
    final url = web.URL.createObjectURL(blob);
    web.Worker? worker;
    final completer = Completer<Map<String, dynamic>>();
    final timer = Timer(timeout, () {
      if (!completer.isCompleted) {
        completer.completeError(
          TimeoutException(
            'The ${task.kind.name} checks exceeded ${timeout.inSeconds} seconds.',
          ),
        );
      }
    });

    try {
      worker = web.Worker(url.toJS);
      worker.onmessage = ((web.Event event) {
        try {
          final data = (event as web.MessageEvent).data?.dartify();
          if (data is! String) {
            throw const FormatException('The worker returned invalid data.');
          }
          final decoded = jsonDecode(data);
          if (decoded is! Map) {
            throw const FormatException('The worker returned invalid JSON.');
          }
          if (!completer.isCompleted) {
            completer.complete(Map<String, dynamic>.from(decoded));
          }
        } on Object catch (error, stackTrace) {
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          }
        }
      }).toJS;
      worker.onerror = ((web.Event event) {
        final errorEvent = event as web.ErrorEvent;
        if (!completer.isCompleted) {
          completer.completeError(
            StateError(
              errorEvent.message.isEmpty
                  ? 'The ${task.kind.name} worker failed.'
                  : errorEvent.message,
            ),
          );
        }
      }).toJS;
      worker.onmessageerror = ((web.Event _) {
        if (!completer.isCompleted) {
          completer.completeError(
            StateError(
              'The ${task.kind.name} worker returned unreadable data.',
            ),
          );
        }
      }).toJS;

      worker.postMessage(jsonEncode(payload).toJS);
      final response = await completer.future;
      return _decodeResponse(task, response);
    } finally {
      timer.cancel();
      worker?.terminate();
      web.URL.revokeObjectURL(url);
    }
  }

  PracticalRunResult _decodeResponse(
    PracticalSkillTask task,
    Map<String, dynamic> response,
  ) {
    final rawChecks = response['checks'];
    if (rawChecks is List) {
      return PracticalRunResult(
        checks: rawChecks.whereType<Map>().indexed.map((entry) {
          final rawCheck = entry.$2;
          final check = Map<String, dynamic>.from(rawCheck);
          return PracticalCheckResult(
            label: _caseLabel(
              task,
              entry.$1,
              fallback: check['label']?.toString() ?? 'Check',
            ),
            passed: check['passed'] == true,
            expected: check['expected'],
            actual: check['actual'],
            error: check['error']?.toString() ?? '',
          );
        }).toList(),
      );
    }

    final error = response['error']?.toString();
    if (error == null || error.isEmpty) {
      throw const FormatException('The worker returned no checks or error.');
    }
    final expectedCount = task.kind == PracticalTaskKind.sql
        ? 1
        : task.kind == PracticalTaskKind.python
        ? task.pythonCases.length
        : task.javascriptCases.length;
    return PracticalRunResult(
      error: error,
      checks: List<PracticalCheckResult>.generate(
        expectedCount,
        (index) => PracticalCheckResult(
          label: switch (task.kind) {
            PracticalTaskKind.sql => 'Query result',
            _ => _caseLabel(task, index),
          },
          passed: false,
          expected: null,
          actual: null,
          error: error,
        ),
      ),
    );
  }

  String _caseLabel(
    PracticalSkillTask task,
    int index, {
    String fallback = '',
  }) {
    final label = switch (task.kind) {
      PracticalTaskKind.python when index < task.pythonCases.length =>
        task.pythonCases[index].label,
      PracticalTaskKind.javascript when index < task.javascriptCases.length =>
        task.javascriptCases[index].label,
      _ => '',
    };
    return label.isNotEmpty
        ? label
        : fallback.isNotEmpty
        ? fallback
        : 'Case ${index + 1}';
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart';

import '../data/seed.dart';
import '../domain/json_compare.dart';

class CodeCaseResult {
  const CodeCaseResult({
    required this.passed,
    required this.expected,
    required this.actual,
    required this.error,
  });

  final bool passed;
  final dynamic expected;
  final dynamic actual;
  final String error;
}

class CodeRunner {
  const CodeRunner();

  Future<List<CodeCaseResult>> run(
    String code,
    List<CodingTestCase> testCases,
  ) async {
    final results = <CodeCaseResult>[];
    for (final testCase in testCases) {
      results.add(await _runCase(code, testCase));
    }
    return results;
  }

  Future<CodeCaseResult> _runCase(String code, CodingTestCase testCase) async {
    final workerScript =
        '''
$code

self.onmessage = function(event) {
  try {
    const input = JSON.parse(event.data);
    const output = solve(input);
    self.postMessage(JSON.stringify({ ok: true, output: output }));
  } catch (error) {
    self.postMessage(JSON.stringify({
      ok: false,
      error: error && error.message ? error.message : String(error)
    }));
  }
};
''';

    final blobParts = JSArray<BlobPart>();
    blobParts.add(workerScript.toJS);
    final blob = Blob(
      blobParts,
      BlobPropertyBag(type: 'application/javascript'),
    );
    final url = URL.createObjectURL(blob);
    Worker? worker;
    final completer = Completer<CodeCaseResult>();
    final timer = Timer(const Duration(seconds: 2), () {
      if (!completer.isCompleted) {
        completer.complete(
          CodeCaseResult(
            passed: false,
            expected: testCase.expected,
            actual: null,
            error: 'Time limit exceeded',
          ),
        );
      }
    });

    void finish(CodeCaseResult result) {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
    }

    try {
      worker = Worker(url.toJS);
      worker.onmessage = ((Event event) {
        final message = event as MessageEvent;
        final data = message.data?.dartify();
        if (data is! String) {
          finish(
            CodeCaseResult(
              passed: false,
              expected: testCase.expected,
              actual: null,
              error: 'Worker returned an invalid result.',
            ),
          );
          return;
        }

        final decoded = jsonDecode(data);
        if (decoded is! Map) {
          finish(
            CodeCaseResult(
              passed: false,
              expected: testCase.expected,
              actual: null,
              error: 'Worker returned an invalid result.',
            ),
          );
          return;
        }
        final map = Map<String, dynamic>.from(decoded);
        if (map['ok'] != true) {
          finish(
            CodeCaseResult(
              passed: false,
              expected: testCase.expected,
              actual: null,
              error: map['error']?.toString() ?? 'Unknown worker error.',
            ),
          );
          return;
        }

        final actual = map['output'];
        finish(
          CodeCaseResult(
            passed: jsonDeepEqual(actual, testCase.expected),
            expected: testCase.expected,
            actual: actual,
            error: '',
          ),
        );
      }).toJS;

      worker.onerror = ((Event event) {
        final errorEvent = event as ErrorEvent;
        finish(
          CodeCaseResult(
            passed: false,
            expected: testCase.expected,
            actual: null,
            error: errorEvent.message.isEmpty
                ? 'Worker execution failed.'
                : errorEvent.message,
          ),
        );
      }).toJS;

      worker.onmessageerror = ((Event event) {
        finish(
          CodeCaseResult(
            passed: false,
            expected: testCase.expected,
            actual: null,
            error: 'Worker could not read the result.',
          ),
        );
      }).toJS;

      worker.postMessage(jsonEncode(testCase.input).toJS);
      return await completer.future;
    } catch (error) {
      return CodeCaseResult(
        passed: false,
        expected: testCase.expected,
        actual: null,
        error: error.toString(),
      );
    } finally {
      timer.cancel();
      worker?.terminate();
      URL.revokeObjectURL(url);
    }
  }
}

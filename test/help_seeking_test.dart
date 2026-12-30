import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/models/test_result.dart';

void main() {
  test('saved help hints and all-passed state round-trip', () {
    final result = TestResult.fromMap(<String, dynamic>{
      'uid': 'student-1',
      'skill': 'JavaScript',
      'helpHintsUsed': <String>['hint_1', 'hint_2'],
      'allTestsPassed': true,
    }, 'student-1_javascript');

    expect(result.helpHintsUsed, <String>['hint_1', 'hint_2']);
    expect(result.allTestsPassed, isTrue);
    expect(result.toMap()['helpHintsUsed'], <String>['hint_1', 'hint_2']);
    expect(result.toMap()['allTestsPassed'], isTrue);
  });

  test('legacy results have no Help-Seeking evidence', () {
    final result = TestResult.fromMap(<String, dynamic>{
      'uid': 'student-1',
      'skill': 'JavaScript',
    }, 'student-1_javascript');

    expect(result.helpHintsUsed, isNull);
    expect(result.allTestsPassed, isNull);
    expect(result.toMap().containsKey('helpHintsUsed'), isFalse);
    expect(result.toMap().containsKey('allTestsPassed'), isFalse);
  });
}

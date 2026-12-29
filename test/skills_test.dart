import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/data/skills.dart';

void main() {
  test('only skills with an available test are marked testable', () {
    expect(skillsWithTests, <String>{
      'JavaScript',
      'HTML & CSS',
      'Python',
      'Flutter/Dart',
      'SQL',
    });
    for (final skill in skillsWithTests) {
      expect(hasSkillTest(skill), isTrue, reason: '$skill has a test');
    }
    for (final skill in <String>[
      'Figma',
      'Firebase',
      'Java',
      'React',
      'Git',
      'Excel',
    ]) {
      expect(hasSkillTest(skill), isFalse, reason: '$skill has no test yet');
    }
  });
}

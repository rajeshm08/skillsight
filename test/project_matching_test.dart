import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/project_matching.dart';
import 'package:skillsight/models/app_user.dart';
import 'package:skillsight/models/project.dart';

void main() {
  test('project match uses verified required skills only', () {
    final user = AppUser.fromMap({
      'role': 'student',
      'skills': {'Python': 'Advanced', 'SQL': 'Intermediate'},
      'verifiedSkills': {
        'JavaScript': {'score': 80, 'level': 'Strong'},
      },
    }, 'student-1');
    final project = Project(
      id: 'project-1',
      hrId: 'hr-1',
      title: 'Data dashboard',
      description: 'Build a dashboard.',
      requiredSkills: ['JavaScript', 'Python', 'SQL'],
      deadline: DateTime.utc(2030),
    );

    final match = projectSkillMatch(user, project);

    expect(match.percent, 33);
    expect(match.matchedSkills, ['JavaScript']);
    expect(match.missingSkills, ['Python', 'SQL']);
  });
}

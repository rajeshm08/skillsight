import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/today_step.dart';
import 'package:skillsight/models/app_user.dart';

void main() {
  test('incomplete profile takes priority', () {
    final user = _user(phone: '');

    final step = choosePriorityTodayStep(user);

    expect(step?.action, TodayStepAction.completeProfile);
  });

  test('untested claimed skill is chosen before dream-role improvement', () {
    final user = _user(
      skills: const {'JavaScript': 'Intermediate', 'SQL': 'Beginner'},
      verifiedSkills: {'SQL': _verified('SQL', 10)},
    );

    final step = choosePriorityTodayStep(user);

    expect(step?.action, TodayStepAction.takeTest);
    expect(step?.skill, 'JavaScript');
  });

  test('weakest required skill is selected for the dream role', () {
    final user = _user(
      role: 'Frontend Developer',
      verifiedSkills: {
        'JavaScript': _verified('JavaScript', 55),
        'HTML & CSS': _verified('HTML & CSS', 40),
      },
    );

    final step = choosePriorityTodayStep(user);

    expect(step?.action, TodayStepAction.takeTest);
    expect(step?.skill, 'HTML & CSS');
  });

  test('weakest role skill without a test opens the Study Guide', () {
    final user = _user(
      role: 'Data Analyst',
      skills: const {'React': 'Beginner'},
      verifiedSkills: {
        'Python': _verified('Python', 80),
        'SQL': _verified('SQL', 70),
      },
    );

    final step = choosePriorityTodayStep(user);

    expect(step?.action, TodayStepAction.studyGuide);
    expect(step?.skill, 'Excel');
  });

  test(
    'offers viva for the first imported project without an earned result',
    () {
      final project = _project('https://github.com/student/one');
      final user = _user(projects: [project]);

      final step = chooseTodayStep(
        user,
        explainedProjectLinks: const <String>{},
      );

      expect(step.action, TodayStepAction.projectViva);
      expect(step.project, same(project));
    },
  );

  test('offers GitHub import when no imported project exists', () {
    final step = chooseTodayStep(
      _user(),
      explainedProjectLinks: const <String>{},
    );

    expect(step.action, TodayStepAction.importGitHubProject);
  });

  test('falls back to jobs when imported projects are already explained', () {
    const link = 'https://github.com/student/one';
    final step = chooseTodayStep(
      _user(projects: [_project(link)]),
      explainedProjectLinks: {link},
    );

    expect(step.action, TodayStepAction.openJobs);
  });
}

AppUser _user({
  String phone = '555-0100',
  String role = 'Design Lead',
  Map<String, String> skills = const {'React': 'Beginner'},
  Map<String, VerifiedSkill> verifiedSkills = const {},
  List<UserProject> projects = const [],
}) {
  return AppUser(
    uid: 'student-1',
    name: 'Student',
    email: 'student@example.test',
    role: 'student',
    phone: phone,
    city: 'Chennai',
    college: 'College',
    degree: 'BSc',
    year: '2025',
    cgpa: 8,
    skills: skills,
    certifications: const ['Certificate'],
    projects: projects,
    languages: const ['English'],
    preferredRoles: role.isEmpty ? const [] : [role],
    jobPreference: 'Full time',
    preferredLocations: const ['Chennai'],
    verifiedSkills: verifiedSkills,
    hrVisible: true,
    onboardingStep: 0,
    onboardingComplete: true,
    weeklyPlans: const {},
  );
}

VerifiedSkill _verified(String skill, int score) => VerifiedSkill(
  skill: skill,
  score: score,
  level: 'Improving',
  method: 'mcq',
);

UserProject _project(String link) => UserProject(
  title: 'Project',
  desc: 'Description',
  link: link,
  source: 'github',
);

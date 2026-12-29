import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/models/app_user.dart';
import 'package:skillsight/models/test_result.dart';
import 'package:skillsight/models/demo_job.dart';
import 'package:skillsight/models/project.dart';

void main() {
  group('AppUser', () {
    test('fromMap uses safe defaults for missing fields', () {
      final user = AppUser.fromMap(null, 'uid-1');

      expect(user.uid, 'uid-1');
      expect(user.role, 'student');
      expect(user.name, '');
      expect(user.cgpa, 0);
      expect(user.phone, '');
      expect(user.city, '');
      expect(user.skills, isEmpty);
      expect(user.languages, isEmpty);
      expect(user.preferredRoles, isEmpty);
      expect(user.hrVisible, isFalse);
      expect(user.onboardingComplete, isFalse);
      expect(user.certifications, isEmpty);
      expect(user.projects, isEmpty);
      expect(user.claimedSkills, isEmpty);
      expect(user.verifiedSkills, isEmpty);
    });

    test('toMap preserves existing field names and types', () {
      final user = AppUser.fromMap(<String, dynamic>{
        'name': 'Student',
        'email': 'student@example.com',
        'role': 'student',
        'phone': '123',
        'city': 'City',
        'college': 'College',
        'degree': 'BSc',
        'year': '3',
        'cgpa': 8.5,
        'skills': {'JavaScript': 'Intermediate'},
        'certifications': ['Certificate'],
        'projects': [
          {'title': 'Project', 'desc': 'Desc', 'link': 'https://example.com'},
        ],
        'claimedSkills': ['JavaScript'],
        'languages': ['English'],
        'preferredRoles': ['Frontend Developer'],
        'jobPreference': 'job',
        'preferredLocations': ['Remote'],
        'verifiedSkills': {
          'JavaScript': {'score': 75, 'level': 'Strong'},
        },
        'hrVisible': true,
        'onboardingStep': 5,
        'onboardingComplete': true,
        'weeklyPlans': {'job': 'Plan'},
        'dreamRole': 'Frontend Developer',
      }, 'uid-1');

      final map = user.toMap();

      expect(map['role'], 'student');
      expect(map['cgpa'], 8.5);
      expect(map['phone'], '123');
      expect(map['city'], 'City');
      expect(map['skills'], {'JavaScript': 'Intermediate'});
      expect(map['certifications'], ['Certificate']);
      expect(map['projects'], [
        {'title': 'Project', 'desc': 'Desc', 'link': 'https://example.com'},
      ]);
      expect(map['verifiedSkills'], {
        'JavaScript': {'score': 75, 'level': 'Strong', 'method': 'practical'},
      });
      expect(map['hrVisible'], isTrue);
      expect(map['onboardingComplete'], isTrue);
    });

    test('study guide progress round-trips by skill and topic', () {
      final user = AppUser.fromMap(<String, dynamic>{
        'studyGuideProgress': {
          'Flutter_Dart': {
            'Dart syntax and collections': {
              'completedPractices': 2,
              'lastScore': 80,
              'recentQuestions': ['Question one', 'Question two'],
            },
          },
        },
      }, 'uid-1');

      final progress = user
          .studyGuideProgress['Flutter/Dart']!['Dart syntax and collections']!;
      expect(progress.completedPractices, 2);
      expect(progress.lastScore, 80);
      expect(progress.recentQuestions, ['Question one', 'Question two']);
      expect(user.toMap()['studyGuideProgress'], {
        'Flutter_Dart': {
          'Dart syntax and collections': {
            'completedPractices': 2,
            'lastScore': 80,
            'recentQuestions': ['Question one', 'Question two'],
          },
        },
      });
    });
  });

  group('TestResult', () {
    test('failed case labels round trip and default for old attempts', () {
      final attempt = CodeAttempt.fromMap(<String, dynamic>{
        'code': 'solve',
        'seconds': 12,
        'passedCount': 1,
        'errorText': '',
        'failedCaseLabels': ['Negative numbers'],
      });
      final oldAttempt = CodeAttempt.fromMap(<String, dynamic>{
        'code': 'solve',
        'seconds': 12,
        'passedCount': 1,
        'errorText': '',
      });

      expect(attempt.failedCaseLabels, ['Negative numbers']);
      expect(attempt.toMap()['failedCaseLabels'], ['Negative numbers']);
      expect(oldAttempt.failedCaseLabels, isEmpty);
      expect(oldAttempt.toMap().containsKey('failedCaseLabels'), isFalse);
    });

    test('fromMap and toMap handle missing fields', () {
      final result = TestResult.fromMap(null, 'uid-1_javascript');
      final map = result.toMap();

      expect(result.documentId, 'uid-1_javascript');
      expect(result.uid, '');
      expect(result.skill, 'JavaScript');
      expect(result.level, 'Beginner');
      expect(result.explainScore, isNull);
      expect(result.explainStatus, 'not_scored');
      expect(result.attempts, isEmpty);
      expect(map['attempts'], isEmpty);
      expect(map['questions'], isEmpty);
      expect(map['explainStatus'], 'not_scored');
      expect(map.containsKey('explainScore'), isFalse);
      expect(map['createdAt'], isNull);
      expect(result.proctoringMode, 'not_recorded');
      expect(result.proctorWarnings, 0);
    });

    test('round trips a result without an explanation score', () {
      final result = TestResult.fromMap(<String, dynamic>{
        'uid': 'uid-1',
        'skill': 'JavaScript',
        'explainStatus': 'not_scored',
        'questions': ['Static question one', 'Static question two'],
        'answers': ['Typed answer one', 'Typed answer two'],
      }, 'uid-1_javascript');

      final map = result.toMap();

      expect(result.explainScore, isNull);
      expect(result.explainStatus, 'not_scored');
      expect(result.questions, ['Static question one', 'Static question two']);
      expect(result.answers, ['Typed answer one', 'Typed answer two']);
      expect(map.containsKey('explainScore'), isFalse);
      expect(map['explainStatus'], 'not_scored');
    });

    test('round trips proctoring metadata and keeps legacy defaults', () {
      final result = TestResult.fromMap(<String, dynamic>{
        'uid': 'uid-1',
        'skill': 'Python',
        'proctoringMode': 'tab_only',
        'proctorWarnings': 2,
      }, 'uid-1_python');
      final legacy = TestResult.fromMap(<String, dynamic>{
        'uid': 'uid-1',
        'skill': 'Python',
      }, 'uid-1_python');

      expect(result.toMap()['proctoringMode'], 'tab_only');
      expect(result.toMap()['proctorWarnings'], 2);
      expect(legacy.proctoringMode, 'not_recorded');
      expect(legacy.proctorWarnings, 0);
    });

    test('toMap preserves attempt field names', () {
      final result = TestResult.fromMap(<String, dynamic>{
        'uid': 'uid-1',
        'skill': 'JavaScript',
        'mcqScore': 80,
        'codeScore': 100,
        'explainScore': 90,
        'total': 88,
        'level': 'Strong',
        'attempts': [
          {
            'code': 'function solve(input) {}',
            'seconds': 12,
            'passedCount': 6,
            'errorText': '',
          },
        ],
        'pasteCount': 1,
        'questions': ['Question'],
        'answers': ['Answer'],
        'feedback': 'Good',
        'journeySummary': 'Summary',
      }, 'uid-1_javascript');

      final map = result.toMap();

      expect(map['attempts'], [
        {
          'code': 'function solve(input) {}',
          'seconds': 12,
          'passedCount': 6,
          'errorText': '',
        },
      ]);
      expect(map['pasteCount'], 1);
      expect(map['journeySummary'], 'Summary');
    });

    test('round trips practical scores and task-specific replay attempts', () {
      final result = TestResult.fromMap(<String, dynamic>{
        'uid': 'uid-1',
        'skill': 'Python',
        'method': 'practical',
        'mcqScore': 80,
        'codeScore': 60,
        'practicalScore': 60,
        'testCount': 6,
        'attempts': [
          {
            'code': 'def normalize_names(names): return names',
            'seconds': 12,
            'passedCount': 2,
            'testCount': 3,
            'taskId': 'normalize-names',
            'changeNote': 'Trimmed and title-cased each name.',
            'errorText': '',
          },
        ],
      }, 'uid-1_python');

      final map = result.toMap();

      expect(result.method, 'practical');
      expect(result.practicalScore, 60);
      expect(result.testCount, 6);
      expect(map['attempts'], [
        {
          'code': 'def normalize_names(names): return names',
          'seconds': 12,
          'passedCount': 2,
          'errorText': '',
          'taskId': 'normalize-names',
          'testCount': 3,
          'changeNote': 'Trimmed and title-cased each name.',
        },
      ]);
      expect(map['practicalScore'], 60);
    });
  });

  group('DemoJob', () {
    test('fromMap preserves demo job fields', () {
      final deadline = DateTime.utc(2030, 1, 2);
      final job = DemoJob.fromMap(<String, dynamic>{
        'id': 'job-1',
        'title': 'Developer',
        'role': 'Frontend Developer',
        'company': 'Company',
        'location': 'Remote',
        'type': 'job',
        'stipendOrSalary': '100000',
        'requiredSkills': ['JavaScript'],
        'description': 'Description',
        'applyUrl': 'https://example.com/apply',
        'deadline': deadline.toIso8601String(),
        'isDemo': true,
      });

      expect(job.id, 'job-1');
      expect(job.role, 'Frontend Developer');
      expect(job.requiredSkills, ['JavaScript']);
      expect(job.deadline, deadline);
      expect(job.isDemo, isTrue);
    });
  });

  group('Project', () {
    test('fromMap reads the project posting fields', () {
      final deadline = DateTime.utc(2030, 1, 2);
      final project = Project.fromMap({
        'hrId': 'hr-1',
        'title': 'SkillSight project',
        'description': 'Build a small feature.',
        'requiredSkills': ['JavaScript', 'SQL'],
        'deadline': deadline,
        'isChallenge': true,
      }, 'project-1');

      expect(project.id, 'project-1');
      expect(project.hrId, 'hr-1');
      expect(project.requiredSkills, ['JavaScript', 'SQL']);
      expect(project.deadline, deadline);
      expect(project.isChallenge, isTrue);
    });

    test('reads legacy listings with optional fields missing', () {
      final deadline = DateTime.utc(2030, 1, 2);
      final project = Project.tryFromMap({
        'title': 'Legacy project',
        'deadline': deadline,
      }, 'legacy-project');

      expect(project, isNotNull);
      expect(project!.hrId, isEmpty);
      expect(project.description, isEmpty);
      expect(project.requiredSkills, isEmpty);
      expect(project.deadline, deadline);
      expect(project.isChallenge, isFalse);
    });

    test('excludes legacy records without a usable title or deadline', () {
      expect(
        Project.tryFromMap({'deadline': DateTime.utc(2030)}, 'no-title'),
        isNull,
      );
      expect(
        Project.tryFromMap({'title': 'No deadline'}, 'no-deadline'),
        isNull,
      );
    });
  });
}

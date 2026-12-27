import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/test_logic.dart';
import 'package:skillsight/domain/json_compare.dart';
import 'package:skillsight/services/ai_service.dart';
import 'package:skillsight/data/seed.dart';
import 'package:skillsight/data/skills.dart';
import 'package:skillsight/domain/career_matching.dart';
import 'package:skillsight/domain/career_data.dart';
import 'package:skillsight/models/app_user.dart';
import 'package:skillsight/models/demo_job.dart';
import 'package:skillsight/domain/profile_logic.dart';
import 'package:skillsight/domain/strength_discovery.dart';

void main() {
  group('skill test score', () {
    test('uses 40% MCQ, 40% code and 20% explanation', () {
      expect(
        calculateSkillTestScore(
          mcqCorrect: 4,
          mcqTotal: 5,
          codePassed: 5,
          codeTotal: 6,
          explainScore: 90,
        ),
        83,
      );
    });

    test('uses zero when totals are missing', () {
      expect(
        calculateSkillTestScore(
          mcqCorrect: 0,
          mcqTotal: 0,
          codePassed: 0,
          codeTotal: 0,
          explainScore: 50,
        ),
        10,
      );
    });

    test('weights MCQ and coding equally when explanation is not scored', () {
      expect(
        calculateSkillTestScoreWithoutExplanation(
          mcqCorrect: 4,
          mcqTotal: 5,
          codePassed: 3,
          codeTotal: 6,
        ),
        65,
      );
      expect(
        calculateSkillTestScoreWithoutExplanation(
          mcqCorrect: 5,
          mcqTotal: 5,
          codePassed: 0,
          codeTotal: 6,
        ),
        50,
      );
    });

    test('uses zero for missing totals in the no-explanation score', () {
      expect(
        calculateSkillTestScoreWithoutExplanation(
          mcqCorrect: 0,
          mcqTotal: 0,
          codePassed: 0,
          codeTotal: 0,
        ),
        0,
      );
    });

    test('uses an equal split between MCQ and practical checks', () {
      expect(
        calculatePracticalSkillTestScore(mcqScore: 80, practicalScore: 60),
        70,
      );
      expect(
        calculatePracticalSkillTestScore(mcqScore: 0, practicalScore: 100),
        50,
      );
    });

    test('clamps both practical score inputs', () {
      expect(
        calculatePracticalSkillTestScore(mcqScore: -10, practicalScore: 120),
        50,
      );
    });
  });

  group('level thresholds', () {
    test('uses Strong at 70 and above', () {
      expect(levelForScore(70), 'Strong');
      expect(levelForScore(100), 'Strong');
    });

    test('uses Improving from 40 to 69', () {
      expect(levelForScore(40), 'Improving');
      expect(levelForScore(69), 'Improving');
    });

    test('uses Beginner below 40', () {
      expect(levelForScore(39), 'Beginner');
      expect(levelForScore(0), 'Beginner');
    });
  });

  test('AI timeout throws after the requested duration', () async {
    await expectLater(
      withAiTimeout(
        Future<void>.delayed(const Duration(milliseconds: 30)),
        timeout: const Duration(milliseconds: 5),
      ),
      throwsA(isA<TimeoutException>()),
    );
  });

  test('JSON deep comparison handles lists and maps', () {
    expect(
      jsonDeepEqual(
        <dynamic>[
          {'value': 1},
          [2, 3],
        ],
        <dynamic>[
          {'value': 1},
          [2, 3],
        ],
      ),
      isTrue,
    );
    expect(jsonDeepEqual(<dynamic>[1, 2], <dynamic>[1, 3]), isFalse);
  });

  test('all skill tests have the expected valid MCQ structure', () {
    final tests = <McqSkillTest>[
      McqSkillTest(skill: 'JavaScript', questions: javascriptMcqs),
      ...mcqSkillTests,
    ];

    expect(tests.map((test) => test.skill).toSet(), hasLength(tests.length));
    for (final test in tests) {
      expect(
        test.questions,
        hasLength(test.skill == 'JavaScript' ? 5 : 10),
        reason: test.skill,
      );
      for (final question in test.questions) {
        expect(question.options, hasLength(4), reason: question.question);
        expect(
          question.options.toSet(),
          hasLength(4),
          reason: '${test.skill}: ${question.question}',
        );
        expect(
          question.correctIndex,
          inInclusiveRange(0, question.options.length - 1),
          reason: '${test.skill}: ${question.question}',
        );
      }
    }
  });

  test('strength discovery has 12 valid puzzles and ranks static scores', () {
    expect(strengthPuzzles, hasLength(12));
    for (final puzzle in strengthPuzzles) {
      expect(puzzle.options, hasLength(4), reason: puzzle.prompt);
      expect(puzzle.options.toSet(), hasLength(4), reason: puzzle.prompt);
      expect(
        puzzle.correctIndex,
        inInclusiveRange(0, puzzle.options.length - 1),
        reason: puzzle.prompt,
      );
    }
    expect(
      StrengthArea.values.map(
        (area) => strengthPuzzles.where((puzzle) => puzzle.area == area).length,
      ),
      everyElement(greaterThan(0)),
    );

    final answers = strengthPuzzles
        .map<int?>((puzzle) => puzzle.correctIndex)
        .toList();
    final scores = scoreStrengthPuzzles(answers);
    expect(scores.take(2).map((score) => score.area), [
      StrengthArea.logic,
      StrengthArea.design,
    ]);
    expect(scores.first.correct, 3);
    expect(scores.first.total, 3);
  });

  test('strength discovery requires all 12 puzzle answers', () {
    expect(() => scoreStrengthPuzzles(const [0]), throwsArgumentError);
  });

  test('skillKey and display name cover every master skill', () {
    for (final skill in masterSkills) {
      final key = skillKey(skill);
      expect(key, isNot(contains('/')));
      expect(key, isNot(contains('~')));
      expect(key, isNot(contains('*')));
      expect(key, isNot(contains('[')));
      expect(key, isNot(contains(']')));
      expect(skillDisplayName(key), skill);
    }
    expect(skillKey('JavaScript'), 'JavaScript');
    expect(skillKey('Flutter/Dart'), 'Flutter_Dart');
    expect(skillKey('A/B~C*D[E]'), 'A_B_C_D_E_');
  });

  test('test-result IDs preserve the Firestore rules and legacy schema', () {
    const uid = 'student-1';
    expect(skillResultDocumentId(uid, 'JavaScript'), '${uid}_javascript');
    expect(skillResultDocumentId(uid, 'HTML & CSS'), '${uid}_html_css');
    expect(skillResultDocumentId(uid, 'Python'), '${uid}_python');
    expect(skillResultDocumentId(uid, 'Flutter/Dart'), '${uid}_Flutter_Dart');
    expect(skillResultDocumentId(uid, 'SQL'), '${uid}_sql');
    expect(skillResultDocumentId(uid, 'A/B~C*D[E]'), '${uid}_a_b_c_d_e_');
    for (final skill in masterSkills) {
      expect(skillResultDocumentId(uid, skill), isNot(contains('/')));
    }
  });

  test('AI timeout is 60 seconds', () {
    expect(kAiTimeout, const Duration(seconds: 60));
  });

  test('career role and demo job matching use met required skills', () {
    final skills = <String, VerifiedSkill>{
      'JavaScript': const VerifiedSkill(
        skill: 'JavaScript',
        score: 80,
        level: 'Strong',
        method: 'practical',
      ),
      'HTML & CSS': const VerifiedSkill(
        skill: 'HTML & CSS',
        score: 60,
        level: 'Improving',
        method: 'mcq',
      ),
    };
    expect(roleMatchPercent(skills, careerRoles.first), 100);
    final job = DemoJob(
      id: 'job',
      title: 'Developer',
      role: 'Frontend Developer',
      company: 'Company',
      location: 'Remote',
      type: 'job',
      stipendOrSalary: 'Salary',
      requiredSkills: const ['JavaScript', 'Python'],
      description: 'Description',
      applyUrl: 'https://example.com',
      deadline: DateTime(2030),
      isDemo: true,
    );
    expect(demoJobSkillMatchPercent(skills, job), 50);
  });

  test(
    'HR shortlist status transitions are limited to shortlist then select',
    () {
      expect(canHrStatusTransition('', 'Shortlisted'), isTrue);
      expect(canHrStatusTransition('Shortlisted', 'Selected'), isTrue);
      expect(canHrStatusTransition('Selected', 'Shortlisted'), isFalse);
      expect(canHrStatusTransition('', 'Selected'), isFalse);
      expect(canHrStatusTransition('Shortlisted', 'Shortlisted'), isFalse);
    },
  );

  test('job interest matching includes role, type, and location', () {
    final user = AppUser.fromMap(<String, dynamic>{
      'preferredRoles': ['Frontend Developer'],
      'jobPreference': 'internship',
      'preferredLocations': ['Remote'],
    }, 'uid');
    final job = DemoJob(
      id: 'job-1',
      title: 'Frontend intern',
      role: 'Frontend Developer',
      company: 'Company',
      location: 'Remote',
      type: 'internship',
      stipendOrSalary: '',
      requiredSkills: const [],
      description: '',
      applyUrl: '',
      deadline: DateTime.utc(2030),
      isDemo: true,
    );

    expect(demoJobInterestMatchPercent(user, job), 100);
    expect(demoJobSkillMatchPercent(const {}, job), isNull);
  });

  test('profile completion increases with saved onboarding fields', () {
    final user = AppUser.fromMap(<String, dynamic>{
      'name': 'Student',
      'phone': '123',
      'city': 'City',
      'college': 'College',
      'degree': 'BSc',
      'year': '3',
      'cgpa': 8,
      'skills': {'JavaScript': 'Intermediate'},
      'languages': ['English'],
      'preferredRoles': ['Frontend Developer'],
      'jobPreference': 'job',
      'preferredLocations': ['Remote'],
    }, 'uid');
    expect(profileCompletionPercent(user), greaterThan(80));
  });
}

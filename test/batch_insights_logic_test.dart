import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/batch_insights_logic.dart';
import 'package:skillsight/models/app_user.dart';

void main() {
  group('Batch Insights logic', () {
    test(
      'counts each skill status and ranks training needs from saved scores',
      () {
        final students = [
          _record(
            'Alpha',
            verifiedSkills: {
              'JavaScript': {'score': 80},
            },
            scores: {'JavaScript': 80, 'Python': 45, 'SQL': 20},
            completeProfile: true,
          ),
          _record('Beta', scores: {'JavaScript': 65, 'SQL': 50}),
          _record(
            '',
            verifiedSkills: {
              'SQL': {'score': 20},
            },
            scores: {'JavaScript': 35, 'Python': 69},
          ),
        ];

        final summary = calculateBatchInsights(students, [
          'Python',
          'JavaScript',
          'SQL',
          'React',
        ]);

        expect(summary.totalStudents, 3);
        expect(summary.studentsWithVerifiedSkills, 2);
        expect(summary.averageProfileCompletion, 36);
        expect(summary.skillCounts['JavaScript']!.strong, 1);
        expect(summary.skillCounts['JavaScript']!.improving, 1);
        expect(summary.skillCounts['JavaScript']!.beginner, 1);
        expect(summary.skillCounts['JavaScript']!.notTested, 0);
        expect(summary.skillCounts['Python']!.notTested, 1);
        expect(summary.skillCounts['React']!.notTested, 3);
        expect(
          summary.needsTraining
              .map((need) => (need.skill, need.count))
              .toList(),
          [('Python', 2), ('JavaScript', 2), ('SQL', 2)],
        );
      },
    );

    test('matches only students with every selected score at the minimum', () {
      final students = [
        _record('At threshold', scores: {'JavaScript': 70, 'Python': 80}),
        _record('Below threshold', scores: {'JavaScript': 69, 'Python': 100}),
        _record('Missing score', scores: {'JavaScript': 90}),
      ];

      expect(
        studentsReadyForSkills(
          students: students,
          requiredSkills: ['JavaScript', 'Python'],
          minimumScore: 70,
        ).map((record) => record.student.name),
        ['At threshold'],
      );
      expect(
        studentsReadyForSkills(
          students: students,
          requiredSkills: [],
          minimumScore: 70,
        ),
        isEmpty,
      );
    });

    test('quotes CSV fields and includes the selected skill scores', () {
      final csv = batchStudentsCsv(
        [
          _record(
            'A "Student"',
            scores: {'JavaScript': 85},
            college: 'College, Inc',
          ),
        ],
        ['JavaScript'],
      );

      expect(
        csv,
        '"Name","Email","College","Year","JavaScript score"\r\n'
        '"A ""Student""","A ""Student""@example.com","College, Inc","","85"',
      );
    });
  });
}

BatchStudentResults _record(
  String name, {
  Map<String, dynamic> verifiedSkills = const {},
  Map<String, int> scores = const {},
  bool completeProfile = false,
  String college = '',
}) {
  return BatchStudentResults(
    student: AppUser.fromMap(<String, dynamic>{
      'name': name,
      'email': '$name@example.com',
      if (college.isNotEmpty) 'college': college,
      if (completeProfile) ...<String, dynamic>{
        'phone': '123',
        'city': 'City',
        'college': 'College',
        'degree': 'Degree',
        'year': '3',
        'cgpa': 8,
        'skills': {'JavaScript': 'Intermediate'},
        'certifications': ['Certificate'],
        'preferredRoles': ['Developer'],
        'jobPreference': 'Full time',
        'preferredLocations': ['Remote'],
      },
      if (verifiedSkills.isNotEmpty) 'verifiedSkills': verifiedSkills,
    }, name),
    scores: scores,
  );
}

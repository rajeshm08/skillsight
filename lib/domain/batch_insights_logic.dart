import '../domain/profile_logic.dart';
import '../models/app_user.dart';

class BatchStudentResults {
  const BatchStudentResults({required this.student, required this.scores});

  final AppUser student;
  final Map<String, int> scores;
}

class SkillStatusCounts {
  const SkillStatusCounts({
    required this.strong,
    required this.improving,
    required this.beginner,
    required this.notTested,
  });

  final int strong;
  final int improving;
  final int beginner;
  final int notTested;
}

class SkillTrainingCount {
  const SkillTrainingCount({required this.skill, required this.count});

  final String skill;
  final int count;
}

class BatchInsightsSummary {
  const BatchInsightsSummary({
    required this.totalStudents,
    required this.studentsWithVerifiedSkills,
    required this.averageProfileCompletion,
    required this.skillCounts,
    required this.needsTraining,
  });

  final int totalStudents;
  final int studentsWithVerifiedSkills;
  final double? averageProfileCompletion;
  final Map<String, SkillStatusCounts> skillCounts;
  final List<SkillTrainingCount> needsTraining;
}

BatchInsightsSummary calculateBatchInsights(
  List<BatchStudentResults> students,
  List<String> skills,
) {
  final counts = <String, _MutableSkillCounts>{
    for (final skill in skills) skill: _MutableSkillCounts(),
  };
  final trainingCounts = <String, int>{for (final skill in skills) skill: 0};

  for (final student in students) {
    for (final skill in skills) {
      final score = student.scores[skill];
      final skillCount = counts[skill]!;
      if (score == null) {
        skillCount.notTested++;
      } else if (score >= 70) {
        skillCount.strong++;
      } else if (score >= 40) {
        skillCount.improving++;
        trainingCounts[skill] = trainingCounts[skill]! + 1;
      } else {
        skillCount.beginner++;
        trainingCounts[skill] = trainingCounts[skill]! + 1;
      }
    }
  }

  final needsTraining = trainingCounts.entries
      .where((entry) => entry.value > 0)
      .map((entry) => SkillTrainingCount(skill: entry.key, count: entry.value))
      .toList();
  needsTraining.sort((a, b) {
    final byCount = b.count.compareTo(a.count);
    if (byCount != 0) {
      return byCount;
    }
    return skills.indexOf(a.skill).compareTo(skills.indexOf(b.skill));
  });

  final profileCompletions = students
      .map((student) => profileCompletionPercent(student.student))
      .toList();

  return BatchInsightsSummary(
    totalStudents: students.length,
    studentsWithVerifiedSkills: students
        .where((student) => student.student.verifiedSkills.isNotEmpty)
        .length,
    averageProfileCompletion: profileCompletions.isEmpty
        ? null
        : profileCompletions.reduce((a, b) => a + b) /
              profileCompletions.length,
    skillCounts: <String, SkillStatusCounts>{
      for (final skill in skills) skill: counts[skill]!.freeze(),
    },
    needsTraining: needsTraining.take(3).toList(growable: false),
  );
}

List<BatchStudentResults> studentsReadyForSkills({
  required List<BatchStudentResults> students,
  required List<String> requiredSkills,
  required int minimumScore,
}) {
  if (minimumScore < 0 || minimumScore > 100) {
    throw RangeError.range(minimumScore, 0, 100, 'minimumScore');
  }
  if (requiredSkills.isEmpty) {
    return const [];
  }
  return students
      .where(
        (student) => requiredSkills.every(
          (skill) => (student.scores[skill] ?? -1) >= minimumScore,
        ),
      )
      .toList(growable: false);
}

String batchStudentsCsv(
  List<BatchStudentResults> students,
  List<String> requiredSkills,
) {
  final rows = <List<String>>[
    [
      'Name',
      'Email',
      'College',
      'Year',
      ...requiredSkills.map((skill) => '$skill score'),
    ],
    for (final student in students)
      [
        student.student.name,
        student.student.email,
        student.student.college,
        student.student.year,
        ...requiredSkills.map(
          (skill) => student.scores[skill]?.toString() ?? '',
        ),
      ],
  ];
  return rows.map((row) => row.map(_csvField).join(',')).join('\r\n');
}

String _csvField(String value) => '"${value.replaceAll('"', '""')}"';

class _MutableSkillCounts {
  int strong = 0;
  int improving = 0;
  int beginner = 0;
  int notTested = 0;

  SkillStatusCounts freeze() => SkillStatusCounts(
    strong: strong,
    improving: improving,
    beginner: beginner,
    notTested: notTested,
  );
}

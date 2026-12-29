import '../models/app_user.dart';
import 'growth_timeline.dart';

List<String> buildHrStudentInsights({
  required Iterable<VerifiedSkill> verifiedSkills,
  required Iterable<GrowthAttempt> growthAttempts,
  required int explainedProjectCount,
  required int selfReportedAchievementCount,
}) {
  final lines = <String>[];
  final rankedSkills = verifiedSkills.toList()
    ..sort((first, second) {
      final scoreOrder = second.score.compareTo(first.score);
      return scoreOrder != 0 ? scoreOrder : first.skill.compareTo(second.skill);
    });
  if (rankedSkills.isNotEmpty) {
    final strongest = rankedSkills.first;
    lines.add(
      'Highest verified skill: ${strongest.skill} '
      '(${strongest.score}/100).',
    );
  }

  final growthBySkill = groupGrowthAttempts(growthAttempts);
  final attempts = growthBySkill.values.fold<int>(
    0,
    (total, points) => total + points.length,
  );
  if (attempts > 0) {
    final increases =
        <({String skill, int previous, int current, int attemptNumber})>[];
    for (final entry in growthBySkill.entries) {
      for (var index = 1; index < entry.value.length; index++) {
        final previous = entry.value[index - 1].score;
        final current = entry.value[index].score;
        if (current > previous) {
          increases.add((
            skill: entry.key,
            previous: previous,
            current: current,
            attemptNumber: index + 1,
          ));
        }
      }
    }
    increases.sort((first, second) {
      final gainOrder = (second.current - second.previous).compareTo(
        first.current - first.previous,
      );
      return gainOrder != 0 ? gainOrder : first.skill.compareTo(second.skill);
    });

    if (increases.isNotEmpty) {
      final strongestGrowth = increases.first;
      lines.add(
        'Recorded score increase for ${strongestGrowth.skill}: '
        '${strongestGrowth.previous} to ${strongestGrowth.current} by '
        'attempt ${strongestGrowth.attemptNumber}.',
      );
    } else {
      lines.add(
        'Growth history: $attempts recorded attempt${attempts == 1 ? '' : 's'} '
        'across ${growthBySkill.length} skill${growthBySkill.length == 1 ? '' : 's'}.',
      );
    }
  }

  if (explainedProjectCount > 0 || selfReportedAchievementCount > 0) {
    final evidence = <String>[];
    if (explainedProjectCount > 0) {
      evidence.add(
        'Explained on $explainedProjectCount project'
        '${explainedProjectCount == 1 ? '' : 's'}',
      );
    }
    if (selfReportedAchievementCount > 0) {
      evidence.add(
        '$selfReportedAchievementCount self-reported achievement'
        '${selfReportedAchievementCount == 1 ? '' : 's'}',
      );
    }
    lines.add('${evidence.join('; ')}.');
  }

  if (lines.isEmpty) {
    return const ['No saved skill, growth, viva, or achievement evidence yet.'];
  }
  return lines.take(3).toList();
}

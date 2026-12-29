import '../data/skills.dart';
import '../models/app_user.dart';
import 'career_data.dart';
import 'profile_logic.dart';

enum TodayStepAction {
  completeProfile,
  takeTest,
  studyGuide,
  projectViva,
  importGitHubProject,
  openJobs,
}

class TodayStep {
  const TodayStep({
    required this.action,
    required this.title,
    required this.reason,
    required this.buttonLabel,
    this.skill,
    this.project,
  });

  final TodayStepAction action;
  final String title;
  final String reason;
  final String buttonLabel;
  final String? skill;
  final UserProject? project;
}

TodayStep? choosePriorityTodayStep(AppUser user) {
  final completion = profileCompletionPercent(user);
  if (completion < 100) {
    return TodayStep(
      action: TodayStepAction.completeProfile,
      title: 'Complete your profile',
      reason: 'Your profile is $completion% complete.',
      buttonLabel: 'Complete profile',
    );
  }

  for (final skill in masterSkills) {
    if (user.skills.containsKey(skill) &&
        !user.verifiedSkills.containsKey(skill) &&
        hasSkillTest(skill)) {
      return TodayStep(
        action: TodayStepAction.takeTest,
        title: 'Verify $skill',
        reason: '$skill is claimed but has no verified test result yet.',
        buttonLabel: 'Take $skill test',
        skill: skill,
      );
    }
  }

  final role = careerRoles
      .where((candidate) => candidate.title == user.dreamRole)
      .firstOrNull;
  if (role != null) {
    final belowMinimum =
        role.requiredSkills
            .where(
              (requirement) =>
                  (user.verifiedSkills[requirement.skill]?.score ?? 0) <
                  requirement.minScore,
            )
            .toList()
          ..sort((first, second) {
            final scoreOrder = (user.verifiedSkills[first.skill]?.score ?? 0)
                .compareTo(user.verifiedSkills[second.skill]?.score ?? 0);
            if (scoreOrder != 0) {
              return scoreOrder;
            }
            return role.requiredSkills
                .indexOf(first)
                .compareTo(role.requiredSkills.indexOf(second));
          });

    if (belowMinimum.isNotEmpty) {
      final requirement = belowMinimum.first;
      final score = user.verifiedSkills[requirement.skill]?.score ?? 0;
      final canTakeTest = hasSkillTest(requirement.skill);
      return TodayStep(
        action: canTakeTest
            ? TodayStepAction.takeTest
            : TodayStepAction.studyGuide,
        title: canTakeTest
            ? 'Improve ${requirement.skill}'
            : 'Study ${requirement.skill}',
        reason:
            '${requirement.skill} is your weakest skill for ${role.title}: '
            '$score/${requirement.minScore} required.',
        buttonLabel: canTakeTest
            ? 'Take ${requirement.skill} test'
            : 'Open Study Guide',
        skill: requirement.skill,
      );
    }
  }
  return null;
}

TodayStep chooseTodayStep(
  AppUser user, {
  required Set<String> explainedProjectLinks,
}) {
  final priority = choosePriorityTodayStep(user);
  if (priority != null) {
    return priority;
  }

  for (final project in user.projects) {
    if (project.source == 'github' &&
        !explainedProjectLinks.contains(project.link)) {
      return TodayStep(
        action: TodayStepAction.projectViva,
        title: 'Explain an imported project',
        reason: 'A Project Viva can add an “Explained” result for this repo.',
        buttonLabel: 'Take Project Viva',
        project: project,
      );
    }
  }

  if (!user.projects.any((project) => project.source == 'github')) {
    return const TodayStep(
      action: TodayStepAction.importGitHubProject,
      title: 'Import a GitHub project',
      reason: 'Project Viva is available for imported public repositories.',
      buttonLabel: 'Open Profile',
    );
  }

  return const TodayStep(
    action: TodayStepAction.openJobs,
    title: 'Explore matching jobs',
    reason: 'Your profile, role skills, and available project vivas are up to date.',
    buttonLabel: 'View jobs',
  );
}

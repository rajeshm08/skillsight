import '../models/app_user.dart';
import '../models/demo_job.dart';
import 'career_data.dart';

int roleMatchPercent(
  Map<String, VerifiedSkill> verifiedSkills,
  CareerRole role,
) {
  if (role.requiredSkills.isEmpty) {
    return 0;
  }
  final met = role.requiredSkills.where((requirement) {
    final score = verifiedSkills[requirement.skill]?.score ?? 0;
    return score >= requirement.minScore;
  }).length;
  return ((met / role.requiredSkills.length) * 100).round();
}

int demoJobInterestMatchPercent(AppUser user, DemoJob job) {
  var matches = 0;
  if (user.preferredRoles.contains(job.role)) {
    matches++;
  }

  if (user.jobPreference.isEmpty || user.jobPreference == job.type) {
    matches++;
  }
  if (user.preferredLocations.contains(job.location)) {
    matches++;
  }
  return ((matches / 3) * 100).round();
}

int? demoJobSkillMatchPercent(
  Map<String, VerifiedSkill> verifiedSkills,
  DemoJob job,
) {
  if (verifiedSkills.isEmpty || job.requiredSkills.isEmpty) {
    return null;
  }
  final met = job.requiredSkills
      .where((skill) => verifiedSkills.containsKey(skill))
      .length;
  return ((met / job.requiredSkills.length) * 100).round();
}

String nextStudySkill(
  Map<String, VerifiedSkill> verifiedSkills,
  String dreamRole,
) {
  final role = careerRoles.where((item) => item.title == dreamRole).firstOrNull;
  final requirements = role?.requiredSkills ?? careerRoles.first.requiredSkills;
  for (final requirement in requirements) {
    final score = verifiedSkills[requirement.skill]?.score ?? 0;
    if (score < requirement.minScore) {
      return requirement.skill;
    }
  }
  return 'No next skill';
}

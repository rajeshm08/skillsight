import '../models/project.dart';
import '../models/app_user.dart';

class ProjectSkillMatch {
  const ProjectSkillMatch({
    required this.percent,
    required this.matchedSkills,
    required this.missingSkills,
  });

  final int percent;
  final List<String> matchedSkills;
  final List<String> missingSkills;
}

ProjectSkillMatch projectSkillMatch(AppUser user, Project project) {
  final matched = project.requiredSkills
      .where((skill) => user.verifiedSkills.containsKey(skill))
      .toList();
  final missing = project.requiredSkills
      .where((skill) => !user.verifiedSkills.containsKey(skill))
      .toList();
  final percent = project.requiredSkills.isEmpty
      ? 0
      : ((matched.length / project.requiredSkills.length) * 100).round();
  return ProjectSkillMatch(
    percent: percent,
    matchedSkills: matched,
    missingSkills: missing,
  );
}

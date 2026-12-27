import '../models/app_user.dart';

int profileCompletionPercent(AppUser user) {
  final checks = <bool>[
    user.name.isNotEmpty,
    user.phone.isNotEmpty,
    user.city.isNotEmpty,
    user.college.isNotEmpty,
    user.degree.isNotEmpty,
    user.year.isNotEmpty,
    user.cgpa > 0,
    user.skills.isNotEmpty,
    user.certifications.isNotEmpty ||
        user.projects.isNotEmpty ||
        user.languages.isNotEmpty,
    user.preferredRoles.isNotEmpty,
    user.jobPreference.isNotEmpty,
    user.preferredLocations.isNotEmpty,
  ];
  return ((checks.where((check) => check).length / checks.length) * 100)
      .round();
}

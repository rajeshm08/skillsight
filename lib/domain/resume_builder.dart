import '../domain/achievement_proof.dart';
import '../models/app_user.dart';

class ResumeItem {
  const ResumeItem({
    required this.id,
    required this.title,
    this.details = const <String>[],
    this.badge,
    this.qrData,
  });

  final String id;
  final String title;
  final List<String> details;
  final String? badge;
  final String? qrData;
}

class ResumeSection {
  const ResumeSection({
    required this.id,
    required this.title,
    required this.items,
  });

  final String id;
  final String title;
  final List<ResumeItem> items;
}

List<ResumeSection> buildResumeSections({
  required AppUser user,
  Iterable<String> explainedProjectLinks = const <String>[],
  Iterable<AchievementProof> achievements = const <AchievementProof>[],
  String? passportUrl,
}) {
  final sections = <ResumeSection>[];

  void addSection(String id, String title, List<ResumeItem> items) {
    if (items.isNotEmpty) {
      sections.add(ResumeSection(id: id, title: title, items: items));
    }
  }

  String clean(String value) => value.trim();
  ResumeItem fieldItem(String id, String label, String value) =>
      ResumeItem(id: id, title: label, details: <String>[clean(value)]);

  addSection('personal', 'Personal details', <ResumeItem>[
    if (clean(user.name).isNotEmpty) fieldItem('name', 'Name', user.name),
    if (clean(user.email).isNotEmpty) fieldItem('email', 'Email', user.email),
    if (clean(user.phone).isNotEmpty) fieldItem('phone', 'Phone', user.phone),
    if (clean(user.city).isNotEmpty) fieldItem('city', 'City', user.city),
  ]);

  addSection('education', 'Education', <ResumeItem>[
    if (clean(user.degree).isNotEmpty)
      fieldItem('degree', 'Degree', user.degree),
    if (clean(user.college).isNotEmpty)
      fieldItem('college', 'College', user.college),
    if (clean(user.year).isNotEmpty) fieldItem('year', 'Year', user.year),
    if (user.cgpa > 0) fieldItem('cgpa', 'CGPA', user.cgpa.toStringAsFixed(1)),
  ]);

  final verifiedSkills = user.verifiedSkills.values.toList()
    ..sort((first, second) => first.skill.compareTo(second.skill));
  addSection(
    'verified_skills',
    'Verified skills',
    verifiedSkills
        .map(
          (skill) => ResumeItem(
            id: 'verified:${skill.skill}',
            title: skill.skill,
            details: <String>[
              'Score: ${skill.score}/100',
              'Method: ${skill.method}',
            ],
          ),
        )
        .toList(),
  );

  final claimedSkills = user.skills.entries.toList()
    ..sort((first, second) => first.key.compareTo(second.key));
  addSection(
    'claimed_skills',
    'Self-claimed skills',
    claimedSkills
        .where(
          (entry) =>
              entry.key.trim().isNotEmpty &&
              !user.verifiedSkills.containsKey(entry.key),
        )
        .map(
          (entry) => ResumeItem(
            id: 'claimed:${entry.key}',
            title: entry.key.trim(),
            details: entry.value.trim().isEmpty
                ? const <String>[]
                : <String>[entry.value.trim()],
          ),
        )
        .toList(),
  );

  final explainedLinks = explainedProjectLinks.toSet();
  final projects = <ResumeItem>[];
  for (var index = 0; index < user.projects.length; index++) {
    final project = user.projects[index];
    final title = clean(project.title);
    final description = clean(project.desc);
    final link = clean(project.link);
    final visibleTitle = title.isNotEmpty
        ? title
        : description.isNotEmpty
        ? description
        : link;
    if (visibleTitle.isEmpty) {
      continue;
    }
    projects.add(
      ResumeItem(
        id: 'project:$index',
        title: visibleTitle,
        details: <String>[
          if (description.isNotEmpty && description != visibleTitle)
            description,
          if (link.isNotEmpty) 'Link: $link',
        ],
        badge: project.source == 'github' && explainedLinks.contains(link)
            ? 'Explained'
            : null,
      ),
    );
  }
  addSection('projects', 'Projects', projects);

  addSection(
    'certifications',
    'Certifications',
    user.certifications
        .asMap()
        .entries
        .where((entry) => clean(entry.value).isNotEmpty)
        .map(
          (entry) => ResumeItem(
            id: 'certification:${entry.key}',
            title: clean(entry.value),
          ),
        )
        .toList(),
  );

  final sortedAchievements = achievements.toList()
    ..sort((first, second) => second.date.compareTo(first.date));
  addSection(
    'achievements',
    'Achievements',
    sortedAchievements
        .map(
          (achievement) => ResumeItem(
            id: 'achievement:${achievement.id}',
            title: achievement.name,
            details: <String>[
              'Date: ${formatAchievementDate(achievement.date)}',
              'What I did: ${achievement.whatIDid}',
              'Certificate: ${achievement.certificateLink}',
            ],
            badge: 'Self-reported',
          ),
        )
        .toList(),
  );

  addSection(
    'languages',
    'Languages',
    user.languages
        .asMap()
        .entries
        .where((entry) => clean(entry.value).isNotEmpty)
        .map(
          (entry) => ResumeItem(
            id: 'language:${entry.key}',
            title: clean(entry.value),
          ),
        )
        .toList(),
  );

  final activePassportUrl = clean(passportUrl ?? '');
  if (activePassportUrl.isNotEmpty) {
    addSection('passport', 'Skill Passport', <ResumeItem>[
      ResumeItem(
        id: 'passport_qr',
        title: 'Active Skill Passport',
        details: <String>[activePassportUrl],
        qrData: activePassportUrl,
      ),
    ]);
  }

  return sections;
}

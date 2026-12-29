const masterSkills = <String>[
  'JavaScript',
  'HTML & CSS',
  'Python',
  'Flutter/Dart',
  'SQL',
  'React',
  'Firebase',
  'Git',
  'Java',
  'Excel',
  'Figma',
];

const skillsWithTests = <String>{
  'JavaScript',
  'HTML & CSS',
  'Python',
  'Flutter/Dart',
  'SQL',
};

bool hasSkillTest(String skill) => skillsWithTests.contains(skill);

const skillLevels = <String>[
  'Beginner',
  'Intermediate',
  'Advanced',
];

const preferredRoles = <String>[
  'Frontend Developer',
  'Flutter Developer',
  'Python Developer',
  'Data Analyst',
  'Web Developer',
  'Backend Developer',
  'UI/UX Designer',
  'QA Tester',
  'Business Analyst',
  'Full Stack Developer',
];

String skillKey(String name) {
  return name.replaceAll(RegExp(r'[~*/\[\]]'), '_');
}

String skillResultDocumentId(String uid, String skill) {
  final suffix = switch (skill) {
    'JavaScript' => 'javascript',
    'HTML & CSS' => 'html_css',
    'Python' => 'python',
    'Flutter/Dart' => 'Flutter_Dart',
    'SQL' => 'sql',
    _ => skillKey(skill).toLowerCase(),
  };
  return '${uid}_$suffix';
}

String skillDisplayName(String key) {
  return switch (key) {
    'Flutter_Dart' => 'Flutter/Dart',
    'HTML_&_CSS' => 'HTML & CSS',
    _ => key,
  };
}

class CareerRole {
  const CareerRole({
    required this.title,
    required this.requiredSkills,
  });

  final String title;
  final List<CareerSkillRequirement> requiredSkills;
}

class CareerSkillRequirement {
  const CareerSkillRequirement({
    required this.skill,
    required this.minScore,
  });

  final String skill;
  final int minScore;
}

const careerRoles = <CareerRole>[
  CareerRole(
    title: 'Frontend Developer',
    requiredSkills: [
      CareerSkillRequirement(skill: 'JavaScript', minScore: 70),
      CareerSkillRequirement(skill: 'HTML & CSS', minScore: 60),
    ],
  ),
  CareerRole(
    title: 'Flutter Developer',
    requiredSkills: [
      CareerSkillRequirement(skill: 'Flutter/Dart', minScore: 70),
      CareerSkillRequirement(skill: 'JavaScript', minScore: 40),
    ],
  ),
  CareerRole(
    title: 'Data Analyst',
    requiredSkills: [
      CareerSkillRequirement(skill: 'Python', minScore: 70),
      CareerSkillRequirement(skill: 'SQL', minScore: 60),
      CareerSkillRequirement(skill: 'Excel', minScore: 60),
    ],
  ),
];

class StudyGuideEntry {
  const StudyGuideEntry({
    required this.skill,
    required this.learnInOrder,
    required this.docsUrl,
    required this.practiceProject,
    required this.testSkill,
  });

  final String skill;
  final List<String> learnInOrder;
  final String docsUrl;
  final String practiceProject;
  final String? testSkill;
}

const studyGuideEntries = <StudyGuideEntry>[
  StudyGuideEntry(
    skill: 'JavaScript',
    learnInOrder: [
      'Variables and types',
      'Functions and arrays',
      'Objects and async JavaScript',
    ],
    docsUrl: 'https://developer.mozilla.org/docs/Web/JavaScript',
    practiceProject: 'Build a small task manager with local storage.',
    testSkill: 'JavaScript',
  ),
  StudyGuideEntry(
    skill: 'HTML & CSS',
    learnInOrder: [
      'Semantic HTML',
      'The box model and flexbox',
      'Grid and responsive design',
    ],
    docsUrl: 'https://developer.mozilla.org/docs/Web/HTML',
    practiceProject: 'Build a responsive portfolio landing page.',
    testSkill: 'HTML & CSS',
  ),
  StudyGuideEntry(
    skill: 'Python',
    learnInOrder: [
      'Syntax and collections',
      'Functions and modules',
      'Files and simple data processing',
    ],
    docsUrl: 'https://docs.python.org/3/tutorial/',
    practiceProject: 'Build a CSV expense summarizer.',
    testSkill: 'Python',
  ),
  StudyGuideEntry(
    skill: 'Flutter/Dart',
    learnInOrder: [
      'Dart syntax and collections',
      'Flutter widgets and layout',
      'State and navigation',
    ],
    docsUrl: 'https://docs.flutter.dev/',
    practiceProject: 'Build a multi-screen habit tracker.',
    testSkill: 'Flutter/Dart',
  ),
  StudyGuideEntry(
    skill: 'SQL',
    learnInOrder: [
      'SELECT and filtering',
      'Joins',
      'Grouping and aggregate queries',
    ],
    docsUrl: 'https://www.sqlite.org/lang.html',
    practiceProject: 'Design a small orders database and answer reports.',
    testSkill: 'SQL',
  ),
  StudyGuideEntry(
    skill: 'Excel',
    learnInOrder: [
      'Tables and formatting',
      'Lookup and conditional formulas',
      'Pivot tables and charts',
    ],
    docsUrl: 'https://support.microsoft.com/excel',
    practiceProject: 'Build a sales dashboard from a sample dataset.',
    testSkill: null,
  ),
  StudyGuideEntry(
    skill: 'React',
    learnInOrder: [
      'Components and JSX',
      'Props and state',
      'Hooks and routing',
    ],
    docsUrl: 'https://react.dev/learn',
    practiceProject: 'Build a searchable product list.',
    testSkill: null,
  ),
  StudyGuideEntry(
    skill: 'Firebase',
    learnInOrder: [
      'Firebase project setup',
      'Authentication',
      'Firestore data and rules',
    ],
    docsUrl: 'https://firebase.google.com/docs',
    practiceProject: 'Build a simple authenticated notes app.',
    testSkill: null,
  ),
  StudyGuideEntry(
    skill: 'Git',
    learnInOrder: [
      'Repository and commits',
      'Branches',
      'Pull requests and merging',
    ],
    docsUrl: 'https://git-scm.com/doc',
    practiceProject: 'Create a branch, commit changes, and merge a feature.',
    testSkill: null,
  ),
  StudyGuideEntry(
    skill: 'Java',
    learnInOrder: [
      'Syntax and types',
      'Classes and objects',
      'Collections and exceptions',
    ],
    docsUrl: 'https://docs.oracle.com/javase/tutorial/',
    practiceProject: 'Build a console inventory manager.',
    testSkill: null,
  ),
  StudyGuideEntry(
    skill: 'Figma',
    learnInOrder: [
      'Frames and components',
      'Auto layout',
      'Prototyping',
    ],
    docsUrl: 'https://help.figma.com/hc/en-us',
    practiceProject: 'Design and prototype a mobile dashboard.',
    testSkill: null,
  ),
];

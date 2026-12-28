import '../data/skills.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.phone,
    required this.city,
    required this.college,
    required this.degree,
    required this.year,
    required this.cgpa,
    required this.skills,
    required this.certifications,
    required this.projects,
    required this.languages,
    required this.preferredRoles,
    required this.jobPreference,
    required this.preferredLocations,
    required this.verifiedSkills,
    required this.hrVisible,
    required this.onboardingStep,
    required this.onboardingComplete,
    required this.weeklyPlans,
    this.studyGuideProgress =
        const <String, Map<String, StudyGuideTopicProgress>>{},
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final String phone;
  final String city;
  final String college;
  final String degree;
  final String year;
  final double cgpa;
  final Map<String, String> skills;
  final List<String> certifications;
  final List<UserProject> projects;
  final List<String> languages;
  final List<String> preferredRoles;
  final String jobPreference;
  final List<String> preferredLocations;
  final Map<String, VerifiedSkill> verifiedSkills;
  final bool hrVisible;
  final int onboardingStep;
  final bool onboardingComplete;
  final Map<String, String> weeklyPlans;
  final Map<String, Map<String, StudyGuideTopicProgress>> studyGuideProgress;

  List<String> get claimedSkills => skills.keys.toList();

  String get dreamRole => preferredRoles.isEmpty ? '' : preferredRoles.first;

  factory AppUser.fromMap(Map<String, dynamic>? map, String uid) {
    final data = map ?? <String, dynamic>{};
    final rawProjects = data['projects'];
    final rawVerified = data['verifiedSkills'];
    final rawSkills = data['skills'];
    final rawWeeklyPlans = data['weeklyPlans'];
    final rawStudyGuideProgress = data['studyGuideProgress'];

    return AppUser(
      uid: uid,
      name: _string(data['name']),
      email: _string(data['email']),
      role: _string(data['role'], fallback: 'student'),
      phone: _string(data['phone']),
      city: _string(data['city']),
      college: _string(data['college']),
      degree: _string(data['degree']),
      year: _string(data['year']),
      cgpa: _double(data['cgpa']),
      skills: rawSkills is Map
          ? rawSkills.map(
              (key, value) => MapEntry(
                key.toString(),
                value is String ? value : 'Beginner',
              ),
            )
          : <String, String>{},
      certifications: _stringList(data['certifications']),
      projects: rawProjects is List
          ? rawProjects
                .whereType<Map>()
                .map(
                  (project) =>
                      UserProject.fromMap(Map<String, dynamic>.from(project)),
                )
                .toList()
          : <UserProject>[],
      languages: _stringList(data['languages']),
      preferredRoles: _stringList(data['preferredRoles']),
      jobPreference: _string(data['jobPreference']),
      preferredLocations: _stringList(data['preferredLocations']),
      verifiedSkills: rawVerified is Map
          ? rawVerified.map((key, value) {
              final skill = skillDisplayName(key.toString());
              final skillData = value is Map
                  ? Map<String, dynamic>.from(value)
                  : null;
              return MapEntry(skill, VerifiedSkill.fromMap(skillData, skill));
            })
          : <String, VerifiedSkill>{},
      hrVisible: data['hrVisible'] == true,
      onboardingStep: _int(data['onboardingStep']),
      onboardingComplete: data['onboardingComplete'] == true,
      weeklyPlans: rawWeeklyPlans is Map
          ? rawWeeklyPlans.map(
              (key, value) =>
                  MapEntry(key.toString(), value is String ? value : ''),
            )
          : <String, String>{},
      studyGuideProgress: rawStudyGuideProgress is Map
          ? rawStudyGuideProgress.map((skillKey, rawTopics) {
              final skill = skillDisplayName(skillKey.toString());
              final topics = rawTopics is Map
                  ? rawTopics.map((topic, value) {
                      final progress = value is Map
                          ? StudyGuideTopicProgress.fromMap(
                              Map<String, dynamic>.from(value),
                            )
                          : const StudyGuideTopicProgress();
                      return MapEntry(topic.toString(), progress);
                    })
                  : <String, StudyGuideTopicProgress>{};
              return MapEntry(skill, topics);
            })
          : <String, Map<String, StudyGuideTopicProgress>>{},
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'email': email,
      'role': role,
      'phone': phone,
      'city': city,
      'college': college,
      'degree': degree,
      'year': year,
      'cgpa': cgpa,
      'skills': skills,
      'certifications': certifications,
      'projects': projects.map((project) => project.toMap()).toList(),
      'languages': languages,
      'preferredRoles': preferredRoles,
      'jobPreference': jobPreference,
      'preferredLocations': preferredLocations,
      'verifiedSkills': verifiedSkills.map(
        (key, value) => MapEntry(skillKey(key), value.toMap()),
      ),
      'hrVisible': hrVisible,
      'onboardingStep': onboardingStep,
      'onboardingComplete': onboardingComplete,
      'weeklyPlans': weeklyPlans,
      if (studyGuideProgress.isNotEmpty)
        'studyGuideProgress': studyGuideProgress.map(
          (skill, topics) => MapEntry(
            skillKey(skill),
            topics.map((topic, progress) => MapEntry(topic, progress.toMap())),
          ),
        ),
    };
  }

  static String _string(dynamic value, {String fallback = ''}) {
    return value is String && value.isNotEmpty ? value : fallback;
  }

  static double _double(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int _int(dynamic value) {
    if (value is num) {
      return value.round();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) {
      return <String>[];
    }
    return value
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
}

class StudyGuideTopicProgress {
  const StudyGuideTopicProgress({
    this.completedPractices = 0,
    this.lastScore = 0,
    this.recentQuestions = const <String>[],
  });

  final int completedPractices;
  final int lastScore;
  final List<String> recentQuestions;

  factory StudyGuideTopicProgress.fromMap(Map<String, dynamic>? map) {
    final data = map ?? <String, dynamic>{};
    return StudyGuideTopicProgress(
      completedPractices: _progressInt(data['completedPractices']),
      lastScore: _progressInt(data['lastScore']).clamp(0, 100),
      recentQuestions: data['recentQuestions'] is List
          ? (data['recentQuestions'] as List).whereType<String>().toList()
          : const <String>[],
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'completedPractices': completedPractices,
    'lastScore': lastScore,
    'recentQuestions': recentQuestions,
  };

  static int _progressInt(dynamic value) => value is num
      ? value.round().clamp(0, 1000000)
      : int.tryParse(value?.toString() ?? '')?.clamp(0, 1000000) ?? 0;
}

class UserProject {
  const UserProject({
    required this.title,
    required this.desc,
    required this.link,
    this.source = '',
  });

  final String title;
  final String desc;
  final String link;
  final String source;

  factory UserProject.fromMap(Map<String, dynamic>? map) {
    final data = map ?? <String, dynamic>{};
    return UserProject(
      title: data['title'] is String ? data['title'] as String : '',
      desc: data['desc'] is String ? data['desc'] as String : '',
      link: data['link'] is String ? data['link'] as String : '',
      source: data['source'] is String ? data['source'] as String : '',
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'title': title,
      'desc': desc,
      'link': link,
      if (source.isNotEmpty) 'source': source,
    };
  }
}

class VerifiedSkill {
  const VerifiedSkill({
    required this.skill,
    required this.score,
    required this.level,
    required this.method,
  });

  final String skill;
  final int score;
  final String level;
  final String method;

  factory VerifiedSkill.fromMap(Map<String, dynamic>? map, String skill) {
    final data = map ?? <String, dynamic>{};
    final rawScore = data['score'];
    final score = rawScore is num
        ? rawScore.round().clamp(0, 100)
        : int.tryParse(rawScore?.toString() ?? '')?.clamp(0, 100) ?? 0;
    final storedLevel = data['level'];
    final level = storedLevel is String && storedLevel.isNotEmpty
        ? storedLevel
        : _levelForScore(score);
    final storedMethod = data['method'];
    final method = storedMethod is String && storedMethod.isNotEmpty
        ? storedMethod
        : skill == 'JavaScript'
        ? 'practical'
        : 'mcq';

    return VerifiedSkill(
      skill: skill,
      score: score,
      level: level,
      method: method,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{'score': score, 'level': level, 'method': method};
  }

  static String _levelForScore(int score) {
    if (score >= 70) {
      return 'Strong';
    }
    if (score >= 40) {
      return 'Improving';
    }
    return 'Beginner';
  }
}

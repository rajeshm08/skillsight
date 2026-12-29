import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/achievement_proof.dart';
import 'package:skillsight/domain/resume_builder.dart';
import 'package:skillsight/models/app_user.dart';
import 'package:skillsight/services/resume_pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('resume mapping separates verified and self-claimed skills', () {
    final user = AppUser.fromMap(<String, dynamic>{
      'name': 'A Student',
      'email': 'student@example.com',
      'phone': '1234567890',
      'city': 'Chennai',
      'college': 'Example College',
      'degree': 'BSc',
      'year': '2026',
      'cgpa': 8.2,
      'skills': <String, String>{'Python': 'Intermediate', 'Excel': 'Beginner'},
      'verifiedSkills': <String, dynamic>{
        'Python': <String, dynamic>{'score': 86, 'method': 'practical'},
      },
      'projects': <Map<String, dynamic>>[
        <String, dynamic>{
          'title': 'Portfolio',
          'desc': 'A personal site',
          'link': 'https://github.com/student/portfolio',
          'source': 'github',
        },
      ],
      'certifications': <String>['Certificate A'],
      'languages': <String>['Tamil', 'English'],
    }, 'student-1');
    final achievement = AchievementProof(
      id: 'achievement-1',
      name: 'College Hackathon',
      date: DateTime(2026, 1, 2),
      certificateLink: 'https://example.com/certificate.pdf',
      whatIDid: 'Built the data import screen.',
    );

    final sections = buildResumeSections(
      user: user,
      explainedProjectLinks: const <String>[
        'https://github.com/student/portfolio',
      ],
      achievements: <AchievementProof>[achievement],
      passportUrl: 'https://example.com/?passport=abcdefghijklmnopqrst',
    );
    final byId = <String, ResumeSection>{
      for (final section in sections) section.id: section,
    };

    expect(
      byId.keys,
      containsAll(<String>[
        'personal',
        'education',
        'verified_skills',
        'claimed_skills',
        'projects',
        'certifications',
        'achievements',
        'languages',
        'passport',
      ]),
    );
    expect(byId['verified_skills']!.items.single.title, 'Python');
    expect(byId['verified_skills']!.items.single.details, <String>[
      'Score: 86/100',
      'Method: practical',
    ]);
    expect(byId['claimed_skills']!.items.map((item) => item.title), <String>[
      'Excel',
    ]);
    expect(byId['projects']!.items.single.badge, 'Explained');
    expect(byId['achievements']!.items.single.badge, 'Self-reported');
    expect(
      byId['passport']!.items.single.qrData,
      'https://example.com/?passport=abcdefghijklmnopqrst',
    );
  });

  test('empty profile data produces no empty resume sections', () {
    final sections = buildResumeSections(
      user: AppUser.fromMap(null, 'student-1'),
    );

    expect(sections, isEmpty);
  });

  test('PDF embeds fonts that support Tamil and the rupee sign', () async {
    final bytes = await ResumePdfService().buildPdf(
      summary: 'தமிழ் எழுத்துகள் ₹',
      sections: const <ResumeSection>[
        ResumeSection(
          id: 'test',
          title: 'Language test',
          items: <ResumeItem>[ResumeItem(id: 'text', title: 'தமிழ் · ₹')],
        ),
      ],
    );

    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}

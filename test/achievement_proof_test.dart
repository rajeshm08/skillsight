import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/achievement_proof.dart';

void main() {
  group('Achievement proof', () {
    test(
      'accepts only HTTPS certificate links without embedded credentials',
      () {
        expect(
          isValidAchievementCertificateLink(
            'https://certificates.example.org/event/123',
          ),
          isTrue,
        );
        expect(
          isValidAchievementCertificateLink('http://example.org/certificate'),
          isFalse,
        );
        expect(
          isValidAchievementCertificateLink(
            'https://user:password@example.org/certificate',
          ),
          isFalse,
        );
        expect(isValidAchievementCertificateLink('not a link'), isFalse);
        expect(
          isValidAchievementCertificateLink('https://example.org'),
          isFalse,
        );
      },
    );

    test('parses the student-reported achievement fields', () {
      final date = DateTime.utc(2026, 10, 3);
      final proof = AchievementProof.fromMap('proof-id', {
        'name': 'Regional Hackathon',
        'date': Timestamp.fromDate(date),
        'certificateLink': 'https://certificates.example.org/entry/123',
        'whatIDid': 'Built the import flow.',
      });

      expect(proof.id, 'proof-id');
      expect(proof.name, 'Regional Hackathon');
      expect(proof.date.isAtSameMomentAs(date), isTrue);
      expect(proof.certificateLink, contains('https://'));
      expect(proof.whatIDid, 'Built the import flow.');
      expect(formatAchievementDate(proof.date), '2026-10-03');
    });

    test('rejects malformed proof records', () {
      expect(
        () => AchievementProof.fromMap('bad', {
          'name': 'Contest',
          'date': DateTime.utc(2026, 1, 1),
          'certificateLink': 'http://example.org/certificate',
          'whatIDid': 'Built a project.',
        }),
        throwsFormatException,
      );
      expect(
        () => AchievementProof.fromMap('bad', {
          'name': 'Contest',
          'date': DateTime.utc(2026, 1, 1),
          'certificateLink': 'https://example.org/certificate',
          'whatIDid': 'Built a project.',
          'phone': 'private',
        }),
        throwsFormatException,
      );
    });
  });
}

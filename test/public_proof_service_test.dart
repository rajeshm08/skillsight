import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/services/public_proof_service.dart';

void main() {
  group('Public Proof Card data', () {
    const proof = PublicProof(
      name: 'Ada Student',
      skill: 'Python',
      score: 82,
      level: 'Strong',
      insights: ['Reached 4/5 tests after 2 attempts.'],
    );

    test('contains only the fields intended for public sharing', () {
      final map = proof.toMap();

      expect(map.keys.toSet(), {'name', 'skill', 'score', 'level', 'insights'});
      final restored = PublicProof.fromMap(map);
      expect(restored.score, 82);
      expect(restored.method, isNull);
      expect(restored.testDate, isNull);
      expect(restored.proctoringMode, isNull);
      expect(restored.proctorWarnings, isNull);
    });

    test('round-trips optional verification and proctoring details', () {
      final testDate = DateTime.utc(2026, 12, 28, 10, 30);
      final proofWithMetadata = PublicProof(
        name: proof.name,
        skill: proof.skill,
        score: proof.score,
        level: proof.level,
        insights: proof.insights,
        method: 'practical',
        testDate: testDate,
        proctoringMode: 'camera_and_tab',
        proctorWarnings: 1,
      );

      final map = proofWithMetadata.toMap();
      final restored = PublicProof.fromMap(map);

      expect(map.keys.toSet(), {
        'name',
        'skill',
        'score',
        'level',
        'insights',
        'method',
        'testDate',
        'proctoringMode',
        'proctorWarnings',
      });
      expect(restored.method, 'practical');
      expect(restored.testDate!.isAtSameMomentAs(testDate), isTrue);
      expect(restored.proctoringMode, 'camera_and_tab');
      expect(restored.proctorWarnings, 1);
    });

    test('rejects unexpected or malformed public fields', () {
      expect(
        () => PublicProof.fromMap({...proof.toMap(), 'email': 'private@test'}),
        throwsFormatException,
      );
      expect(
        () => PublicProof.fromMap({...proof.toMap(), 'score': '82'}),
        throwsFormatException,
      );
      expect(
        () => PublicProof.fromMap({...proof.toMap(), 'method': 'unverified'}),
        throwsFormatException,
      );
      expect(
        () => PublicProof.fromMap({
          ...proof.toMap(),
          'proctoringMode': 'camera_only',
        }),
        throwsFormatException,
      );
    });

    test('accepts only Firestore auto-ID shaped proof links', () {
      expect(
        PublicProofService.isValidProofId(List.filled(20, 'a').join()),
        isTrue,
      );
      expect(PublicProofService.isValidProofId('short'), isFalse);
      expect(PublicProofService.isValidProofId('../users'), isFalse);
    });

    test('removes dynamic test-case labels from public insight lines', () {
      expect(
        sanitizePublicProofInsights([
          'Next to improve: private@example.com (longest outstanding case).',
          'Reached 4/5 tests after 2 attempts.',
          'print(secret_code)',
        ]),
        [
          'Next to improve: a failing test case remains.',
          'Reached 4/5 tests after 2 attempts.',
        ],
      );
    });

    test('keeps generated outcome, error, stuck and progress insights', () {
      const lines = [
        'Solved in 2 attempts, 1 min.',
        'Errors: Fixed a syntax error in the next run.',
        'Where stuck: no increase for 2 runs, 2 min.',
        'Next to improve: pass more tests (2/3).',
      ];

      expect(sanitizePublicProofInsights(lines), lines);
    });

    test('keeps the static insight for MCQ results without practical runs', () {
      expect(
        sanitizePublicProofInsights([
          'Not enough saved runs for insights yet.',
        ]),
        ['Not enough saved runs for insights yet.'],
      );
    });

    test('hides the Where stuck line when every run made progress', () {
      expect(
        sanitizePublicProofInsights([
          'Where stuck: every run increased passed tests.',
          'Solved in 2 attempts, 1 min.',
        ]),
        ['Solved in 2 attempts, 1 min.'],
      );
    });
  });
}

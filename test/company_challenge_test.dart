import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillsight/domain/company_challenge.dart';

void main() {
  test('accepts public GitHub repository URLs only', () {
    expect(
      isValidPublicChallengeRepoLink('https://github.com/owner/repository'),
      isTrue,
    );
    expect(
      isValidPublicChallengeRepoLink(
        'https://github.com/owner/repository?token=secret',
      ),
      isFalse,
    );
    expect(
      isValidPublicChallengeRepoLink(
        'https://user:password@github.com/owner/repository',
      ),
      isFalse,
    );
    expect(
      isValidPublicChallengeRepoLink(
        'https://github.com/owner/repository/tree/main',
      ),
      isFalse,
    );
  });

  test('parses student submission and optional HR review state', () {
    final createdAt = Timestamp.fromDate(DateTime.utc(2026, 12, 29));
    final reviewedAt = Timestamp.fromDate(DateTime.utc(2026, 12, 30));
    final submission = ChallengeSubmission.fromMap({
      'studentId': 'student-1',
      'studentVisible': true,
      'explanation': 'I would build the dashboard and test its data flows.',
      'repoLink': 'https://github.com/student/project',
      'createdAt': createdAt,
      'reviewStatus': 'Shortlisted',
      'reviewedAt': reviewedAt,
    });

    expect(submission.studentId, 'student-1');
    expect(submission.reviewStatus, 'Shortlisted');
    expect(submission.reviewedAt, reviewedAt.toDate());
  });

  test('rejects malformed and unexpected submission data', () {
    final submission = {
      'studentId': 'student-1',
      'studentVisible': true,
      'explanation': 'A valid explanation of the proposed work.',
      'repoLink': 'https://github.com/student/project',
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 29)),
    };

    expect(
      () => ChallengeSubmission.fromMap({...submission, 'email': 'private'}),
      throwsFormatException,
    );
    expect(
      () => ChallengeSubmission.fromMap({
        ...submission,
        'reviewStatus': 'Winner',
        'reviewedAt': Timestamp.fromDate(DateTime.utc(2026, 12, 30)),
      }),
      throwsFormatException,
    );
    expect(
      () =>
          ChallengeSubmission.fromMap({...submission, 'explanation': 'Short'}),
      throwsFormatException,
    );
  });
}

import 'package:cloud_firestore/cloud_firestore.dart';

import 'project_viva.dart';

bool isValidPublicChallengeRepoLink(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      uri.userInfo.isNotEmpty ||
      uri.port != 443 ||
      uri.hasQuery ||
      uri.hasFragment) {
    return false;
  }
  try {
    parseGitHubRepositoryLink(value);
    return true;
  } on FormatException {
    return false;
  }
}

class ChallengeSubmission {
  const ChallengeSubmission({
    required this.studentId,
    required this.explanation,
    required this.repoLink,
    this.reviewStatus,
    this.reviewedAt,
  });

  final String studentId;
  final String explanation;
  final String repoLink;
  final String? reviewStatus;
  final DateTime? reviewedAt;

  factory ChallengeSubmission.fromMap(Map<String, dynamic> data) {
    const requiredKeys = {
      'studentId',
      'studentVisible',
      'explanation',
      'repoLink',
      'createdAt',
    };
    const allowedKeys = {...requiredKeys, 'reviewStatus', 'reviewedAt'};
    final reviewStatus = data['reviewStatus'];
    final rawReviewedAt = data['reviewedAt'];
    final reviewedAt = rawReviewedAt is Timestamp
        ? rawReviewedAt.toDate()
        : rawReviewedAt is DateTime
        ? rawReviewedAt
        : null;
    final studentId = data['studentId'];
    final studentVisible = data['studentVisible'];
    final explanation = data['explanation'];
    final repoLink = data['repoLink'];
    final createdAt = data['createdAt'];
    if (!data.keys.toSet().containsAll(requiredKeys) ||
        data.keys.toSet().difference(allowedKeys).isNotEmpty ||
        studentId is! String ||
        studentId.trim().isEmpty ||
        studentVisible != true ||
        explanation is! String ||
        explanation.trim().length < 10 ||
        explanation.length > 1000 ||
        repoLink is! String ||
        !isValidPublicChallengeRepoLink(repoLink) ||
        createdAt is! Timestamp ||
        (reviewStatus != null &&
            reviewStatus != 'Reviewed' &&
            reviewStatus != 'Shortlisted') ||
        (rawReviewedAt != null && reviewedAt == null) ||
        (reviewStatus != null && reviewedAt == null)) {
      throw const FormatException('Challenge submission data is invalid.');
    }

    return ChallengeSubmission(
      studentId: studentId,
      explanation: explanation,
      repoLink: repoLink,
      reviewStatus: reviewStatus is String ? reviewStatus : null,
      reviewedAt: reviewedAt,
    );
  }
}

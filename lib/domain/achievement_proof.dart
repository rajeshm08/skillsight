import 'package:cloud_firestore/cloud_firestore.dart';

class AchievementProofDraft {
  const AchievementProofDraft({
    required this.name,
    required this.date,
    required this.certificateLink,
    required this.whatIDid,
  });

  final String name;
  final DateTime date;
  final String certificateLink;
  final String whatIDid;
}

class AchievementProof {
  const AchievementProof({
    required this.id,
    required this.name,
    required this.date,
    required this.certificateLink,
    required this.whatIDid,
  });

  final String id;
  final String name;
  final DateTime date;
  final String certificateLink;
  final String whatIDid;

  factory AchievementProof.fromMap(String id, Map<String, dynamic> data) {
    const expectedKeys = {'name', 'date', 'certificateLink', 'whatIDid'};
    if (!data.keys.toSet().containsAll(expectedKeys) ||
        data.keys.toSet().difference(expectedKeys).isNotEmpty) {
      throw const FormatException('Invalid achievement proof fields.');
    }
    final name = data['name'];
    final rawDate = data['date'];
    final date = rawDate is Timestamp
        ? rawDate.toDate()
        : rawDate is DateTime
        ? rawDate
        : null;
    final certificateLink = data['certificateLink'];
    final whatIDid = data['whatIDid'];
    if (name is! String ||
        name.trim().isEmpty ||
        date == null ||
        certificateLink is! String ||
        !isValidAchievementCertificateLink(certificateLink) ||
        whatIDid is! String ||
        whatIDid.trim().isEmpty) {
      throw const FormatException('Invalid achievement proof.');
    }
    return AchievementProof(
      id: id,
      name: name,
      date: date,
      certificateLink: certificateLink,
      whatIDid: whatIDid,
    );
  }
}

bool isValidAchievementCertificateLink(String value) {
  final uri = Uri.tryParse(value.trim());
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.path.isNotEmpty &&
      uri.userInfo.isEmpty &&
      value.trim().length <= 1000;
}

String formatAchievementDate(DateTime date) {
  final localDate = date.toLocal();
  final month = localDate.month.toString().padLeft(2, '0');
  final day = localDate.day.toString().padLeft(2, '0');
  return '${localDate.year}-$month-$day';
}

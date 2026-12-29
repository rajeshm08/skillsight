import 'package:cloud_firestore/cloud_firestore.dart';

class GrowthAttempt {
  const GrowthAttempt({
    required this.skill,
    required this.score,
    required this.date,
  });

  final String skill;
  final int score;
  final DateTime date;

  factory GrowthAttempt.fromMap(Map<String, dynamic> data) {
    final skill = data['skill'];
    final score = data['score'];
    final rawDate = data['date'];
    final date = rawDate is Timestamp
        ? rawDate.toDate()
        : rawDate is DateTime
        ? rawDate
        : null;
    if (skill is! String ||
        skill.trim().isEmpty ||
        score is! int ||
        score < 0 ||
        score > 100 ||
        date == null) {
      throw const FormatException('Invalid growth history record.');
    }
    return GrowthAttempt(skill: skill, score: score, date: date);
  }
}

Map<String, List<GrowthAttempt>> groupGrowthAttempts(
  Iterable<GrowthAttempt> attempts,
) {
  final grouped = <String, List<GrowthAttempt>>{};
  for (final attempt in attempts) {
    grouped.putIfAbsent(attempt.skill, () => <GrowthAttempt>[]).add(attempt);
  }
  for (final entries in grouped.values) {
    entries.sort((first, second) => first.date.compareTo(second.date));
  }
  return grouped;
}

String formatGrowthDate(DateTime date) {
  final localDate = date.toLocal();
  final month = localDate.month.toString().padLeft(2, '0');
  final day = localDate.day.toString().padLeft(2, '0');
  return '${localDate.year}-$month-$day';
}

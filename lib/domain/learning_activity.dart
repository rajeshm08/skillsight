import 'growth_timeline.dart';

enum LearningActivityType {
  studyPractice,
  skillTest,
  reverseViva,
  beyondCoding,
  projectViva,
}

extension LearningActivityTypeDetails on LearningActivityType {
  String get key => switch (this) {
    LearningActivityType.studyPractice => 'studyPractice',
    LearningActivityType.skillTest => 'skillTest',
    LearningActivityType.reverseViva => 'reverseViva',
    LearningActivityType.beyondCoding => 'beyondCoding',
    LearningActivityType.projectViva => 'projectViva',
  };

  String get label => switch (this) {
    LearningActivityType.studyPractice => 'Study practice',
    LearningActivityType.skillTest => 'Skill tests',
    LearningActivityType.reverseViva => 'Reverse Viva',
    LearningActivityType.beyondCoding => 'Beyond Coding',
    LearningActivityType.projectViva => 'Project Viva',
  };
}

class LearningActivityDay {
  const LearningActivityDay({required this.date, required this.counts});

  final DateTime date;
  final Map<LearningActivityType, int> counts;

  int get total => counts.values.fold<int>(0, (sum, count) => sum + count);

  factory LearningActivityDay.fromMap(
    String dateKey,
    Map<String, dynamic> data,
  ) {
    final date = DateTime.tryParse(dateKey);
    if (date == null || _dateKey(date) != dateKey || data['date'] != dateKey) {
      throw FormatException('Invalid activity date: $dateKey');
    }
    final counts = <LearningActivityType, int>{};
    for (final type in LearningActivityType.values) {
      final count = data[type.key];
      if (count is! int || count < 0) {
        throw FormatException('Invalid ${type.key} activity count.');
      }
      counts[type] = count;
    }
    return LearningActivityDay(date: date, counts: counts);
  }
}

class LearningActivitySummary {
  const LearningActivitySummary({
    required this.days,
    required this.activeDays,
    required this.currentStreak,
    required this.totals,
  });

  final List<LearningActivityDay> days;
  final int activeDays;
  final int currentStreak;
  final Map<LearningActivityType, int> totals;

  factory LearningActivitySummary.fromDays(
    Iterable<LearningActivityDay> input, {
    required DateTime today,
  }) {
    final days = input.toList()..sort((a, b) => a.date.compareTo(b.date));
    final totals = <LearningActivityType, int>{
      for (final type in LearningActivityType.values) type: 0,
    };
    for (final day in days) {
      for (final type in LearningActivityType.values) {
        totals[type] = totals[type]! + day.counts[type]!;
      }
    }
    final activeDates = days
        .where((day) => day.total > 0)
        .map((day) => _dateKey(day.date))
        .toSet();
    return LearningActivitySummary(
      days: days,
      activeDays: activeDates.length,
      currentStreak: _currentStreak(activeDates, today),
      totals: totals,
    );
  }

  int countOn(DateTime date) {
    final key = _dateKey(date);
    for (final day in days) {
      if (_dateKey(day.date) == key) {
        return day.total;
      }
    }
    return 0;
  }
}

DateTime learningActivityStart(DateTime today) {
  return DateTime(today.year, today.month - 5, 1);
}

String learningActivityDateKey(DateTime date) => _dateKey(date);

List<LearningActivityDay> mergeLearningActivityDays({
  required Iterable<LearningActivityDay> recordedDays,
  required Iterable<GrowthAttempt> scoreHistory,
  required DateTime fromDate,
  required DateTime throughDate,
}) {
  final firstDateKey = _dateKey(fromDate);
  final lastDateKey = _dateKey(throughDate);
  final countsByDate = <String, Map<String, int>>{};

  Map<String, int> countsFor(String dateKey) {
    return countsByDate.putIfAbsent(
      dateKey,
      () => <String, int>{
        for (final type in LearningActivityType.values) type.key: 0,
      },
    );
  }

  for (final day in recordedDays) {
    final dateKey = _dateKey(day.date);
    if (dateKey.compareTo(firstDateKey) < 0 ||
        dateKey.compareTo(lastDateKey) > 0) {
      continue;
    }
    final counts = countsFor(dateKey);
    for (final type in LearningActivityType.values) {
      // Saved score history is authoritative for skill tests, including tests
      // recorded before Learning Activity; this prevents counting them twice.
      counts[type.key] = type == LearningActivityType.skillTest
          ? 0
          : day.counts[type]!;
    }
  }

  for (final attempt in scoreHistory) {
    final date = attempt.date.toLocal();
    final dateKey = _dateKey(date);
    if (dateKey.compareTo(firstDateKey) < 0 ||
        dateKey.compareTo(lastDateKey) > 0) {
      continue;
    }
    final counts = countsFor(dateKey);
    counts[LearningActivityType.skillTest.key] =
        counts[LearningActivityType.skillTest.key]! + 1;
  }

  final days =
      countsByDate.entries
          .where((entry) => entry.value.values.any((count) => count > 0))
          .map(
            (entry) => LearningActivityDay(
              date: DateTime.parse(entry.key),
              counts: <LearningActivityType, int>{
                for (final type in LearningActivityType.values)
                  type: entry.value[type.key]!,
              },
            ),
          )
          .toList()
        ..sort((first, second) => first.date.compareTo(second.date));
  return days;
}

int _currentStreak(Set<String> activeDates, DateTime today) {
  var cursor = DateTime(today.year, today.month, today.day);
  if (!activeDates.contains(_dateKey(cursor))) {
    cursor = cursor.subtract(const Duration(days: 1));
  }
  var streak = 0;
  while (activeDates.contains(_dateKey(cursor))) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

String _dateKey(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

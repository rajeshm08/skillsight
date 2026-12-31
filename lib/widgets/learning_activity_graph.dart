// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../domain/learning_activity.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';

const _activityCellGap = 3.0;

class LearningActivityGraph extends StatelessWidget {
  const LearningActivityGraph({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final start = learningActivityStart(today);
    late final Stream<QuerySnapshot<Map<String, dynamic>>> activityStream;
    try {
      activityStream = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('learningActivity')
          .where('date', isGreaterThanOrEqualTo: learningActivityDateKey(start))
          .where('date', isLessThanOrEqualTo: learningActivityDateKey(today))
          .orderBy('date')
          .snapshots();
    } on FirebaseException catch (error) {
      return SectionCard(
        title: 'Learning activity',
        child: Text(
          'Unable to load learning activity: ${error.message ?? error.code}',
        ),
      );
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: activityStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return SectionCard(
            title: 'Learning activity',
            child: Text('Unable to load learning activity: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const SectionCard(
            title: 'Learning activity',
            child: LinearProgressIndicator(),
          );
        }
        try {
          final days = snapshot.data!.docs
              .map((doc) => LearningActivityDay.fromMap(doc.id, doc.data()))
              .toList();
          final summary = LearningActivitySummary.fromDays(days, today: today);
          return SectionCard(
            title: 'Learning activity',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _activityCalendar(context, summary, today, start),
                const SizedBox(height: 12),
                Text(
                  '${summary.activeDays} active days · '
                  '${summary.currentStreak} day current streak',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: LearningActivityType.values
                      .map(
                        (type) => Chip(
                          label: Text('${type.label}: ${summary.totals[type]}'),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
                Text(
                  'Shows learning effort, not skill level',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          );
        } on FormatException catch (error) {
          return SectionCard(
            title: 'Learning activity',
            child: Text(
              'Unable to display learning activity: ${error.message}',
            ),
          );
        }
      },
    );
  }

  Widget _activityCalendar(
    BuildContext context,
    LearningActivitySummary summary,
    DateTime today,
    DateTime visibleStart,
  ) {
    final calendarStart = visibleStart.subtract(
      Duration(days: visibleStart.weekday % 7),
    );
    final calendarEnd = today.add(Duration(days: 6 - (today.weekday % 7)));
    final weekCount = (calendarEnd.difference(calendarStart).inDays + 1) ~/ 7;
    final counts = <String, int>{
      for (final day in summary.days)
        learningActivityDateKey(day.date): day.total,
    };
    final weekdayLabels = <String>['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    final months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    const cellSize = 12.0;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(width: 22),
              for (var week = 0; week < weekCount; week++)
                SizedBox(
                  width: cellSize + _activityCellGap,
                  child: _monthLabel(calendarStart, week, months, context),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  for (var weekday = 0; weekday < 7; weekday++)
                    SizedBox(
                      height: cellSize + _activityCellGap,
                      width: 22,
                      child: Center(
                        child: Text(
                          weekday.isOdd ? '' : weekdayLabels[weekday],
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppColors.muted, fontSize: 9),
                        ),
                      ),
                    ),
                ],
              ),
              for (var week = 0; week < weekCount; week++)
                Padding(
                  padding: const EdgeInsets.only(right: _activityCellGap),
                  child: Column(
                    children: [
                      for (var weekday = 0; weekday < 7; weekday++)
                        _activityCell(
                          context,
                          calendarStart.add(Duration(days: week * 7 + weekday)),
                          visibleStart,
                          today,
                          counts,
                          cellSize,
                        ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const SizedBox(width: 22),
              Text(
                'Less',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(width: 5),
              for (
                var level = 0;
                level < AppColors.activityLevels.length;
                level++
              )
                Container(
                  width: cellSize,
                  height: cellSize,
                  margin: const EdgeInsets.only(right: _activityCellGap),
                  decoration: BoxDecoration(
                    color: AppColors.activityLevels[level],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              Text(
                'More',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _monthLabel(
    DateTime calendarStart,
    int week,
    List<String> months,
    BuildContext context,
  ) {
    DateTime? firstOfMonth;
    for (var weekday = 0; weekday < 7; weekday++) {
      final date = calendarStart.add(Duration(days: week * 7 + weekday));
      if (date.day == 1) {
        firstOfMonth = date;
        break;
      }
    }
    return Text(
      firstOfMonth == null ? '' : months[firstOfMonth.month - 1],
      maxLines: 1,
      overflow: TextOverflow.clip,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: AppColors.muted),
    );
  }

  Widget _activityCell(
    BuildContext context,
    DateTime date,
    DateTime visibleStart,
    DateTime today,
    Map<String, int> counts,
    double size,
  ) {
    final isVisible = !date.isBefore(visibleStart) && !date.isAfter(today);
    if (!isVisible) {
      return SizedBox(width: size, height: size + _activityCellGap);
    }
    final count = counts[learningActivityDateKey(date)] ?? 0;
    final level = count == 0
        ? 0
        : count == 1
        ? 1
        : count <= 3
        ? 2
        : count <= 5
        ? 3
        : 4;
    final color = AppColors.activityLevels[level];
    final label =
        '${_formatDate(date)} · $count '
        '${count == 1 ? 'activity' : 'activities'}';
    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        child: Container(
          width: size,
          height: size,
          margin: const EdgeInsets.only(bottom: _activityCellGap),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

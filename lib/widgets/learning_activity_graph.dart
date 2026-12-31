// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../domain/growth_timeline.dart';
import '../domain/learning_activity.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';

const _activityCellGap = 3.0;

class LearningActivityGraph extends StatefulWidget {
  const LearningActivityGraph({
    super.key,
    required this.uid,
    this.onOpenStudyGuide,
    this.showSample = false,
    this.isHrView = false,
    @visibleForTesting this.daysStream,
    @visibleForTesting this.scoreHistoryStream,
  });

  final String uid;
  final VoidCallback? onOpenStudyGuide;
  final bool showSample;
  final bool isHrView;
  @visibleForTesting
  final Stream<List<LearningActivityDay>>? daysStream;
  @visibleForTesting
  final Stream<List<GrowthAttempt>>? scoreHistoryStream;

  @override
  State<LearningActivityGraph> createState() => _LearningActivityGraphState();
}

class _LearningActivityGraphState extends State<LearningActivityGraph> {
  bool _showSample = false;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final start = learningActivityStart(today);
    late final Stream<List<LearningActivityDay>> activityStream;
    late final Stream<List<GrowthAttempt>> scoreHistoryStream;
    try {
      activityStream =
          widget.daysStream ??
          FirebaseFirestore.instance
              .collection('users')
              .doc(widget.uid)
              .collection('learningActivity')
              .where(
                'date',
                isGreaterThanOrEqualTo: learningActivityDateKey(start),
              )
              .where(
                'date',
                isLessThanOrEqualTo: learningActivityDateKey(today),
              )
              .orderBy('date')
              .snapshots()
              .map(
                (snapshot) => snapshot.docs
                    .map(
                      (doc) => LearningActivityDay.fromMap(doc.id, doc.data()),
                    )
                    .toList(),
              );
      scoreHistoryStream =
          widget.scoreHistoryStream ??
          FirebaseFirestore.instance
              .collection('skillGrowth')
              .doc(widget.uid)
              .collection('attempts')
              .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
              .where(
                'date',
                isLessThan: Timestamp.fromDate(
                  DateTime(today.year, today.month, today.day + 1),
                ),
              )
              .orderBy('date')
              .snapshots()
              .map(
                (snapshot) => snapshot.docs
                    .map((doc) => GrowthAttempt.fromMap(doc.data()))
                    .toList(),
              );
    } on FirebaseException catch (error) {
      return SectionCard(
        title: 'Learning activity',
        child: Text(
          'Unable to load learning activity: ${error.message ?? error.code}',
        ),
      );
    }
    return StreamBuilder<List<LearningActivityDay>>(
      stream: activityStream,
      builder: (context, activitySnapshot) {
        if (activitySnapshot.hasError) {
          return SectionCard(
            title: 'Learning activity',
            child: Text(
              'Unable to load learning activity: ${activitySnapshot.error}',
            ),
          );
        }
        if (!activitySnapshot.hasData) {
          return const SectionCard(
            title: 'Learning activity',
            child: LinearProgressIndicator(),
          );
        }
        return StreamBuilder<List<GrowthAttempt>>(
          stream: scoreHistoryStream,
          builder: (context, historySnapshot) {
            if (historySnapshot.hasError) {
              return SectionCard(
                title: 'Learning activity',
                child: Text(
                  'Unable to load saved test history: ${historySnapshot.error}',
                ),
              );
            }
            if (!historySnapshot.hasData) {
              return const SectionCard(
                title: 'Learning activity',
                child: LinearProgressIndicator(),
              );
            }
            return _buildActivity(
              context,
              recordedDays: activitySnapshot.data!,
              scoreHistory: historySnapshot.data!,
              today: today,
              start: start,
            );
          },
        );
      },
    );
  }

  Widget _buildActivity(
    BuildContext context, {
    required List<LearningActivityDay> recordedDays,
    required List<GrowthAttempt> scoreHistory,
    required DateTime today,
    required DateTime start,
  }) {
    final days = mergeLearningActivityDays(
      recordedDays: recordedDays,
      scoreHistory: scoreHistory,
      fromDate: start,
      throughDate: today,
    );
    final summary = LearningActivitySummary.fromDays(days, today: today);
    if (summary.activeDays == 0) {
      return _emptyActivity(context, today, start);
    }
    return SectionCard(
      title: 'Learning activity',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _activityCalendar(context, _countsByDate(summary.days), today, start),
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
  }

  Widget _emptyActivity(
    BuildContext context,
    DateTime today,
    DateTime visibleStart,
  ) {
    final isHrView = widget.isHrView;
    return SectionCard(
      title: 'Learning activity',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isHrView
                ? 'No learning activity recorded yet.'
                : 'No activity yet. Finish one practice to start your streak.',
          ),
          if (!isHrView) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (widget.onOpenStudyGuide != null)
                  FilledButton.icon(
                    onPressed: widget.onOpenStudyGuide,
                    icon: const Icon(Icons.menu_book_outlined),
                    label: const Text('Study Guide'),
                  ),
                if (widget.showSample)
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _showSample = !_showSample;
                      });
                    },
                    icon: Icon(
                      _showSample
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    label: Text(_showSample ? 'Hide sample' : 'See sample'),
                  ),
              ],
            ),
          ],
          if (_showSample && widget.showSample && !isHrView) ...[
            const SizedBox(height: 16),
            Text(
              'Sample, not your data',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            _activityCalendar(
              context,
              _sampleCounts(today, visibleStart),
              today,
              visibleStart,
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Shows learning effort, not skill level',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Map<String, int> _countsByDate(Iterable<LearningActivityDay> days) {
    return <String, int>{
      for (final day in days) learningActivityDateKey(day.date): day.total,
    };
  }

  Map<String, int> _sampleCounts(DateTime today, DateTime visibleStart) {
    final counts = <String, int>{};
    final dayCount = today.difference(visibleStart).inDays + 1;
    for (var offset = 0; offset < dayCount; offset++) {
      if (offset % 4 == 0 || offset % 9 == 2) {
        final date = today.subtract(Duration(days: offset));
        counts[learningActivityDateKey(date)] = offset % 6 + 1;
      }
    }
    return counts;
  }

  Widget _activityCalendar(
    BuildContext context,
    Map<String, int> counts,
    DateTime today,
    DateTime visibleStart,
  ) {
    final calendarStart = visibleStart.subtract(
      Duration(days: visibleStart.weekday % 7),
    );
    final calendarEnd = today.add(Duration(days: 6 - (today.weekday % 7)));
    final weekCount = (calendarEnd.difference(calendarStart).inDays + 1) ~/ 7;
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

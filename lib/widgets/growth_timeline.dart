// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../domain/growth_timeline.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';
import 'page_state.dart';

class GrowthTimeline extends StatefulWidget {
  const GrowthTimeline({super.key, required this.uid, this.isHrView = false});

  final String uid;
  final bool isHrView;

  @override
  State<GrowthTimeline> createState() => _GrowthTimelineState();
}

class _GrowthTimelineState extends State<GrowthTimeline> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _attempts;

  @override
  void initState() {
    super.initState();
    _watchAttempts();
  }

  @override
  void didUpdateWidget(covariant GrowthTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _watchAttempts();
    }
  }

  void _watchAttempts() {
    _attempts = FirebaseFirestore.instance
        .collection('skillGrowth')
        .doc(widget.uid)
        .collection('attempts')
        .orderBy('date')
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _attempts,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SectionCard(
            title: 'Growth timeline',
            child: LinearProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          logPageError('Growth timeline', snapshot.error!, snapshot.stackTrace);
          return SectionCard(
            title: 'Growth timeline',
            child: ErrorState(
              message: 'Unable to load this growth history.',
              onRetry: () => setState(_watchAttempts),
            ),
          );
        }

        try {
          final attempts = (snapshot.data?.docs ?? [])
              .map((document) => GrowthAttempt.fromMap(document.data()))
              .toList();
          return GrowthTimelineContent(
            attempts: attempts,
            isHrView: widget.isHrView,
          );
        } on FormatException catch (error, stackTrace) {
          logPageError('Growth timeline data', error, stackTrace);
          return const SectionCard(
            title: 'Growth timeline',
            child: ErrorState(message: 'Growth history contains invalid data.'),
          );
        }
      },
    );
  }
}

class GrowthTimelineContent extends StatelessWidget {
  const GrowthTimelineContent({
    super.key,
    required this.attempts,
    this.isHrView = false,
  });

  final List<GrowthAttempt> attempts;
  final bool isHrView;

  @override
  Widget build(BuildContext context) {
    final series = groupGrowthAttempts(attempts);
    if (series.isEmpty) {
      return const SectionCard(
        title: 'Growth timeline',
        child: Text('No recorded test attempts yet.'),
      );
    }

    return SectionCard(
      title: 'Growth timeline',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: series.entries.map((entry) {
          final points = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.key, style: Theme.of(context).textTheme.titleMedium),
                if (points.length == 1)
                  Text(
                    'One recorded attempt: ${points.single.score}/100 '
                    'on ${formatGrowthDate(points.single.date)}.',
                  )
                else ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: isHrView
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(
                        height: 120,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [Text('100'), Text('50'), Text('0')],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Semantics(
                          label:
                              '${entry.key} score timeline, '
                              '${points.length} recorded attempts',
                          child: SizedBox(
                            height: 120,
                            child: CustomPaint(
                              painter: _GrowthChartPainter(points),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: points
                        .map(
                          (point) => Text(
                            '${formatGrowthDate(point.date)}: '
                            '${point.score}/100',
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _GrowthChartPainter extends CustomPainter {
  _GrowthChartPainter(this.points);

  final List<GrowthAttempt> points;

  @override
  void paint(Canvas canvas, Size size) {
    const horizontalInset = 4.0;
    final chartWidth = size.width - horizontalInset * 2;
    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    final linePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final pointPaint = Paint()
      ..color = linePaint.color
      ..style = PaintingStyle.fill;

    for (final score in [0, 50, 100]) {
      final y = size.height - score / 100 * size.height;
      canvas.drawLine(
        Offset(horizontalInset, y),
        Offset(size.width - horizontalInset, y),
        gridPaint,
      );
    }

    final offsets = points.indexed.map((entry) {
      final x = points.length == 1
          ? horizontalInset + chartWidth / 2
          : horizontalInset + entry.$1 / (points.length - 1) * chartWidth;
      final y = size.height - entry.$2.score / 100 * size.height;
      return Offset(x, y);
    }).toList();
    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (final point in offsets.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, linePaint);
    for (final point in offsets) {
      canvas.drawCircle(point, 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GrowthChartPainter oldDelegate) =>
      !identical(points, oldDelegate.points);
}

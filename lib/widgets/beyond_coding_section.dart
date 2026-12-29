// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../domain/beyond_coding.dart';
import '../screens/student/beyond_coding_page.dart';
import 'app_widgets.dart';
import 'page_state.dart';

class BeyondCodingSection extends StatefulWidget {
  const BeyondCodingSection({
    super.key,
    required this.uid,
    required this.canPractice,
  });

  final String uid;
  final bool canPractice;

  @override
  State<BeyondCodingSection> createState() => _BeyondCodingSectionState();
}

class _BeyondCodingSectionState extends State<BeyondCodingSection> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _results;

  @override
  void initState() {
    super.initState();
    _watchResults();
  }

  @override
  void didUpdateWidget(covariant BeyondCodingSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _watchResults();
    }
  }

  void _watchResults() {
    _results = FirebaseFirestore.instance
        .collection('beyondCoding')
        .doc(widget.uid)
        .collection('results')
        .snapshots();
  }

  void _openTask(BeyondCodingArea area) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => BeyondCodingPage(area: area)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _results,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          logPageError(
            'Beyond Coding results',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return const SectionCard(
            title: 'Beyond Coding',
            child: ErrorState(message: 'Unable to load Beyond Coding badges.'),
          );
        }
        final results = <BeyondCodingArea, BeyondCodingResult>{};
        try {
          for (final document in snapshot.data?.docs ?? []) {
            final result = BeyondCodingResult.fromMap(document.data());
            if (document.id != result.area.id) {
              throw const FormatException('Result ID does not match its area.');
            }
            results[result.area] = result;
          }
        } on FormatException catch (error, stackTrace) {
          logPageError('Beyond Coding result data', error, stackTrace);
          return const SectionCard(
            title: 'Beyond Coding',
            child: ErrorState(
              message: 'Beyond Coding results contain invalid data.',
            ),
          );
        }

        return SectionCard(
          title: 'Beyond Coding',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Design, Data, and Communication scenarios are scored '
                'separately from coding skills and job matching.',
              ),
              if (snapshot.connectionState == ConnectionState.waiting) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              for (final area in BeyondCodingArea.values)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(area.label),
                      if (results[area] case final result?)
                        if (earnsBeyondCodingBadge(result.score))
                          Chip(
                            label: Text('${area.label} · ${result.score}/100'),
                          )
                        else
                          Text('Last score: ${result.score}/100'),
                      if (widget.canPractice)
                        OutlinedButton(
                          onPressed: () => _openTask(area),
                          child: Text('Take ${area.label} task'),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

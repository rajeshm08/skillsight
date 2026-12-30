// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../domain/what_changed.dart';
import 'app_widgets.dart';
import 'page_state.dart';

class WhatChangedResults extends StatelessWidget {
  const WhatChangedResults({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('whatChanged')
          .doc(uid)
          .collection('attempts')
          .orderBy('date', descending: true)
          .limit(20)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          logPageError(
            'Changed requirement results',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return const SectionCard(
            title: 'What Changed?',
            child: ErrorState(
              message: 'Unable to load changed requirement practice.',
            ),
          );
        }
        final documents = snapshot.data?.docs ?? const [];
        for (final document in documents) {
          final data = document.data();
          final passed = data['passed'];
          final seconds = data['seconds'];
          final passedCount = data['passedCount'];
          final testCount = data['testCount'];
          final attempts = data['attempts'];
          if (passed is! bool ||
              seconds is! int ||
              seconds < 0 ||
              passedCount is! int ||
              testCount is! int ||
              attempts is! int ||
              attempts < 1) {
            return const SectionCard(
              title: 'What Changed?',
              child: ErrorState(
                message: 'Changed requirement history contains invalid data.',
              ),
            );
          }
          final insight = buildWhatChangedInsight(
            passed: passed,
            seconds: seconds,
            passedCount: passedCount,
            testCount: testCount,
          );
          if (insight.isNotEmpty) {
            return SectionCard(
              title: 'What Changed?',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(insight),
                  const SizedBox(height: 4),
                  Text(
                    'Passed all $testCount separate tests in $attempts '
                    '${attempts == 1 ? 'attempt' : 'attempts'}.',
                  ),
                ],
              ),
            );
          }
        }
        return const SizedBox.shrink();
      },
    );
  }
}

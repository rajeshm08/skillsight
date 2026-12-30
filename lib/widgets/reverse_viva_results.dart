// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'app_widgets.dart';
import 'page_state.dart';

class ReverseVivaResults extends StatelessWidget {
  const ReverseVivaResults({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('reverseViva')
          .doc(uid)
          .collection('attempts')
          .orderBy('date', descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          logPageError(
            'Code Reviewer results',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return const SectionCard(
            title: 'Code Reviewer',
            child: ErrorState(
              message: 'Unable to load Code Reviewer practice results.',
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const SectionCard(
            title: 'Code Reviewer',
            child: LinearProgressIndicator(),
          );
        }
        final documents = snapshot.data?.docs ?? const [];
        if (documents.isEmpty) {
          return const SizedBox.shrink();
        }
        return SectionCard(
          title: 'Code Reviewer',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final document in documents)
                _CodeReviewerAttempt(data: document.data()),
              const Text(
                'Separate practice result; it does not affect verification or job matching.',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CodeReviewerAttempt extends StatelessWidget {
  const _CodeReviewerAttempt({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final score = data['score'];
    final lineCorrect = data['lineCorrectCount'];
    final reasonCorrect = data['reasonCorrectCount'];
    final timestamp = data['date'];
    if (score is! int ||
        score < 0 ||
        score > 100 ||
        lineCorrect is! int ||
        lineCorrect < 0 ||
        lineCorrect > 5 ||
        reasonCorrect is! int ||
        reasonCorrect < 0 ||
        reasonCorrect > 5) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text('Saved Code Reviewer result has invalid data.'),
      );
    }
    final date = timestamp is Timestamp ? timestamp.toDate().toLocal() : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Code Reviewer · $score/100'),
          Chip(label: Text('Lines $lineCorrect/5')),
          Chip(label: Text('Reasons $reasonCorrect/5')),
          if (date != null)
            Text(
              '${date.year}-${date.month.toString().padLeft(2, '0')}-'
              '${date.day.toString().padLeft(2, '0')}',
            ),
        ],
      ),
    );
  }
}

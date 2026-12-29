// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../domain/achievement_proof.dart';
import '../domain/growth_timeline.dart';
import '../domain/hr_student_insights.dart';
import '../domain/project_viva.dart';
import '../models/app_user.dart';
import 'app_widgets.dart';
import 'page_state.dart';

class HrStudentInsights extends StatelessWidget {
  const HrStudentInsights({super.key, required this.student});

  final AppUser student;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('skillGrowth')
          .doc(student.uid)
          .collection('attempts')
          .orderBy('date')
          .snapshots(),
      builder: (context, growthSnapshot) {
        if (growthSnapshot.hasError) {
          return _error('Growth evidence', growthSnapshot);
        }
        if (growthSnapshot.connectionState == ConnectionState.waiting) {
          return _loading();
        }

        late final List<GrowthAttempt> growth;
        try {
          growth = (growthSnapshot.data?.docs ?? [])
              .map((document) => GrowthAttempt.fromMap(document.data()))
              .toList();
        } on FormatException catch (error, stackTrace) {
          logPageError('HR student growth evidence', error, stackTrace);
          return const SectionCard(
            title: 'Why this student',
            child: ErrorState(message: 'Growth history contains invalid data.'),
          );
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('projectVivas')
              .doc(student.uid)
              .collection('attempts')
              .snapshots(),
          builder: (context, vivaSnapshot) {
            if (vivaSnapshot.hasError) {
              return _error('Project Viva evidence', vivaSnapshot);
            }
            if (vivaSnapshot.connectionState == ConnectionState.waiting) {
              return _loading();
            }

            final importedLinks = student.projects
                .where((project) => project.source == 'github')
                .map((project) => project.link)
                .toSet();
            final explainedLinks = <String>{};
            for (final document in vivaSnapshot.data?.docs ?? []) {
              final data = document.data();
              final link = data['projectLink'];
              final score = data['score'];
              if (link is! String ||
                  score is! int ||
                  score < 0 ||
                  score > 100) {
                return const SectionCard(
                  title: 'Why this student',
                  child: ErrorState(
                    message: 'Project Viva history contains invalid data.',
                  ),
                );
              }
              if (earnsProjectVivaBadge(score) &&
                  importedLinks.contains(link)) {
                explainedLinks.add(link);
              }
            }

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('achievementProofs')
                  .doc(student.uid)
                  .collection('items')
                  .orderBy('date', descending: true)
                  .snapshots(),
              builder: (context, achievementSnapshot) {
                if (achievementSnapshot.hasError) {
                  return _error('Achievement evidence', achievementSnapshot);
                }
                if (achievementSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return _loading();
                }

                late final List<AchievementProof> achievements;
                try {
                  achievements = (achievementSnapshot.data?.docs ?? [])
                      .map(
                        (document) => AchievementProof.fromMap(
                          document.id,
                          document.data(),
                        ),
                      )
                      .toList();
                } on FormatException catch (error, stackTrace) {
                  logPageError(
                    'HR student achievement evidence',
                    error,
                    stackTrace,
                  );
                  return const SectionCard(
                    title: 'Why this student',
                    child: ErrorState(
                      message: 'Achievement evidence contains invalid data.',
                    ),
                  );
                }

                final lines = buildHrStudentInsights(
                  verifiedSkills: student.verifiedSkills.values,
                  growthAttempts: growth,
                  explainedProjectCount: explainedLinks.length,
                  selfReportedAchievementCount: achievements.length,
                );
                return SectionCard(
                  title: 'Why this student',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: lines
                        .map(
                          (line) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(line),
                          ),
                        )
                        .toList(),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _loading() => const SectionCard(
    title: 'Why this student',
    child: LinearProgressIndicator(),
  );

  Widget _error(
    String source,
    AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
  ) {
    logPageError('HR student $source', snapshot.error!, snapshot.stackTrace);
    return const SectionCard(
      title: 'Why this student',
      child: ErrorState(message: 'Unable to load evidence for this student.'),
    );
  }
}

// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../domain/project_viva.dart';
import '../models/app_user.dart';
import 'app_widgets.dart';
import 'page_state.dart';

class ProjectVivaBadges extends StatelessWidget {
  const ProjectVivaBadges({
    super.key,
    required this.uid,
    required this.projects,
  });

  final String uid;
  final List<UserProject> projects;

  @override
  Widget build(BuildContext context) {
    final importedProjects = projects
        .where((project) => project.source == 'github')
        .toList();
    if (importedProjects.isEmpty) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('projectVivas')
          .doc(uid)
          .collection('attempts')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          logPageError(
            'Project Viva badges',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return const ErrorState(
            message: 'Unable to load Project Viva badges.',
          );
        }
        final bestScores = <String, int>{};
        for (final document in snapshot.data?.docs ?? []) {
          final data = document.data();
          final link = data['projectLink'];
          final score = data['score'];
          if (link is! String || score is! int || score < 0 || score > 100) {
            return const ErrorState(
              message: 'Project Viva history contains invalid data.',
            );
          }
          if (earnsProjectVivaBadge(score)) {
            bestScores.update(
              link,
              (current) => current > score ? current : score,
              ifAbsent: () => score,
            );
          }
        }
        final earnedProjects = importedProjects
            .where((project) => bestScores.containsKey(project.link))
            .toList();
        if (earnedProjects.isEmpty) {
          return const SizedBox.shrink();
        }
        return SectionCard(
          title: 'Project Viva',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final project in earnedProjects)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(project.title),
                      const Chip(label: Text('Explained')),
                    ],
                  ),
                ),
              const Text(
                'Explained badges are not proof of project ownership.',
              ),
            ],
          ),
        );
      },
    );
  }
}

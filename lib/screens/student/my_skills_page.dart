// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/skills.dart';
import '../../models/app_user.dart';
import '../../models/test_result.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/beyond_coding_section.dart';
import '../../widgets/growth_timeline.dart';
import '../../widgets/proof_card.dart';
import '../../widgets/page_state.dart';
import '../../widgets/skill_passport_share_card.dart';
import '../../widgets/reverse_viva_results.dart';
import '../../widgets/what_changed_results.dart';

class MySkillsPage extends StatelessWidget {
  const MySkillsPage({super.key, required this.user, required this.onTakeTest});

  final AppUser user;
  final VoidCallback onTakeTest;

  @override
  Widget build(BuildContext context) {
    final verified = user.verifiedSkills.values.toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    final claimed = user.claimedSkills
        .where((skill) => !user.verifiedSkills.containsKey(skill))
        .toList();
    final strong = verified.where((skill) => skill.score >= 70).toList();
    final weak = verified.where((skill) => skill.score < 40).toList();

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.sidebar,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Skills',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(color: AppColors.onPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                'Verified skills and skills you are currently building.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.sidebarText),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SkillPassportShareCard(uid: user.uid),
        Text(
          'Strong and weak areas',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 300,
              child: SectionCard(
                title: 'Strong',
                child: strong.isEmpty
                    ? const Text('A strong result will appear here.')
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: strong
                            .map(
                              (skill) => SkillBadge(
                                label: skill.skill,
                                score: skill.score,
                                level: skill.level,
                                method: skill.method,
                              ),
                            )
                            .toList(),
                      ),
              ),
            ),
            SizedBox(
              width: 300,
              child: SectionCard(
                title: 'Needs practice',
                child: weak.isEmpty
                    ? const Text('No skills are currently below 40.')
                    : Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: weak
                            .map(
                              (skill) => SkillBadge(
                                label: skill.skill,
                                score: skill.score,
                                level: skill.level,
                                method: skill.method,
                              ),
                            )
                            .toList(),
                      ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Text('Verified', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (verified.isEmpty)
          const EmptyState(
            message: 'No verified skills yet. Take a skill test to begin.',
            icon: Icons.workspace_premium_outlined,
          )
        else
          ...verified.map(
            (skill) => Column(
              children: [
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkillBadge(
                        label: skill.skill,
                        score: skill.score,
                        level: skill.level,
                        method: skill.method,
                      ),
                      const SizedBox(height: 12),
                      SkillMeter(label: skill.level, score: skill.score),
                    ],
                  ),
                ),
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('testResults')
                      .doc(skillResultDocumentId(user.uid, skill.skill))
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: LinearProgressIndicator(),
                      );
                    }
                    if (snapshot.hasError) {
                      logPageError(
                        'Proof Card',
                        snapshot.error!,
                        snapshot.stackTrace,
                      );
                      return const ErrorState(
                        message: 'Unable to load the Proof Card.',
                      );
                    }
                    final document = snapshot.data;
                    if (document == null || !document.exists) {
                      return const EmptyState(
                        message: 'No Proof Card is available yet.',
                      );
                    }
                    final result = TestResult.fromMap(
                      document.data(),
                      document.id,
                    );
                    return ProofCard(result: result);
                  },
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        GrowthTimeline(uid: user.uid),
        const SizedBox(height: 16),
        ReverseVivaResults(uid: user.uid),
        const SizedBox(height: 16),
        WhatChangedResults(uid: user.uid),
        const SizedBox(height: 16),
        BeyondCodingSection(uid: user.uid, canPractice: true),
        const SizedBox(height: 28),
        Text('Self-claimed', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (claimed.isEmpty)
          const EmptyState(
            message: 'No unverified claimed skills.',
            icon: Icons.auto_awesome_outlined,
          )
        else
          ...claimed.map(
            (skill) => SectionCard(
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SkillBadge(label: skill, selfClaimed: true),
                  if (hasSkillTest(skill))
                    OutlinedButton(
                      onPressed: onTakeTest,
                      child: const Text('Take test'),
                    )
                  else
                    const Chip(label: Text('Test coming soon')),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

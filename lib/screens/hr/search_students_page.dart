// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/skills.dart';
import '../../domain/test_logic.dart';
import '../../models/app_user.dart';
import '../../models/test_result.dart';
import '../../services/browser_navigation.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/achievement_proof_section.dart';
import '../../widgets/learning_activity_graph.dart';
import '../../widgets/beyond_coding_section.dart';
import '../../widgets/growth_timeline.dart';
import '../../widgets/hr_student_insights.dart';
import '../../widgets/reverse_viva_results.dart';
import '../../widgets/what_changed_results.dart';
import '../../widgets/page_state.dart';
import '../../widgets/project_viva_badges.dart';
import '../../widgets/proof_card.dart';

class SearchStudentsPage extends StatefulWidget {
  const SearchStudentsPage({super.key});

  @override
  State<SearchStudentsPage> createState() => _SearchStudentsPageState();
}

class _SearchStudentsPageState extends State<SearchStudentsPage> {
  String _skill = 'JavaScript';
  String _level = 'All';
  bool _verifiedOnly = true;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'student')
          .where('hrVisible', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const PageLoading();
        }
        if (snapshot.hasError) {
          logPageError('Search students', snapshot.error!, snapshot.stackTrace);
          return ErrorState(
            message: 'Unable to load visible students.',
            onRetry: () => setState(() {}),
          );
        }
        final students =
            snapshot.data?.docs
                .map((doc) => AppUser.fromMap(doc.data(), doc.id))
                .where((student) {
                  final verified = student.verifiedSkills[_skill];
                  if (_verifiedOnly && verified == null) {
                    return false;
                  }
                  if (_level != 'All' && verified?.level != _level) {
                    return false;
                  }
                  final query = _query.trim().toLowerCase();
                  return query.isEmpty ||
                      student.name.toLowerCase().contains(query) ||
                      student.email.toLowerCase().contains(query) ||
                      student.city.toLowerCase().contains(query) ||
                      student.college.toLowerCase().contains(query);
                })
                .toList() ??
            <AppUser>[];

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _pageHero(
              title: 'Find students',
              subtitle: 'Browse students who opted in to HR visibility.',
            ),
            SectionCard(
              title: 'Refine search',
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Search name, email, college, or city',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) => setState(() {
                      _query = value;
                    }),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<String>(
                          initialValue: _skill,
                          decoration: const InputDecoration(labelText: 'Skill'),
                          items: masterSkills
                              .map(
                                (skill) => DropdownMenuItem(
                                  value: skill,
                                  child: Text(skill),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _skill = value;
                              });
                            }
                          },
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: DropdownButtonFormField<String>(
                          initialValue: _level,
                          decoration: const InputDecoration(labelText: 'Level'),
                          items:
                              const ['All', 'Strong', 'Improving', 'Beginner']
                                  .map(
                                    (level) => DropdownMenuItem(
                                      value: level,
                                      child: Text(level),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _level = value;
                              });
                            }
                          },
                        ),
                      ),
                      FilterChip(
                        label: const Text('Verified only'),
                        selected: _verifiedOnly,
                        onSelected: (value) {
                          setState(() {
                            _verifiedOnly = value;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (students.isEmpty)
              const EmptyState(message: 'No visible students match.')
            else
              ...students.map(
                (student) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: SectionCard(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.primarySoft,
                          foregroundColor: AppColors.primary,
                          child: Text(
                            (student.name.isEmpty
                                    ? student.email
                                    : student.name)
                                .trim()
                                .characters
                                .first
                                .toUpperCase(),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                student.name.isEmpty
                                    ? student.email
                                    : student.name,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                [
                                  if (student.college.isNotEmpty)
                                    student.college,
                                  if (student.city.isNotEmpty) student.city,
                                ].join(' · '),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppColors.muted),
                              ),
                              const SizedBox(height: 8),
                              SkillBadge(
                                label: _skill,
                                score: student.verifiedSkills[_skill]?.score,
                                level: student.verifiedSkills[_skill]?.level,
                                method: student.verifiedSkills[_skill]?.method,
                                selfClaimed:
                                    student.verifiedSkills[_skill] == null,
                              ),
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton(
                                  onPressed: () => _openStudent(student),
                                  child: const Text('View profile'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _pageHero({required String title, required String subtitle}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.sidebar,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppColors.onPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.sidebarText),
          ),
        ],
      ),
    );
  }

  void _openStudent(AppUser student) {
    if (MediaQuery.sizeOf(context).width >= 800) {
      showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          insetPadding: EdgeInsets.zero,
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: 620,
            height: MediaQuery.sizeOf(context).height,
            child: StudentDetailScreen(student: student),
          ),
        ),
        barrierColor: Colors.transparent,
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentDetailScreen(student: student),
      ),
    );
  }
}

class StudentDetailScreen extends StatefulWidget {
  const StudentDetailScreen({
    super.key,
    required this.student,
    @visibleForTesting this.testSections,
  });

  final AppUser student;
  final List<Widget>? testSections;

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  bool _isSaving = false;
  String? _error;

  Future<void> _mark(String status, String currentStatus) async {
    final hrId = FirebaseAuth.instance.currentUser?.uid;
    if (hrId == null) {
      setState(() {
        _error = 'You must be signed in.';
      });
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final doc = FirebaseFirestore.instance
          .collection('shortlists')
          .doc('${hrId}_${widget.student.uid}');
      if (currentStatus.isNotEmpty) {
        await doc.update(<String, dynamic>{
          'status': status,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await doc.set(<String, dynamic>{
          'hrId': hrId,
          'studentId': widget.student.uid,
          'status': status,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (error, stackTrace) {
      logPageError('Mark student', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Unable to update the student status.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hrId = widget.testSections == null
        ? FirebaseAuth.instance.currentUser?.uid
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.student.name.isEmpty
              ? widget.student.email
              : widget.student.name,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.sidebar,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.student.name,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(color: AppColors.onPrimary),
                ),
                const SizedBox(height: 8),
                Text(
                  '${widget.student.college} · ${widget.student.degree}',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.sidebarText),
                ),
                const SizedBox(height: 16),
                _detailLine(Icons.email_outlined, widget.student.email),
                _detailLine(Icons.phone_outlined, widget.student.phone),
                _detailLine(Icons.location_on_outlined, widget.student.city),
                Text(
                  widget.student.year,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.sidebarText),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.onPrimary,
                        foregroundColor: AppColors.sidebar,
                      ),
                      onPressed: () {
                        openInCurrentTab('mailto:${widget.student.email}');
                      },
                      child: const Text('Email'),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.sidebarText,
                        side: const BorderSide(color: AppColors.activeSidebar),
                      ),
                      onPressed: widget.student.phone.isEmpty
                          ? null
                          : () {
                              openInCurrentTab('tel:${widget.student.phone}');
                            },
                      child: const Text('Call'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (widget.testSections != null)
            ...widget.testSections!
          else ...[
            HrStudentInsights(student: widget.student),
            const SizedBox(height: 16),
            GrowthTimeline(uid: widget.student.uid, isHrView: true),
            const SizedBox(height: 16),
            if (widget.student.hrVisible) ...[
              LearningActivityGraph(
                uid: widget.student.uid,
                showSample: false,
                isHrView: true,
              ),
              const SizedBox(height: 16),
            ],
            if (widget.student.projects.isNotEmpty)
              SectionCard(
                title: 'Projects',
                child: Column(
                  children: widget.student.projects
                      .map(
                        (project) => Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  project.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                if (project.source == 'github') ...[
                                  const SizedBox(height: 4),
                                  const Chip(
                                    label: Text('Imported from GitHub'),
                                  ),
                                ],
                                if (project.desc.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(project.desc),
                                ],
                                if (project.link.isNotEmpty)
                                  TextButton(
                                    onPressed: _isExternalWebLink(project.link)
                                        ? () => openInNewTab(project.link)
                                        : null,
                                    child: Text(
                                      project.link,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ProjectVivaBadges(
              uid: widget.student.uid,
              projects: widget.student.projects,
            ),
            BeyondCodingSection(uid: widget.student.uid, canPractice: false),
            const SizedBox(height: 16),
            AchievementProofSection(uid: widget.student.uid, isOwner: false),
            const SizedBox(height: 16),
            if (widget.student.verifiedSkills.isEmpty)
              const EmptyState(
                message: 'No verified skills or Proof Cards yet.',
              )
            else
              ...widget.student.verifiedSkills.values.map(
                (
                  skill,
                ) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('testResults')
                      .doc(
                        skillResultDocumentId(widget.student.uid, skill.skill),
                      )
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const PageLoading();
                    }
                    if (snapshot.hasError) {
                      logPageError(
                        'Student ${skill.skill} Proof Card',
                        snapshot.error!,
                        snapshot.stackTrace,
                      );
                      return const ErrorState(
                        message: 'Unable to load this Proof Card.',
                      );
                    }
                    final document = snapshot.data;
                    if (document == null || !document.exists) {
                      return EmptyState(
                        message: 'No ${skill.skill} Proof Card is available.',
                      );
                    }
                    final result = TestResult.fromMap(
                      document.data(),
                      document.id,
                    );
                    return ProofCard(
                      result: result,
                      canGenerateSummary: false,
                      isHrView: true,
                    );
                  },
                ),
              ),
            const SizedBox(height: 16),
            ReverseVivaResults(uid: widget.student.uid),
            const SizedBox(height: 16),
            WhatChangedResults(uid: widget.student.uid),
            const SizedBox(height: 16),
            if (hrId != null)
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('shortlists')
                    .where('hrId', isEqualTo: hrId)
                    .where('studentId', isEqualTo: widget.student.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    logPageError(
                      'Student shortlist',
                      snapshot.error!,
                      snapshot.stackTrace,
                    );
                    return const ErrorState(
                      message: 'Unable to load this HR shortlist status.',
                    );
                  }
                  final status = snapshot.data?.docs.isNotEmpty == true
                      ? snapshot.data!.docs.first
                                .data()['status']
                                ?.toString() ??
                            ''
                      : '';
                  return SectionCard(
                    title:
                        'HR status: ${status.isEmpty ? 'Not marked' : status}',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (canHrStatusTransition(status, 'Shortlisted'))
                          FilledButton(
                            onPressed: _isSaving
                                ? null
                                : () => _mark('Shortlisted', status),
                            child: const Text('Shortlist'),
                          ),
                        if (canHrStatusTransition(status, 'Selected'))
                          OutlinedButton(
                            onPressed: _isSaving
                                ? null
                                : () => _mark('Selected', status),
                            child: const Text('Mark as selected'),
                          ),
                        if (_error != null)
                          Text(
                            _error!,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                          ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ],
      ),
    );
  }

  Widget _detailLine(IconData icon, String value) {
    if (value.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.sidebarText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.onPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

bool _isExternalWebLink(String value) {
  final uri = Uri.tryParse(value);
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty;
}

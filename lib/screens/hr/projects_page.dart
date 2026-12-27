// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../data/skills.dart';
import '../../models/app_user.dart';
import '../../models/project.dart';
import '../../models/test_result.dart';
import '../../services/project_service.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';
import '../../widgets/proof_card.dart';

class HrProjectsPage extends StatefulWidget {
  const HrProjectsPage({super.key});

  @override
  State<HrProjectsPage> createState() => _HrProjectsPageState();
}

class _HrProjectsPageState extends State<HrProjectsPage> {
  late Stream<List<Project>> _projects;

  @override
  void initState() {
    super.initState();
    _projects = ProjectService().watchHrProjects();
  }

  Future<void> _createProject() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const _CreateProjectDialog(),
    );
    if (created == true && mounted) {
      setState(() {
        _projects = ProjectService().watchHrProjects();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Project>>(
      stream: _projects,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const PageLoading();
        }
        if (snapshot.hasError) {
          logPageError('HR projects', snapshot.error!, snapshot.stackTrace);
          return ErrorState(
            message: 'Unable to load your projects.',
            onRetry: () {
              setState(() {
                _projects = ProjectService().watchHrProjects();
              });
            },
          );
        }
        final projects = snapshot.data ?? <Project>[];
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            PageHeader(
              title: 'Projects',
              subtitle: 'Post a project and review interested students.',
              trailing: FilledButton.icon(
                key: const ValueKey('create-project'),
                onPressed: _createProject,
                icon: const Icon(Icons.add),
                label: const Text('Post project'),
              ),
            ),
            if (projects.isEmpty)
              const PageEmpty(message: 'You have not posted any projects yet.')
            else
              ...projects.map((project) => _HrProjectCard(project: project)),
          ],
        );
      },
    );
  }
}

class _CreateProjectDialog extends StatefulWidget {
  const _CreateProjectDialog();

  @override
  State<_CreateProjectDialog> createState() => _CreateProjectDialogState();
}

class _CreateProjectDialogState extends State<_CreateProjectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final Set<String> _requiredSkills = <String>{};
  late DateTime _deadline;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final futureDate = DateTime.now().add(const Duration(days: 30));
    _deadline = DateTime(
      futureDate.year,
      futureDate.month,
      futureDate.day,
      23,
      59,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _chooseDeadline() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: today,
      lastDate: DateTime(today.year + 10),
    );
    if (selected != null) {
      setState(() {
        _deadline = DateTime(
          selected.year,
          selected.month,
          selected.day,
          23,
          59,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_requiredSkills.isEmpty) {
      setState(() {
        _error = 'Select at least one required skill.';
      });
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ProjectService().createProject(
        title: _titleController.text,
        description: _descriptionController.text,
        requiredSkills: _requiredSkills.toList(),
        deadline: _deadline,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error, stackTrace) {
      logPageError('Create project', error, stackTrace);
      if (mounted) {
        setState(() {
          _error = 'Unable to post the project.';
        });
      }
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
    return AlertDialog(
      title: const Text('Post a project'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const ValueKey('project-title'),
                  controller: _titleController,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) => value?.trim().isEmpty ?? true
                      ? 'Title is required.'
                      : null,
                ),
                TextFormField(
                  key: const ValueKey('project-description'),
                  controller: _descriptionController,
                  maxLines: 4,
                  maxLength: 3000,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => value?.trim().isEmpty ?? true
                      ? 'Description is required.'
                      : null,
                ),
                const SizedBox(height: 8),
                Text(
                  'Required skills',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: masterSkills.map((skill) {
                    final selected = _requiredSkills.contains(skill);
                    return FilterChip(
                      label: Text(skill),
                      selected: selected,
                      onSelected: _isSaving
                          ? null
                          : (value) {
                              setState(() {
                                if (value) {
                                  _requiredSkills.add(skill);
                                } else {
                                  _requiredSkills.remove(skill);
                                }
                              });
                            },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey('project-deadline'),
                  onPressed: _isSaving ? null : _chooseDeadline,
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    'Deadline: ${_deadline.toIso8601String().substring(0, 10)}',
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('save-project'),
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Posting…' : 'Post project'),
        ),
      ],
    );
  }
}

class _HrProjectCard extends StatelessWidget {
  const _HrProjectCard({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      key: ValueKey('hr-project-${project.id}'),
      title: project.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(project.description),
          const SizedBox(height: 8),
          Text(
            'Deadline: ${project.deadline.toLocal().toIso8601String().substring(0, 10)}',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: project.requiredSkills
                .map((skill) => Chip(label: Text(skill)))
                .toList(),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: ProjectService().watchInterestedStudents(project.id),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                logPageError(
                  'Project interested students',
                  snapshot.error!,
                  snapshot.stackTrace,
                );
                return const ErrorState(
                  message: 'Unable to load interested students.',
                );
              }
              final students = snapshot.data?.docs ?? [];
              if (students.isEmpty) {
                return const Text('No students have expressed interest yet.');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Interested students (${students.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ...students.map(
                    (interest) => _InterestedStudent(
                      studentId:
                          interest.data()['studentId']?.toString() ??
                          interest.id,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InterestedStudent extends StatelessWidget {
  const _InterestedStudent({required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(studentId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const PageLoading();
        }
        if (snapshot.hasError) {
          logPageError(
            'Interested student profile',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return const ErrorState(
            message: 'Student details are unavailable; HR visibility may have been turned off.',
          );
        }
        final document = snapshot.data;
        if (document == null || !document.exists) {
          return const EmptyState(message: 'Student profile is unavailable.');
        }
        final student = AppUser.fromMap(document.data(), studentId);
        if (!student.hrVisible) {
          return const EmptyState(
            message: 'Student details are unavailable; HR visibility is off.',
          );
        }
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SectionCard(
            title: student.name.isEmpty ? student.email : student.name,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${student.email} · ${student.city}'),
                const SizedBox(height: 8),
                if (student.verifiedSkills.isEmpty)
                  const Text('No verified skills or Proof Cards yet.')
                else
                  ...student.verifiedSkills.values.map(
                    (
                      skill,
                    ) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('testResults')
                          .doc(skillResultDocumentId(student.uid, skill.skill))
                          .snapshots(),
                      builder: (context, resultSnapshot) {
                        if (resultSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const PageLoading();
                        }
                        if (resultSnapshot.hasError) {
                          logPageError(
                            'Project ${skill.skill} Proof Card',
                            resultSnapshot.error!,
                            resultSnapshot.stackTrace,
                          );
                          return const ErrorState(
                            message: 'Unable to load this Proof Card.',
                          );
                        }
                        final resultDocument = resultSnapshot.data;
                        if (resultDocument == null || !resultDocument.exists) {
                          return EmptyState(
                            message:
                                'No ${skill.skill} Proof Card is available.',
                          );
                        }
                        return ProofCard(
                          result: TestResult.fromMap(
                            resultDocument.data(),
                            resultDocument.id,
                          ),
                          canGenerateSummary: false,
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

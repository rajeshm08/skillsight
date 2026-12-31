// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../../data/skills.dart';
import '../../domain/github_projects.dart';
import '../../domain/profile_logic.dart';
import '../../models/app_user.dart';
import '../../services/github_projects_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/achievement_proof_section.dart';
import '../../widgets/learning_activity_graph.dart';
import '../../widgets/page_state.dart';
import '../../widgets/project_viva_badges.dart';
import 'project_viva_page.dart';
import 'resume_builder_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.user, this.onOpenStudyGuide});

  final AppUser user;
  final VoidCallback? onOpenStudyGuide;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _collegeController = TextEditingController();
  final _degreeController = TextEditingController();
  final _yearController = TextEditingController();
  final _cgpaController = TextEditingController();
  final _certificationController = TextEditingController();
  final _languageController = TextEditingController();
  final _locationController = TextEditingController();
  final _githubController = TextEditingController();

  late Map<String, String> _skills;
  late List<String> _certifications;
  late List<UserProject> _projects;
  late List<String> _languages;
  late List<String> _preferredRoles;
  late String _jobPreference;
  late List<String> _preferredLocations;
  late bool _hrVisible;
  List<GitHubRepository> _githubRepositories = <GitHubRepository>[];
  final Set<String> _selectedGitHubRepositories = <String>{};
  int _step = 0;
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isFetchingGitHub = false;
  String? _error;
  String? _githubError;
  String? _githubMessage;

  static const _stepTitles = <String>[
    'Personal',
    'Education',
    'Skills',
    'Knowledge',
    'Interests',
    'Visibility',
  ];

  @override
  void initState() {
    super.initState();
    _syncFromUser();
    _isEditing = !widget.user.onboardingComplete;
  }

  void _syncFromUser() {
    final user = widget.user;
    _nameController.text = user.name;
    _phoneController.text = user.phone;
    _cityController.text = user.city;
    _collegeController.text = user.college;
    _degreeController.text = user.degree;
    _yearController.text = user.year;
    _cgpaController.text = user.cgpa == 0 ? '' : user.cgpa.toStringAsFixed(1);
    _skills = Map<String, String>.from(user.skills);
    _certifications = List<String>.from(user.certifications);
    _projects = List<UserProject>.from(user.projects);
    _languages = List<String>.from(user.languages);
    _preferredRoles = List<String>.from(user.preferredRoles);
    _jobPreference = user.jobPreference;
    _preferredLocations = List<String>.from(user.preferredLocations);
    _hrVisible = user.hrVisible;
    _step = user.onboardingStep.clamp(0, _stepTitles.length - 1);
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.uid != widget.user.uid ||
        (!_isSaving && oldWidget.user.toMap() != widget.user.toMap())) {
      setState(_syncFromUser);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _collegeController.dispose();
    _degreeController.dispose();
    _yearController.dispose();
    _cgpaController.dispose();
    _certificationController.dispose();
    _languageController.dispose();
    _locationController.dispose();
    _githubController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _stepUpdates() {
    switch (_step) {
      case 0:
        return <String, dynamic>{
          'name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'city': _cityController.text.trim(),
        };
      case 1:
        return <String, dynamic>{
          'college': _collegeController.text.trim(),
          'degree': _degreeController.text.trim(),
          'year': _yearController.text.trim(),
          'cgpa': double.parse(_cgpaController.text.trim()),
        };
      case 2:
        return <String, dynamic>{'skills': _skills};
      case 3:
        return <String, dynamic>{
          'certifications': _certifications,
          'projects': _projects.map((project) => project.toMap()).toList(),
          'languages': _languages,
        };
      case 4:
        return <String, dynamic>{
          'preferredRoles': _preferredRoles,
          'jobPreference': _jobPreference,
          'preferredLocations': _preferredLocations,
        };
      case 5:
        return <String, dynamic>{'hrVisible': _hrVisible};
      default:
        return <String, dynamic>{};
    }
  }

  Future<void> _saveStep({bool back = false}) async {
    if (!back && !_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final nextStep = back ? _step - 1 : _step + 1;
      final complete = !back && _step == _stepTitles.length - 1;
      final updates = _stepUpdates()
        ..['onboardingStep'] = complete
            ? _step
            : nextStep.clamp(0, _stepTitles.length - 1);
      if (complete) {
        updates['onboardingComplete'] = true;
      }
      await UserService().updateProfile(updates);
      if (!mounted) {
        return;
      }
      setState(() {
        _step = complete ? _step : nextStep.clamp(0, _stepTitles.length - 1);
        if (complete) {
          _isEditing = false;
        }
      });
    } catch (error, stackTrace) {
      debugPrint('Profile save error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'Profile save stack');
      if (!mounted) {
        return;
      }
      setState(() {
        _error = 'Unable to save this step: $error';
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
    if (!_isEditing && widget.user.onboardingComplete) {
      return _buildReadOnly();
    }
    return _buildForm();
  }

  Widget _buildReadOnly() {
    final user = widget.user;
    final initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.sidebar,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Wrap(
            spacing: 20,
            runSpacing: 20,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.activeSidebar,
                foregroundColor: AppColors.sidebarText,
                child: Text(initials.isEmpty ? '?' : initials),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name.isEmpty ? 'Student profile' : user.name,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(color: AppColors.onPrimary),
                    ),
                    Text(
                      '${user.phone} · ${user.city}',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.sidebarText),
                    ),
                    Text(
                      '${user.college} · ${user.degree} · Year ${user.year}',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.sidebarText),
                    ),
                    Text(
                      'CGPA ${user.cgpa.toStringAsFixed(1)}',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.sidebarText),
                    ),
                    if (user.dreamRole.isNotEmpty)
                      Text(
                        'Dream role: ${user.dreamRole}',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.sidebarText),
                      ),
                    Text(
                      'HR visibility: ${user.hrVisible ? 'On' : 'Off'}',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.sidebarText),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    _isEditing = true;
                    _step = 0;
                  });
                },
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.onPrimary,
                  side: const BorderSide(color: AppColors.sidebarText),
                ),
                onPressed: _openResumeBuilder,
                icon: const Icon(Icons.description_outlined),
                label: const Text('Build resume'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Profile completion',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(
                value: profileCompletionPercent(user) / 100,
              ),
              const SizedBox(height: 8),
              Text('${profileCompletionPercent(user)}% complete'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LearningActivityGraph(
          uid: user.uid,
          onOpenStudyGuide: widget.onOpenStudyGuide,
          showSample: true,
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Skills',
          child: user.skills.isEmpty
              ? const Text('No skills added yet.')
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: user.skills.entries
                      .map(
                        (entry) => SkillBadge(
                          label: '${entry.key} · ${entry.value}',
                          selfClaimed: true,
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Knowledge',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Languages: ${user.languages.isEmpty ? 'None added' : user.languages.join(', ')}',
              ),
              const SizedBox(height: 12),
              Text(
                'Certifications',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (user.certifications.isEmpty)
                const Text('No certifications added.')
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: user.certifications
                      .map((item) => Chip(label: Text(item)))
                      .toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Projects',
          child: user.projects.isEmpty
              ? const Text('No projects added.')
              : Column(
                  children: user.projects
                      .map(
                        (project) => Column(
                          children: [
                            Card(
                              child: ListTile(
                                title: Text(project.title),
                                subtitle: Text(
                                  '${project.desc}\n${project.link}',
                                ),
                                trailing: project.source == 'github'
                                    ? const Chip(
                                        label: Text('Imported from GitHub'),
                                      )
                                    : null,
                                isThreeLine: true,
                              ),
                            ),
                            if (project.source == 'github')
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () => _openProjectViva(project),
                                  icon: const Icon(Icons.quiz_outlined),
                                  label: const Text('Take viva'),
                                ),
                              ),
                          ],
                        ),
                      )
                      .toList(),
                ),
        ),
        ProjectVivaBadges(uid: user.uid, projects: user.projects),
        const SizedBox(height: 16),
        AchievementProofSection(uid: user.uid, isOwner: true),
        const SizedBox(height: 24),
        SectionCard(
          title: 'Interests',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Roles: ${user.preferredRoles.isEmpty ? 'None selected' : user.preferredRoles.join(', ')}',
              ),
              Text(
                'Type: ${user.jobPreference.isEmpty ? 'Not selected' : user.jobPreference}',
              ),
              Text(
                'Locations: ${user.preferredLocations.isEmpty ? 'None added' : user.preferredLocations.join(', ')}',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.sidebar,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.user.onboardingComplete ? 'Edit profile' : 'Get started',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(color: AppColors.onPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                'Step ${_step + 1} of ${_stepTitles.length} · ${_stepTitles[_step]}',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.sidebarText),
              ),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: (_step + 1) / _stepTitles.length,
                color: AppColors.onPrimary,
                backgroundColor: AppColors.activeSidebar,
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _openResumeBuilder,
            icon: const Icon(Icons.description_outlined),
            label: const Text('Build resume'),
          ),
        ),
        const SizedBox(height: 16),
        Form(key: _formKey, child: _buildStep()),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (widget.user.onboardingComplete)
              OutlinedButton(
                onPressed: _isSaving
                    ? null
                    : () {
                        setState(() {
                          _syncFromUser();
                          _isEditing = false;
                        });
                      },
                child: const Text('Cancel'),
              ),
            if (_step > 0)
              OutlinedButton(
                onPressed: _isSaving ? null : () => _saveStep(back: true),
                child: const Text('Back'),
              ),
            FilledButton(
              onPressed: _isSaving ? null : _saveStep,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _step == _stepTitles.length - 1
                          ? 'Finish'
                          : 'Save and continue',
                    ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return Column(
          children: [
            _field(_nameController, 'Name'),
            const SizedBox(height: 12),
            _field(_phoneController, 'Phone'),
            const SizedBox(height: 12),
            _field(_cityController, 'City'),
          ],
        );
      case 1:
        return Column(
          children: [
            _field(_collegeController, 'College'),
            const SizedBox(height: 12),
            _field(_degreeController, 'Degree'),
            const SizedBox(height: 12),
            _field(_yearController, 'Year'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cgpaController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'CGPA',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final cgpa = double.tryParse(value?.trim() ?? '');
                return cgpa == null || cgpa < 0 || cgpa > 10
                    ? 'Enter CGPA from 0 to 10'
                    : null;
              },
            ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select your skills and level.'),
            const SizedBox(height: 12),
            ...masterSkills.map(
              (skill) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(width: 180, child: Text(skill)),
                      DropdownButton<String>(
                        value: _skills[skill],
                        hint: const Text('Not selected'),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Not selected'),
                          ),
                          ...skillLevels.map(
                            (level) => DropdownMenuItem(
                              value: level,
                              child: Text(level),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            if (value == null) {
                              _skills.remove(skill);
                            } else {
                              _skills[skill] = value;
                            }
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _githubProjectImporter(),
            const SizedBox(height: 16),
            _chipEditor(
              title: 'Certifications',
              controller: _certificationController,
              values: _certifications,
            ),
            const SizedBox(height: 16),
            _chipEditor(
              title: 'Languages',
              controller: _languageController,
              values: _languages,
            ),
            const SizedBox(height: 16),
            PageHeader(
              title: 'Projects',
              trailing: FilledButton.tonal(
                onPressed: () => _editProject(),
                child: const Text('Add project'),
              ),
            ),
            ..._projects.map(
              (project) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        project.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (project.source == 'github') ...[
                        const SizedBox(height: 4),
                        const Chip(label: Text('Imported from GitHub')),
                      ],
                      const SizedBox(height: 4),
                      Text(project.desc),
                      Text(project.link),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (project.source == 'github')
                            TextButton.icon(
                              onPressed: () => _openProjectViva(project),
                              icon: const Icon(Icons.quiz_outlined),
                              label: const Text('Take viva'),
                            ),
                          TextButton.icon(
                            onPressed: () => _editProject(project),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit'),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _projects.remove(project);
                              });
                            },
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Delete'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Preferred roles'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: preferredRoles
                  .map(
                    (role) => FilterChip(
                      label: Text(role),
                      selected: _preferredRoles.contains(role),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _preferredRoles.add(role);
                          } else {
                            _preferredRoles.remove(role);
                          }
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _jobPreference.isEmpty ? null : _jobPreference,
              decoration: const InputDecoration(
                labelText: 'Job or internship',
                border: OutlineInputBorder(),
              ),
              items: const ['job', 'internship']
                  .map(
                    (type) => DropdownMenuItem(value: type, child: Text(type)),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _jobPreference = value ?? '';
                });
              },
            ),
            const SizedBox(height: 16),
            _chipEditor(
              title: 'Preferred locations',
              controller: _locationController,
              values: _preferredLocations,
            ),
          ],
        );
      case 5:
        return Card(
          child: SwitchListTile(
            title: const Text('Let HR see my profile and contact me'),
            subtitle: const Text('Off by default'),
            value: _hrVisible,
            onChanged: (value) {
              setState(() {
                _hrVisible = value;
              });
            },
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _field(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) =>
          value?.trim().isEmpty ?? true ? '$label is required' : null,
    );
  }

  Widget _chipEditor({
    required String title,
    required TextEditingController controller,
    required List<String> values,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 220,
              child: TextField(
                controller: controller,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                onSubmitted: (_) => _addChip(controller, values),
              ),
            ),
            IconButton.filled(
              onPressed: () => _addChip(controller, values),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: values
              .map(
                (value) => InputChip(
                  label: Text(value),
                  onDeleted: () {
                    setState(() {
                      values.remove(value);
                    });
                  },
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  void _addChip(TextEditingController controller, List<String> values) {
    final value = controller.text.trim();
    if (value.isEmpty || values.contains(value)) {
      return;
    }
    setState(() {
      values.add(value);
      controller.clear();
    });
  }

  Future<void> _fetchGitHubProjects() async {
    if (_isFetchingGitHub) {
      return;
    }
    setState(() {
      _isFetchingGitHub = true;
      _githubError = null;
      _githubMessage = null;
      _githubRepositories = <GitHubRepository>[];
      _selectedGitHubRepositories.clear();
    });
    try {
      final repositories = await const GitHubProjectsService()
          .fetchPublicRepositories(_githubController.text);
      if (!mounted) {
        return;
      }
      setState(() {
        _githubRepositories = repositories;
        if (repositories.isEmpty) {
          _githubMessage = 'No public non-fork repositories found.';
        }
      });
    } on GitHubProjectsException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _githubError = error.userMessage;
      });
    } catch (error, stackTrace) {
      logPageError('GitHub project import', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _githubError = 'Unable to fetch GitHub projects: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isFetchingGitHub = false;
        });
      }
    }
  }

  void _importGitHubProjects() {
    final selected = _githubRepositories.where(
      (repository) => _selectedGitHubRepositories.contains(repository.url),
    );
    if (_selectedGitHubRepositories.isEmpty) {
      return;
    }
    setState(() {
      final updated = mergeGitHubRepositories(_projects, selected);
      final importedCount = updated.length - _projects.length;
      _projects = updated;
      _selectedGitHubRepositories.clear();
      _githubMessage = importedCount == 0
          ? 'The selected repositories are already in your project list.'
          : 'Imported $importedCount project${importedCount == 1 ? '' : 's'} from GitHub.';
    });
  }

  Widget _githubProjectImporter() {
    return SectionCard(
      title: 'Import from GitHub',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Public repositories only. Forks are skipped.'),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('github-username'),
            controller: _githubController,
            enabled: !_isFetchingGitHub,
            decoration: const InputDecoration(
              labelText: 'GitHub username or profile URL',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) {
              if (_githubError != null || _githubMessage != null) {
                setState(() {
                  _githubError = null;
                  _githubMessage = null;
                });
              }
            },
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            key: const ValueKey('fetch-github-projects'),
            onPressed: _isFetchingGitHub ? null : _fetchGitHubProjects,
            child: Text(
              _isFetchingGitHub ? 'Fetching projects…' : 'Fetch projects',
            ),
          ),
          if (_isFetchingGitHub) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_githubError != null) ...[
            const SizedBox(height: 12),
            Text(
              _githubError!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (_githubMessage != null) ...[
            const SizedBox(height: 12),
            Text(_githubMessage!),
          ],
          if (_githubRepositories.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._githubRepositories.map(
              (repository) => CheckboxListTile(
                key: ValueKey('github-repo-${repository.url}'),
                contentPadding: EdgeInsets.zero,
                value: _selectedGitHubRepositories.contains(repository.url),
                title: Text(repository.name),
                subtitle: Text(
                  <String>[
                    if (repository.description.isNotEmpty)
                      repository.description,
                    if (repository.language.isNotEmpty)
                      'Language: ${repository.language}',
                  ].join('\n'),
                ),
                onChanged: (selected) {
                  setState(() {
                    if (selected == true) {
                      _selectedGitHubRepositories.add(repository.url);
                    } else {
                      _selectedGitHubRepositories.remove(repository.url);
                    }
                  });
                },
              ),
            ),
            FilledButton(
              key: const ValueKey('import-github-projects'),
              onPressed: _selectedGitHubRepositories.isEmpty
                  ? null
                  : _importGitHubProjects,
              child: Text(
                'Import selected (${_selectedGitHubRepositories.length})',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _editProject([UserProject? existing]) async {
    final project = await showDialog<UserProject>(
      context: context,
      builder: (_) => _ProjectDialog(project: existing),
    );
    if (project == null || !mounted) {
      return;
    }
    setState(() {
      if (existing == null) {
        _projects.add(project);
      } else {
        final index = _projects.indexOf(existing);
        if (index >= 0) {
          _projects[index] = project;
        }
      }
    });
  }

  void _openProjectViva(UserProject project) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProjectVivaPage(project: project),
      ),
    );
  }

  void _openResumeBuilder() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResumeBuilderPage(user: widget.user),
      ),
    );
  }
}

class _ProjectDialog extends StatefulWidget {
  const _ProjectDialog({this.project});

  final UserProject? project;

  @override
  State<_ProjectDialog> createState() => _ProjectDialogState();
}

class _ProjectDialogState extends State<_ProjectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _linkController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final project = widget.project;
    if (project != null) {
      _titleController.text = project.title;
      _descController.text = project.desc;
      _linkController.text = project.link;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _linkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.project == null ? 'Add project' : 'Edit project'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value?.trim().isEmpty ?? true ? 'Title is required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value?.trim().isEmpty ?? true
                  ? 'Description is required'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _linkController,
              decoration: const InputDecoration(
                labelText: 'Link',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value?.trim().isEmpty ?? true ? 'Link is required' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            Navigator.pop(
              context,
              UserProject(
                title: _titleController.text.trim(),
                desc: _descController.text.trim(),
                link: _linkController.text.trim(),
                source: widget.project?.source ?? '',
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

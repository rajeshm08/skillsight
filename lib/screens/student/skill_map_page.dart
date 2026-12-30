// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../../data/skills.dart';
import '../../models/app_user.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';

class SkillMapPage extends StatefulWidget {
  const SkillMapPage({super.key, required this.onTakeTest});

  final VoidCallback onTakeTest;

  @override
  State<SkillMapPage> createState() => _SkillMapPageState();
}

class _SkillMapPageState extends State<SkillMapPage> {
  String? _selectedRole;

  static const _roles = <String, _RoleMap>{
    'Frontend Developer': _RoleMap(
      requiredSkills: <_SkillRequirement>[
        _SkillRequirement('JavaScript', 70, 'Build an interactive UI'),
        _SkillRequirement('HTML & CSS', 60, 'Build a semantic responsive page'),
      ],
    ),
    'Flutter Developer': _RoleMap(
      requiredSkills: <_SkillRequirement>[
        _SkillRequirement('Flutter/Dart', 70, 'Build a small stateful screen'),
        _SkillRequirement('JavaScript', 40, 'Review JavaScript basics'),
      ],
    ),
    'Data Analyst': _RoleMap(
      requiredSkills: <_SkillRequirement>[
        _SkillRequirement('SQL', 70, 'Practice joins and aggregates'),
        _SkillRequirement('Python', 70, 'Practice data cleaning'),
        _SkillRequirement('Excel', 60, 'Practice formulas and pivots'),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: UserService().streamCurrentUser(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const PageLoading();
        }
        if (snapshot.hasError) {
          logPageError('Skill Map', snapshot.error!, snapshot.stackTrace);
          return PageError(
            message: 'Unable to load your skill map.',
            onRetry: () => setState(() {}),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return const PageEmpty(message: 'Your profile was not found.');
        }

        final selectedRole =
            _selectedRole ??
            (_roles.containsKey(user.dreamRole)
                ? user.dreamRole
                : 'Frontend Developer');
        final role = _roles[selectedRole]!;
        final verifiedCount = role.requiredSkills
            .where(
              (requirement) =>
                  (user.verifiedSkills[requirement.skill]?.score ?? 0) >=
                  requirement.minimum,
            )
            .length;
        final missingCount = role.requiredSkills.length - verifiedCount;
        final progress = verifiedCount / role.requiredSkills.length;
        final primaryTestSkill = role.requiredSkills
            .where(
              (requirement) =>
                  (user.verifiedSkills[requirement.skill]?.score ?? 0) <
                      requirement.minimum &&
                  hasSkillTest(requirement.skill),
            )
            .firstOrNull
            ?.skill;

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.sidebar,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Skill Map',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: AppColors.onPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'See the verified skills needed for your target role.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.sidebarText),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SectionCard(
              title: 'Choose your target role',
              child: DropdownButtonFormField<String>(
                initialValue: selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Target role',
                  border: OutlineInputBorder(),
                ),
                items: _roles.keys
                    .map(
                      (roleName) => DropdownMenuItem(
                        value: roleName,
                        child: Text(roleName),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedRole = value;
                    });
                  }
                },
              ),
            ),
            const SizedBox(height: 20),
            SectionCard(
              title: '$missingCount skills away',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(value: progress),
                  const SizedBox(height: 8),
                  Text(
                    '$verifiedCount of ${role.requiredSkills.length} skills verified',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ...role.requiredSkills.map((requirement) {
              final verifiedSkill = user.verifiedSkills[requirement.skill];
              final score = verifiedSkill?.score;
              final verified = score != null && score >= requirement.minimum;
              final testAvailable = hasSkillTest(requirement.skill);
              return SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          requirement.skill,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Chip(
                          label: Text(
                            verified
                                ? 'Verified · $score'
                                : 'Missing · ${score ?? 0}',
                          ),
                        ),
                        if (verifiedSkill != null)
                          Chip(
                            label: Text(
                              verifiedSkill.method == 'practical'
                                  ? 'Verified (practical)'
                                  : 'Verified (MCQ)',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('Minimum score: ${requirement.minimum}'),
                    if (!verified) ...[
                      const SizedBox(height: 8),
                      Text('Learning step: ${requirement.learningStep}'),
                      const SizedBox(height: 12),
                      if (testAvailable)
                        requirement.skill == primaryTestSkill
                            ? FilledButton(
                                onPressed: widget.onTakeTest,
                                child: const Text('Take test'),
                              )
                            : OutlinedButton(
                                onPressed: widget.onTakeTest,
                                child: const Text('Take test'),
                              )
                      else
                        const Chip(label: Text('Test coming soon')),
                    ],
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _RoleMap {
  const _RoleMap({required this.requiredSkills});

  final List<_SkillRequirement> requiredSkills;
}

class _SkillRequirement {
  const _SkillRequirement(this.skill, this.minimum, this.learningStep);

  final String skill;
  final int minimum;
  final String learningStep;
}

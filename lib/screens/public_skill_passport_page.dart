// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../domain/skill_passport.dart';
import '../services/skill_passport_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/page_state.dart';

class PublicSkillPassportPage extends StatefulWidget {
  const PublicSkillPassportPage({super.key, required this.passportId});

  final String passportId;

  @override
  State<PublicSkillPassportPage> createState() =>
      _PublicSkillPassportPageState();
}

class _PublicSkillPassportPageState extends State<PublicSkillPassportPage> {
  final _service = SkillPassportService();
  late Future<SkillPassportSnapshot?> _passportFuture;

  @override
  void initState() {
    super.initState();
    _passportFuture = _loadPassport();
  }

  Future<SkillPassportSnapshot?> _loadPassport() =>
      _service.getPublicPassport(widget.passportId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SkillSight Skill Passport')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: FutureBuilder<SkillPassportSnapshot?>(
              future: _passportFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  logPageError(
                    'Public Skill Passport',
                    snapshot.error!,
                    snapshot.stackTrace,
                  );
                  return ErrorState(
                    message: 'Unable to load this Skill Passport.',
                    onRetry: () {
                      setState(() {
                        _passportFuture = _loadPassport();
                      });
                    },
                  );
                }
                final data = snapshot.data;
                if (data == null) {
                  return const EmptyState(
                    message: 'This Skill Passport link is invalid or no longer shared.',
                    icon: Icons.link_off,
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data.passport.name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Skill Passport · Shared read only',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final section in data.passport.sections)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _sectionCard(
                          context,
                          section,
                          data.items
                              .where((item) => item.section == section)
                              .toList(),
                        ),
                      ),
                    const Text(
                      'Explained project results are not proof of project ownership.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Scored in the browser. Prototype.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionCard(
    BuildContext context,
    String section,
    List<SkillPassportItem> items,
  ) {
    final title = _sectionTitle(section);
    if (items.isEmpty) {
      return SectionCard(
        title: title,
        child: const Text('No saved items in this section.'),
      );
    }

    return SectionCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((item) => _item(context, item)).toList(),
      ),
    );
  }

  Widget _item(BuildContext context, SkillPassportItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: switch (item.section) {
        'skills' => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.skill!, style: Theme.of(context).textTheme.titleMedium),
            Text(
              '${item.score}/100 · ${item.level} · ${_method(item.method!)}',
            ),
          ],
        ),
        'projects' => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Chip(label: Text('Explained')),
            SelectableText(item.link!),
            Text('Project Viva score: ${item.score}/100'),
          ],
        ),
        'achievements' => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  item.name!,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Chip(label: Text('Self-reported')),
              ],
            ),
            Text(_formatDate(item.date!)),
          ],
        ),
        'growth' => Text(
          '${item.skill}: ${item.score}/100 · ${_formatDate(item.date!)}',
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }

  String _sectionTitle(String section) => switch (section) {
    'skills' => 'Verified skills',
    'projects' => 'Explained projects',
    'achievements' => 'Achievements',
    'growth' => 'Growth timeline',
    _ => section,
  };

  String _method(String method) => method == 'practical' ? 'Practical' : 'MCQ';

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();
    final month = localDate.month.toString().padLeft(2, '0');
    final day = localDate.day.toString().padLeft(2, '0');
    return '${localDate.year}-$month-$day';
  }
}

// ignore_for_file: deprecated_member_use

import 'dart:js_interop';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../../data/skills.dart';
import '../../domain/batch_insights_logic.dart';
import '../../models/app_user.dart';
import '../../models/test_result.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';

class BatchInsightsPage extends StatefulWidget {
  const BatchInsightsPage({super.key});

  @override
  State<BatchInsightsPage> createState() => _BatchInsightsPageState();
}

class _BatchInsightsPageState extends State<BatchInsightsPage> {
  static const _allFilter = '';
  static const _resultQuerySize = 9;

  String _college = _allFilter;
  String _year = _allFilter;
  final Set<String> _requiredSkills = <String>{};
  int _minimumScore = 70;
  String? _resultsKey;
  Future<Map<String, Map<String, int>>>? _resultsFuture;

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
          logPageError(
            'Batch insights students',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return ErrorState(
            message: 'Unable to load students who shared their profile.',
            onRetry: () => setState(() {}),
          );
        }

        final students =
            snapshot.data?.docs
                .map((doc) => AppUser.fromMap(doc.data(), doc.id))
                .toList(growable: false) ??
            const <AppUser>[];
        final resultsFuture = _resultsFor(students);

        return FutureBuilder<Map<String, Map<String, int>>>(
          future: resultsFuture,
          builder: (context, resultsSnapshot) {
            if (resultsSnapshot.connectionState == ConnectionState.waiting) {
              return const PageLoading();
            }
            if (resultsSnapshot.hasError) {
              logPageError(
                'Batch insights results',
                resultsSnapshot.error!,
                resultsSnapshot.stackTrace,
              );
              return ErrorState(
                message: "Unable to load shared students' test results.",
                onRetry: () => setState(() {
                  _resultsKey = null;
                  _resultsFuture = null;
                }),
              );
            }

            final scoresByStudent =
                resultsSnapshot.data ?? const <String, Map<String, int>>{};
            final allRecords = students
                .map(
                  (student) => BatchStudentResults(
                    student: student,
                    scores: scoresByStudent[student.uid] ?? const {},
                  ),
                )
                .toList(growable: false);
            return _buildInsights(context, allRecords);
          },
        );
      },
    );
  }

  Future<Map<String, Map<String, int>>> _resultsFor(List<AppUser> students) {
    final uids = students.map((student) => student.uid).toList(growable: false);
    final key = uids.join('\u001f');
    if (_resultsFuture == null || _resultsKey != key) {
      _resultsKey = key;
      _resultsFuture = _loadResults(uids);
    }
    return _resultsFuture!;
  }

  Future<Map<String, Map<String, int>>> _loadResults(List<String> uids) async {
    final latestResults = <String, Map<String, TestResult>>{
      for (final uid in uids) uid: <String, TestResult>{},
    };
    final collection = FirebaseFirestore.instance.collection('testResults');

    for (var start = 0; start < uids.length; start += _resultQuerySize) {
      final batch = uids.skip(start).take(_resultQuerySize).toList();
      final snapshot = await collection.where('uid', whereIn: batch).get();
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final rawSkill = data['skill'];
        final rawTotal = data['total'];
        if (rawSkill is! String || rawSkill.trim().isEmpty) {
          debugPrint('Skipping a Batch Insights result without a skill.');
          continue;
        }
        if (rawTotal == null ||
            (rawTotal is! num && int.tryParse(rawTotal.toString()) == null)) {
          debugPrint(
            'Skipping a Batch Insights result without a numeric score.',
          );
          continue;
        }
        final result = TestResult.fromMap(data, doc.id);
        if (result.total < 0 || result.total > 100) {
          debugPrint('Skipping a Batch Insights result with an invalid score.');
          continue;
        }
        final bySkill = latestResults[result.uid];
        if (bySkill == null) {
          continue;
        }
        final skill = skillDisplayName(result.skill);
        final existing = bySkill[skill];
        if (existing == null || _isNewerResult(result, existing)) {
          bySkill[skill] = result;
        }
      }
    }

    return <String, Map<String, int>>{
      for (final entry in latestResults.entries)
        entry.key: <String, int>{
          for (final score in entry.value.entries) score.key: score.value.total,
        },
    };
  }

  bool _isNewerResult(TestResult candidate, TestResult existing) {
    final candidateDate = candidate.createdAt;
    final existingDate = existing.createdAt;
    return candidateDate != null &&
        (existingDate == null || candidateDate.isAfter(existingDate));
  }

  Widget _buildInsights(
    BuildContext context,
    List<BatchStudentResults> allRecords,
  ) {
    final colleges = _filterOptions(
      allRecords.map((record) => record.student.college),
    );
    final years = _filterOptions(
      allRecords.map((record) => record.student.year),
    );
    final selectedCollege = colleges.contains(_college) ? _college : _allFilter;
    final selectedYear = years.contains(_year) ? _year : _allFilter;
    final records = allRecords
        .where(
          (record) =>
              (selectedCollege == _allFilter ||
                  record.student.college == selectedCollege) &&
              (selectedYear == _allFilter ||
                  record.student.year == selectedYear),
        )
        .toList(growable: false);
    final summary = calculateBatchInsights(records, masterSkills);
    final readyStudents = studentsReadyForSkills(
      students: records,
      requiredSkills: _requiredSkills.toList(growable: false),
      minimumScore: _minimumScore,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 760;
        return ListView(
          padding: EdgeInsets.all(narrow ? 16 : 24),
          children: [
            Container(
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
                    'Batch Insights',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(color: AppColors.onPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'See strengths and training needs in shared profiles.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.sidebarText),
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _filterDropdown(
                  label: 'College',
                  value: selectedCollege,
                  options: colleges,
                  allLabel: 'All colleges',
                  onChanged: (value) => setState(() => _college = value),
                ),
                _filterDropdown(
                  label: 'Year',
                  value: selectedYear,
                  options: years,
                  allLabel: 'All years',
                  onChanged: (value) => setState(() => _year = value),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _summaryTiles(context, summary, narrow),
            const SizedBox(height: 8),
            Text(
              'Based on ${summary.totalStudents} students who shared their profile.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            _skillBreakdown(context, summary),
            const SizedBox(height: 16),
            _needsTraining(context, summary),
            const SizedBox(height: 16),
            _readyForRole(context, records, readyStudents, narrow),
          ],
        );
      },
    );
  }

  List<String> _filterOptions(Iterable<String> values) {
    final options =
        values.where((value) => value.trim().isNotEmpty).toSet().toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return options;
  }

  Widget _filterDropdown({
    required String label,
    required String value,
    required List<String> options,
    required String allLabel,
    required ValueChanged<String> onChanged,
  }) {
    return SizedBox(
      width: 240,
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: [
          DropdownMenuItem(value: _allFilter, child: Text(allLabel)),
          ...options.map(
            (option) => DropdownMenuItem(value: option, child: Text(option)),
          ),
        ],
        onChanged: (selected) {
          if (selected != null) {
            onChanged(selected);
          }
        },
      ),
    );
  }

  Widget _summaryTiles(
    BuildContext context,
    BatchInsightsSummary summary,
    bool narrow,
  ) {
    final tiles = [
      _summaryTile(
        context,
        'Students',
        summary.totalStudents.toString(),
        Icons.people_outline,
      ),
      _summaryTile(
        context,
        'With verified skills',
        summary.studentsWithVerifiedSkills.toString(),
        Icons.verified_outlined,
      ),
      _summaryTile(
        context,
        'Average profile completion',
        summary.averageProfileCompletion == null
            ? '—'
            : '${summary.averageProfileCompletion!.toStringAsFixed(1)}%',
        Icons.assignment_ind_outlined,
      ),
    ];
    if (narrow) {
      return Column(
        children: [
          for (var index = 0; index < tiles.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            tiles[index],
          ],
        ],
      );
    }
    return Row(
      children: [
        for (var index = 0; index < tiles.length; index++) ...[
          if (index > 0) const SizedBox(width: 12),
          Expanded(child: tiles[index]),
        ],
      ],
    );
  }

  Widget _summaryTile(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    final colors = Theme.of(context).colorScheme;
    return SectionCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _skillBreakdown(BuildContext context, BatchInsightsSummary summary) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Skills', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          for (var index = 0; index < masterSkills.length; index++) ...[
            if (index > 0) const Divider(height: 24),
            _skillCountRow(
              context,
              masterSkills[index],
              summary.skillCounts[masterSkills[index]]!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _skillCountRow(
    BuildContext context,
    String skill,
    SkillStatusCounts counts,
  ) {
    final total =
        counts.strong + counts.improving + counts.beginner + counts.notTested;
    final segments = <(int, Color)>[
      (counts.strong, AppColors.pass),
      (counts.improving, AppColors.partial),
      (counts.beginner, AppColors.fail),
      (counts.notTested, AppColors.border),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(skill, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 10,
            child: total == 0
                ? const ColoredBox(color: AppColors.border)
                : Row(
                    children: [
                      for (final segment in segments)
                        if (segment.$1 > 0)
                          Expanded(
                            flex: segment.$1,
                            child: ColoredBox(color: segment.$2),
                          ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            _countLabel('Strong', counts.strong, AppColors.pass),
            _countLabel('Improving', counts.improving, AppColors.partial),
            _countLabel('Beginner', counts.beginner, AppColors.fail),
            _countLabel('Not tested', counts.notTested, AppColors.muted),
          ],
        ),
      ],
    );
  }

  Widget _countLabel(String label, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: 6),
        Text(
          '$label: $count',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.muted, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _needsTraining(BuildContext context, BatchInsightsSummary summary) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Needs training', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (summary.needsTraining.isEmpty)
            const Text('No saved scores below 70 in this group.')
          else
            ...summary.needsTraining.map(
              (need) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(need.skill),
                trailing: Text('${need.count} students below 70'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _readyForRole(
    BuildContext context,
    List<BatchStudentResults> records,
    List<BatchStudentResults> readyStudents,
    bool narrow,
  ) {
    final requiredSkills = _requiredSkills.toList(growable: false)
      ..sort(
        (a, b) => masterSkills.indexOf(a).compareTo(masterSkills.indexOf(b)),
      );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ready for role', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Pick required skills and a minimum score. Students need a saved score for every selected skill.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final skill in masterSkills)
                FilterChip(
                  label: Text(skill),
                  selected: _requiredSkills.contains(skill),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _requiredSkills.add(skill);
                      } else {
                        _requiredSkills.remove(skill);
                      }
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Minimum score'),
              const SizedBox(width: 12),
              Expanded(
                child: Slider(
                  value: _minimumScore.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20,
                  label: '$_minimumScore',
                  onChanged: (value) =>
                      setState(() => _minimumScore = value.round()),
                ),
              ),
              SizedBox(
                width: 44,
                child: Text(
                  '$_minimumScore',
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _requiredSkills.isEmpty
                    ? 'Select at least one skill.'
                    : '${readyStudents.length} matching students',
              ),
              OutlinedButton.icon(
                onPressed: _requiredSkills.isEmpty
                    ? null
                    : () =>
                          _downloadCsv(context, readyStudents, requiredSkills),
                icon: const Icon(Icons.download_outlined),
                label: const Text('Export CSV'),
              ),
            ],
          ),
          if (_requiredSkills.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (readyStudents.isEmpty)
              const Text('No shared profiles meet every selected requirement.')
            else
              for (final student in readyStudents)
                _readyStudentCard(context, student, requiredSkills, narrow),
          ],
          if (records.isEmpty) ...[
            const SizedBox(height: 8),
            const Text('No students match the selected college and year.'),
          ],
        ],
      ),
    );
  }

  Widget _readyStudentCard(
    BuildContext context,
    BatchStudentResults record,
    List<String> requiredSkills,
    bool narrow,
  ) {
    final student = record.student;
    final details = <String>[
      student.email,
      if (student.college.isNotEmpty) student.college,
      if (student.year.isNotEmpty) student.year,
    ].where((value) => value.isNotEmpty).join(' · ');
    return Card(
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              student.name.isEmpty ? student.email : student.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (details.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(details, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final skill in requiredSkills)
                  Chip(
                    label: Text('$skill ${record.scores[skill]}'),
                    visualDensity: narrow
                        ? VisualDensity.compact
                        : VisualDensity.standard,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _downloadCsv(
    BuildContext context,
    List<BatchStudentResults> students,
    List<String> requiredSkills,
  ) {
    final body = web.document.body;
    if (body == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('CSV download is unavailable right now.')),
      );
      return;
    }

    final parts = JSArray<web.BlobPart>();
    parts.add('\uFEFF${batchStudentsCsv(students, requiredSkills)}'.toJS);
    final blob = web.Blob(
      parts,
      web.BlobPropertyBag(type: 'text/csv;charset=utf-8'),
    );
    final url = web.URL.createObjectURL(blob);
    final link = web.HTMLAnchorElement()
      ..href = url
      ..download = 'batch-insights-ready-students.csv';
    body.appendChild(link);
    link.click();
    link.remove();
    web.URL.revokeObjectURL(url);
  }
}

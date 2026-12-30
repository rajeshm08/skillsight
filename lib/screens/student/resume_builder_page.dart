// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../domain/achievement_proof.dart';
import '../../domain/project_viva.dart';
import '../../domain/resume_builder.dart';
import '../../models/app_user.dart';
import '../../services/resume_pdf_service.dart';
import '../../services/skill_passport_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/page_state.dart';

class ResumeBuilderPage extends StatefulWidget {
  const ResumeBuilderPage({super.key, required this.user});

  final AppUser user;

  @override
  State<ResumeBuilderPage> createState() => _ResumeBuilderPageState();
}

class _ResumeBuilderPageState extends State<ResumeBuilderPage> {
  final _summaryController = TextEditingController();
  final _pdfService = ResumePdfService();
  List<ResumeSection> _sections = const <ResumeSection>[];
  Map<String, Set<String>> _selectedItems = <String, Set<String>>{};
  bool _isLoading = true;
  bool _isDownloading = false;
  bool _includeSummary = false;
  String? _loadError;
  String? _downloadError;

  @override
  void initState() {
    super.initState();
    _loadResumeData();
  }

  @override
  void dispose() {
    _summaryController.dispose();
    super.dispose();
  }

  Future<void> _loadResumeData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final uid = widget.user.uid;
      final firestore = FirebaseFirestore.instance;
      final achievementsFuture = firestore
          .collection('achievementProofs')
          .doc(uid)
          .collection('items')
          .get();
      final vivaAttemptsFuture = firestore
          .collection('projectVivas')
          .doc(uid)
          .collection('attempts')
          .get();
      final passportFuture = SkillPassportService().findExistingPassport(uid);

      final achievementsSnapshot = await achievementsFuture;
      final vivaAttemptsSnapshot = await vivaAttemptsFuture;
      final passport = await passportFuture;
      final achievements = achievementsSnapshot.docs
          .map(
            (document) =>
                AchievementProof.fromMap(document.id, document.data()),
          )
          .toList();
      final explainedLinks = <String>{};
      for (final document in vivaAttemptsSnapshot.docs) {
        final data = document.data();
        final projectLink = data['projectLink'];
        final score = data['score'];
        if (projectLink is! String ||
            score is! int ||
            score < 0 ||
            score > 100) {
          throw const FormatException('Invalid saved Project Viva result.');
        }
        if (earnsProjectVivaBadge(score)) {
          explainedLinks.add(projectLink);
        }
      }
      final passportUrl = passport == null
          ? null
          : Uri.base
                .replace(
                  queryParameters: <String, String>{'passport': passport.id},
                )
                .toString();
      final sections = buildResumeSections(
        user: widget.user,
        explainedProjectLinks: explainedLinks,
        achievements: achievements,
        passportUrl: passportUrl,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _sections = sections;
        _selectedItems = <String, Set<String>>{
          for (final section in sections)
            section.id: section.items.map((item) => item.id).toSet(),
        };
      });
    } catch (error, stackTrace) {
      logPageError('Resume builder data', error, stackTrace);
      if (mounted) {
        setState(() {
          _loadError = 'Unable to load saved details for your resume.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<ResumeSection> get _includedSections => _sections
      .map(
        (section) => ResumeSection(
          id: section.id,
          title: section.title,
          items: section.items
              .where(
                (item) =>
                    _selectedItems[section.id]?.contains(item.id) ?? false,
              )
              .toList(),
        ),
      )
      .where((section) => section.items.isNotEmpty)
      .toList();

  List<ResumeSection> get _previewSections {
    final sections = _includedSections;
    final summary = _summaryController.text.trim();
    if (_includeSummary && summary.isNotEmpty) {
      sections.insert(
        0,
        ResumeSection(
          id: 'summary',
          title: 'Summary',
          items: <ResumeItem>[ResumeItem(id: 'summary_line', title: summary)],
        ),
      );
    }
    return sections;
  }

  void _setSectionSelected(ResumeSection section, bool selected) {
    setState(() {
      _selectedItems[section.id] = selected
          ? section.items.map((item) => item.id).toSet()
          : <String>{};
      _downloadError = null;
    });
  }

  void _setItemSelected(ResumeSection section, ResumeItem item, bool selected) {
    setState(() {
      final selectedItems = _selectedItems[section.id] ?? <String>{};
      if (selected) {
        selectedItems.add(item.id);
      } else {
        selectedItems.remove(item.id);
      }
      _selectedItems[section.id] = selectedItems;
      _downloadError = null;
    });
  }

  Future<void> _downloadPdf() async {
    final includedSections = _includedSections;
    final summary = _includeSummary ? _summaryController.text.trim() : '';
    if (includedSections.isEmpty && summary.isEmpty) {
      setState(() {
        _downloadError = 'Select at least one saved item or enter a summary.';
      });
      return;
    }
    setState(() {
      _isDownloading = true;
      _downloadError = null;
    });
    try {
      final downloaded = await _pdfService.download(
        sections: includedSections,
        summary: summary,
      );
      if (!downloaded) {
        throw StateError('The PDF was not downloaded.');
      }
    } catch (error, stackTrace) {
      logPageError('Resume PDF download', error, stackTrace);
      if (mounted) {
        setState(() {
          _downloadError =
              'Unable to create or download the PDF. Please retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resume Builder')),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ErrorState(message: _loadError!),
                    TextButton(
                      onPressed: _loadResumeData,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Container(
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
                          'Build your resume',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: AppColors.onPrimary),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Choose saved details to include. Nothing is added '
                          'unless it is already in your profile or you write it.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: AppColors.sidebarText),
                        ),
                      ],
                    ),
                  ),
                  SectionCard(
                    title: 'Summary',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _includeSummary,
                          title: const Text('Include my summary line'),
                          onChanged: (value) => setState(() {
                            _includeSummary = value ?? false;
                          }),
                        ),
                        TextField(
                          controller: _summaryController,
                          maxLength: 180,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Write a short summary',
                            hintText: 'Your own words only',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_sections.isEmpty)
                    const SectionCard(
                      title: 'Saved profile details',
                      child: Text('No resume details are saved yet.'),
                    ),
                  for (final section in _sections) ...[
                    _sectionEditor(section),
                    const SizedBox(height: 12),
                  ],
                  _previewCard(),
                  const SizedBox(height: 16),
                  if (_downloadError != null) ...[
                    Text(
                      _downloadError!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  FilledButton.icon(
                    onPressed: _isDownloading ? null : _downloadPdf,
                    icon: _isDownloading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_outlined),
                    label: Text(
                      _isDownloading ? 'Preparing PDF' : 'Download PDF',
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _sectionEditor(ResumeSection section) {
    final selected = _selectedItems[section.id] ?? <String>{};
    final value = selected.isEmpty
        ? false
        : selected.length == section.items.length
        ? true
        : null;
    return SectionCard(
      title: section.title,
      child: Column(
        children: [
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            tristate: true,
            value: value,
            title: Text('Include ${section.title.toLowerCase()}'),
            onChanged: (include) =>
                _setSectionSelected(section, include == true),
          ),
          for (final item in section.items)
            CheckboxListTile(
              contentPadding: const EdgeInsets.only(left: 8),
              value: selected.contains(item.id),
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(item.title),
              subtitle: item.details.isEmpty
                  ? null
                  : Text(
                      item.details.join('\n'),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted),
                    ),
              secondary: item.badge == null
                  ? null
                  : Chip(label: Text(item.badge!)),
              onChanged: (include) =>
                  _setItemSelected(section, item, include ?? false),
            ),
        ],
      ),
    );
  }

  Widget _previewCard() {
    final sections = _previewSections;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            color: AppColors.activeSidebar,
            child: Text(
              'Preview',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: AppColors.onPrimary),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: sections.isEmpty
                ? const Text(
                    'Select profile items or write a summary to preview.',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (
                        var sectionIndex = 0;
                        sectionIndex < sections.length;
                        sectionIndex++
                      ) ...[
                        if (sectionIndex > 0) const Divider(height: 28),
                        Text(
                          sections[sectionIndex].title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: AppColors.primary),
                        ),
                        const SizedBox(height: 8),
                        for (final item in sections[sectionIndex].items) ...[
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                item.title,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              if (item.badge != null)
                                Chip(label: Text(item.badge!)),
                            ],
                          ),
                          for (final detail in item.details)
                            Text(
                              detail,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.muted),
                            ),
                          if (item.qrData != null) ...[
                            const SizedBox(height: 8),
                            QrImageView(data: item.qrData!, size: 112),
                          ],
                          const SizedBox(height: 12),
                        ],
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

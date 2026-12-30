// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../domain/skill_passport.dart';
import '../services/skill_passport_service.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';
import 'page_state.dart';

class SkillPassportShareCard extends StatefulWidget {
  const SkillPassportShareCard({super.key, required this.uid});

  final String uid;

  @override
  State<SkillPassportShareCard> createState() => _SkillPassportShareCardState();
}

class _SkillPassportShareCardState extends State<SkillPassportShareCard> {
  final _service = SkillPassportService();
  final _selectedSections = Set<String>.from(skillPassportSections);
  String? _passportId;
  String? _error;
  bool _isLoading = true;
  bool _isCreating = false;
  bool _isStopping = false;
  bool _lookupFailed = false;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    setState(() {
      _isLoading = true;
      _lookupFailed = false;
      _error = null;
    });
    try {
      final existing = await _service.findExistingPassport(widget.uid);
      if (mounted) {
        setState(() {
          _passportId = existing?.id;
          if (existing != null) {
            _selectedSections
              ..clear()
              ..addAll(existing.sections);
          }
        });
      }
    } catch (error, stackTrace) {
      logPageError('Skill Passport lookup', error, stackTrace);
      if (mounted) {
        setState(() {
          _lookupFailed = true;
          _error = 'Unable to load your Skill Passport.';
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

  Future<void> _createPassport() async {
    setState(() {
      _isCreating = true;
      _error = null;
    });
    try {
      final id = await _service.createPassport(
        ownerUid: widget.uid,
        selectedSections: _selectedSections,
      );
      if (mounted) {
        setState(() {
          _passportId = id;
        });
      }
    } catch (error, stackTrace) {
      logPageError('Skill Passport create', error, stackTrace);
      if (mounted) {
        setState(() {
          _error = error is StateError
              ? error.message.toString()
              : 'Unable to create the Skill Passport. Please retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
        });
      }
    }
  }

  Future<void> _stopSharing() async {
    final id = _passportId;
    if (id == null) {
      return;
    }
    final shouldStop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop sharing this Skill Passport?'),
        content: const Text('Its public link and QR code will stop working.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Stop sharing'),
          ),
        ],
      ),
    );
    if (shouldStop != true || !mounted) {
      return;
    }
    setState(() {
      _isStopping = true;
      _error = null;
    });
    try {
      await _service.stopSharing(ownerUid: widget.uid, passportId: id);
      if (mounted && _passportId == id) {
        setState(() {
          _passportId = null;
        });
      }
    } catch (error, stackTrace) {
      logPageError('Skill Passport stop sharing', error, stackTrace);
      if (mounted) {
        setState(() {
          _error = 'Unable to stop sharing. Please retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isStopping = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = _passportId;
    final url = id == null
        ? null
        : Uri.base.replace(queryParameters: {'passport': id}).toString();
    return SectionCard(
      title: 'Skill Passport',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Choose what to share publicly. No email, phone, code, or answers '
            'are included.',
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(),
            )
          else if (_lookupFailed)
            TextButton(onPressed: _loadExisting, child: const Text('Retry'))
          else if (url == null) ...[
            for (final section in skillPassportSections)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_sectionLabel(section)),
                value: _selectedSections.contains(section),
                onChanged: _isCreating
                    ? null
                    : (selected) {
                        setState(() {
                          if (selected == true) {
                            _selectedSections.add(section);
                          } else {
                            _selectedSections.remove(section);
                          }
                        });
                      },
              ),
            FilledButton.icon(
              onPressed: _isCreating || _selectedSections.isEmpty
                  ? null
                  : _createPassport,
              icon: _isCreating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.qr_code_2),
              label: Text(
                _isCreating ? 'Creating link...' : 'Create share link',
              ),
            ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Shared sections: ${_selectedSections.map(_sectionLabel).join(', ')}',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 8),
            SelectableText(url),
            const SizedBox(height: 12),
            Center(
              child: QrImageView(
                data: url,
                version: QrVersions.auto,
                size: 200,
                semanticsLabel: 'QR code for the public Skill Passport',
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _isStopping ? null : _stopSharing,
              icon: const Icon(Icons.link_off),
              label: Text(_isStopping ? 'Stopping...' : 'Stop sharing'),
            ),
            const Text('Stop sharing to change the selected sections.'),
          ],
        ],
      ),
    );
  }

  String _sectionLabel(String section) => switch (section) {
    'skills' => 'Verified skills',
    'projects' => 'Explained projects',
    'achievements' => 'Achievements',
    'growth' => 'Growth',
    _ => section,
  };
}

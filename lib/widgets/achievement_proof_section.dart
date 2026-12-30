// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../domain/achievement_proof.dart';
import '../services/achievement_proof_service.dart';
import '../services/external_link_stub.dart'
    if (dart.library.js_interop) '../services/external_link_web.dart'
    as external_link;
import '../theme/app_theme.dart';
import 'app_widgets.dart';
import 'page_state.dart';

class AchievementProofSection extends StatefulWidget {
  const AchievementProofSection({
    super.key,
    required this.uid,
    required this.isOwner,
  });

  final String uid;
  final bool isOwner;

  @override
  State<AchievementProofSection> createState() =>
      _AchievementProofSectionState();
}

class _AchievementProofSectionState extends State<AchievementProofSection> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _proofs;
  final Set<String> _savingReviews = <String>{};
  String? _saveError;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _watchProofs();
  }

  @override
  void didUpdateWidget(covariant AchievementProofSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _watchProofs();
    }
  }

  void _watchProofs() {
    try {
      _proofs = FirebaseFirestore.instance
          .collection('achievementProofs')
          .doc(widget.uid)
          .collection('items')
          .orderBy('date', descending: true)
          .snapshots();
      _loadError = null;
    } on FirebaseException catch (error, stackTrace) {
      logPageError('Achievement proofs initialization', error, stackTrace);
      _loadError = 'Unable to load achievement proof.';
      _proofs = const Stream.empty();
    }
  }

  Future<void> _addProof() async {
    final proof = await showDialog<AchievementProofDraft>(
      context: context,
      builder: (_) => const _AchievementProofDialog(),
    );
    if (proof == null || !mounted) {
      return;
    }
    setState(() {
      _saveError = null;
    });
    try {
      await AchievementProofService().addProof(
        ownerUid: widget.uid,
        proof: proof,
      );
    } catch (error, stackTrace) {
      logPageError('Achievement proof save', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _saveError = 'Unable to save this achievement. Please retry.';
      });
    }
  }

  Future<void> _markChecked(String achievementId) async {
    final hrUid = FirebaseAuth.instance.currentUser?.uid;
    if (hrUid == null) {
      setState(() {
        _saveError = 'You must be signed in as HR.';
      });
      return;
    }
    setState(() {
      _savingReviews.add(achievementId);
      _saveError = null;
    });
    try {
      await AchievementProofService().markCheckedByHr(
        hrUid: hrUid,
        studentUid: widget.uid,
        achievementId: achievementId,
      );
    } catch (error, stackTrace) {
      logPageError('Achievement HR check', error, stackTrace);
      if (!mounted) {
        return;
      }
      setState(() {
        _saveError = 'Unable to mark this achievement as checked.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _savingReviews.remove(achievementId);
        });
      }
    }
  }

  Future<void> _openCertificate(String link) async {
    try {
      await external_link.openExternalLink(Uri.parse(link));
    } on Object catch (error, stackTrace) {
      logPageError('Open achievement certificate', error, stackTrace);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open the certificate link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return SectionCard(
        title: 'Achievement proof',
        child: ErrorState(message: _loadError!),
      );
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _proofs,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          logPageError(
            'Achievement proofs',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return const SectionCard(
            title: 'Achievement proof',
            child: ErrorState(message: 'Unable to load achievement proof.'),
          );
        }

        late final List<AchievementProof> proofs;
        try {
          proofs = (snapshot.data?.docs ?? [])
              .map(
                (document) =>
                    AchievementProof.fromMap(document.id, document.data()),
              )
              .toList();
        } on FormatException catch (error, stackTrace) {
          logPageError('Achievement proof data', error, stackTrace);
          return const SectionCard(
            title: 'Achievement proof',
            child: ErrorState(
              message: 'Achievement proof contains invalid data.',
            ),
          );
        }

        return SectionCard(
          title: 'Achievement proof',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.isOwner)
                const Text(
                  'These achievements are self-reported and are not '
                  'automatically verified.',
                )
              else
                const Text(
                  'Your “Checked by HR” mark is private to your HR account '
                  'and does not change the student’s self-reported entry.',
                ),
              if (snapshot.connectionState == ConnectionState.waiting) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (proofs.isEmpty &&
                  snapshot.connectionState != ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('No hackathon or competition entries yet.'),
                ),
              for (final proof in proofs) _proofCard(proof),
              if (_saveError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _saveError!,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (widget.isOwner) ...[
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: _addProof,
                  icon: const Icon(Icons.add),
                  label: const Text('Add achievement proof'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _proofCard(AchievementProof proof) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  proof.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Chip(
                  avatar: Icon(
                    Icons.edit_note_outlined,
                    size: 16,
                    color: AppColors.partial,
                  ),
                  label: Text('Self-reported'),
                  backgroundColor: AppColors.primarySoft,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Date: ${formatAchievementDate(proof.date)}'),
            Text('What I did: ${proof.whatIDid}'),
            TextButton.icon(
              onPressed: () => _openCertificate(proof.certificateLink),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open certificate link'),
            ),
            if (!widget.isOwner) _hrReview(proof),
          ],
        ),
      ),
    );
  }

  Widget _hrReview(AchievementProof proof) {
    final hrUid = FirebaseAuth.instance.currentUser?.uid;
    if (hrUid == null) {
      return const Text('Sign in as HR to mark this entry.');
    }
    final reviewId = '${widget.uid}_${proof.id}';
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('achievementReviews')
          .doc(hrUid)
          .collection('items')
          .doc(reviewId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          logPageError(
            'Achievement review',
            snapshot.error!,
            snapshot.stackTrace,
          );
          return const ErrorState(
            message: 'Unable to load your review status.',
          );
        }
        if (snapshot.data?.exists == true) {
          return const Chip(label: Text('Checked by HR'));
        }
        return OutlinedButton.icon(
          onPressed: _savingReviews.contains(proof.id)
              ? null
              : () => _markChecked(proof.id),
          icon: const Icon(Icons.verified_outlined),
          label: const Text('Mark checked by HR'),
        );
      },
    );
  }
}

class _AchievementProofDialog extends StatefulWidget {
  const _AchievementProofDialog();

  @override
  State<_AchievementProofDialog> createState() =>
      _AchievementProofDialogState();
}

class _AchievementProofDialogState extends State<_AchievementProofDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _linkController = TextEditingController();
  final _whatIDidController = TextEditingController();
  DateTime? _date;
  String? _dateError;

  @override
  void dispose() {
    _nameController.dispose();
    _linkController.dispose();
    _whatIDidController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 5),
    );
    if (selected != null && mounted) {
      setState(() {
        _date = selected;
        _dateError = null;
      });
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_date == null) {
      setState(() {
        _dateError = 'Choose the event date.';
      });
      return;
    }
    Navigator.of(context).pop(
      AchievementProofDraft(
        name: _nameController.text,
        date: _date!,
        certificateLink: _linkController.text,
        whatIDid: _whatIDidController.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add achievement proof'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Hackathon or competition name',
                ),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  return name.length < 2 ? 'Enter a name.' : null;
                },
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    _date == null
                        ? 'Choose date'
                        : formatAchievementDate(_date!),
                  ),
                ),
              ),
              if (_dateError != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _dateError!,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              TextFormField(
                controller: _linkController,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Certificate link (HTTPS)',
                ),
                validator: (value) =>
                    isValidAchievementCertificateLink(value ?? '')
                    ? null
                    : 'Enter a valid HTTPS link.',
              ),
              TextFormField(
                controller: _whatIDidController,
                minLines: 3,
                maxLines: 6,
                maxLength: 2000,
                decoration: const InputDecoration(labelText: 'What I did'),
                validator: (value) {
                  final description = value?.trim() ?? '';
                  return description.length < 5
                      ? 'Describe your contribution.'
                      : null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save self-reported proof'),
        ),
      ],
    );
  }
}

// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../services/public_proof_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../widgets/page_state.dart';

class PublicProofPage extends StatefulWidget {
  const PublicProofPage({super.key, required this.proofId});

  final String proofId;

  @override
  State<PublicProofPage> createState() => _PublicProofPageState();
}

class _PublicProofPageState extends State<PublicProofPage> {
  final _service = PublicProofService();
  late Future<PublicProof?> _proofFuture;

  @override
  void initState() {
    super.initState();
    _proofFuture = _loadProof();
  }

  Future<PublicProof?> _loadProof() => _service.getPublicProof(widget.proofId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SkillSight Proof Card')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FutureBuilder<PublicProof?>(
              future: _proofFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  logPageError(
                    'Public Proof Card',
                    snapshot.error!,
                    snapshot.stackTrace,
                  );
                  return ErrorState(
                    message: 'Unable to load this Proof Card.',
                    onRetry: () {
                      setState(() {
                        _proofFuture = _loadProof();
                      });
                    },
                  );
                }
                final proof = snapshot.data;
                if (proof == null) {
                  return const EmptyState(
                    message:
                        'This Proof Card link is invalid or no longer shared.',
                    icon: Icons.link_off,
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(24),
                            color: AppColors.sidebar,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  proof.name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(color: AppColors.onPrimary),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  proof.skill,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(color: AppColors.sidebarText),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  'VERIFIED SCORE',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: AppColors.sidebarText,
                                        letterSpacing: 1,
                                      ),
                                ),
                                Text(
                                  '${proof.score}/100',
                                  style: Theme.of(context)
                                      .textTheme
                                      .displaySmall
                                      ?.copyWith(color: AppColors.onPrimary),
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: proof.score.clamp(0, 100) / 100,
                                    color: proof.score >= 70
                                        ? AppColors.pass
                                        : proof.score >= 40
                                        ? AppColors.partial
                                        : AppColors.fail,
                                    backgroundColor: AppColors.activeSidebar,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Chip(
                                  label: Text('Level: ${proof.level}'),
                                  backgroundColor: AppColors.primarySoft,
                                ),
                                if (proof.method != null)
                                  _metadataRow(
                                    context,
                                    Icons.verified_outlined,
                                    'Verification method',
                                    proof.method == 'practical'
                                        ? 'Practical'
                                        : 'MCQ',
                                  ),
                                if (proof.testDate != null)
                                  _metadataRow(
                                    context,
                                    Icons.calendar_today_outlined,
                                    'Test date',
                                    _formatDate(proof.testDate!),
                                  ),
                                if (proof.proctoringMode != null)
                                  _metadataRow(
                                    context,
                                    Icons.visibility_outlined,
                                    'Proctoring mode',
                                    _proctoringModeLabel(proof.proctoringMode!),
                                  ),
                                if (proof.proctorWarnings != null)
                                  _metadataRow(
                                    context,
                                    Icons.flag_outlined,
                                    'Proctor warnings',
                                    '${proof.proctorWarnings}',
                                  ),
                                const SizedBox(height: 16),
                                Text(
                                  'Insights',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 8),
                                for (final line in proof.insights)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Padding(
                                          padding: EdgeInsets.only(top: 7),
                                          child: Icon(
                                            Icons.circle,
                                            size: 6,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(line)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Shared Proof Card · Read only',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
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

  Widget _metadataRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.muted),
                  ),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final utcDate = date.toUtc();
    final month = utcDate.month.toString().padLeft(2, '0');
    final day = utcDate.day.toString().padLeft(2, '0');
    return '${utcDate.year}-$month-$day';
  }

  String _proctoringModeLabel(String mode) => switch (mode) {
    'camera_and_tab' => 'Camera + tab monitoring',
    'tab_only' => 'Tab monitoring only',
    _ => mode,
  };
}

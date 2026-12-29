// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../services/public_proof_service.dart';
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
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            proof.name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            proof.skill,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Score',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            '${proof.score}/100',
                            style: Theme.of(context).textTheme.displaySmall,
                          ),
                          const SizedBox(height: 12),
                          LinearProgressIndicator(value: proof.score / 100),
                          const SizedBox(height: 12),
                          Chip(label: Text('Level: ${proof.level}')),
                          if (proof.method != null)
                            Text(
                              'Verification method: '
                              '${proof.method == 'practical' ? 'Practical' : 'MCQ'}',
                            ),
                          if (proof.testDate != null)
                            Text('Test date: ${_formatDate(proof.testDate!)}'),
                          if (proof.proctoringMode != null)
                            Text(
                              'Proctoring mode: '
                              '${_proctoringModeLabel(proof.proctoringMode!)}',
                            ),
                          if (proof.proctorWarnings != null)
                            Text('Proctor warnings: ${proof.proctorWarnings}'),
                          const SizedBox(height: 16),
                          Text(
                            'Insights',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          for (final line in proof.insights)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 7),
                                    child: Icon(Icons.circle, size: 6),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(line)),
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

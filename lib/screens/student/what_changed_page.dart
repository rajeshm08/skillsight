// ignore_for_file: deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../domain/what_changed.dart';
import '../../services/code_runner.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class WhatChangedPage extends StatefulWidget {
  const WhatChangedPage({super.key, required this.initialCode});

  final String initialCode;

  @override
  State<WhatChangedPage> createState() => _WhatChangedPageState();
}

class _WhatChangedPageState extends State<WhatChangedPage> {
  late final TextEditingController _codeController;
  final _stopwatch = Stopwatch();
  List<CodeCaseResult> _results = const <CodeCaseResult>[];
  int _attempts = 0;
  bool _isRunning = false;
  bool _savedSuccess = false;
  String? _error;
  String? _insight;

  int get _passedCount => _results.where((result) => result.passed).length;
  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: widget.initialCode);
    _stopwatch.start();
  }

  @override
  void dispose() {
    _stopwatch.stop();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _runChangedCode() async {
    setState(() {
      _isRunning = true;
      _error = null;
      _insight = null;
    });
    try {
      final results = await const CodeRunner().run(
        _codeController.text,
        whatChangedTestCases,
      );
      if (!mounted) {
        return;
      }
      _attempts++;
      setState(() {
        _results = results;
      });

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        throw StateError('Sign in to save this separate practice attempt.');
      }
      final passedCount = results.where((result) => result.passed).length;
      final seconds = _stopwatch.elapsed.inSeconds;
      await FirebaseFirestore.instance
          .collection('whatChanged')
          .doc(uid)
          .collection('attempts')
          .add(<String, dynamic>{
            'passed': passedCount == whatChangedTestCases.length,
            'attempts': _attempts,
            'seconds': seconds,
            'passedCount': passedCount,
            'testCount': whatChangedTestCases.length,
            'date': FieldValue.serverTimestamp(),
          });
      _savedSuccess = passedCount == whatChangedTestCases.length;
      if (mounted && passedCount == whatChangedTestCases.length) {
        setState(() {
          _insight = buildWhatChangedInsight(
            passed: true,
            seconds: seconds,
            passedCount: passedCount,
            testCount: whatChangedTestCases.length,
          );
        });
      }
    } catch (error, stackTrace) {
      debugPrint('Changed requirement run or save failed: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'Changed requirement run');
      if (mounted) {
        setState(() {
          _error = 'Unable to run or save this practice attempt. Please retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRunning = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('What Changed?')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _practiceHero(
            title: 'What Changed?',
            subtitle:
                'The requirement changed: return the third-largest distinct '
                'value, or null when fewer than three distinct values exist.',
          ),
          SectionCard(
            title: 'New requirement',
            child: const Text(
              'Adapt your existing JavaScript solution. This exercise runs '
              'separately and does not change your original score.',
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'JavaScript solution',
            child: TextField(
              controller: _codeController,
              minLines: 14,
              maxLines: 28,
              autocorrect: false,
              enableSuggestions: false,
              style: AppTextStyles.code,
              decoration: const InputDecoration(labelText: 'JavaScript code'),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _isRunning || _savedSuccess ? null : _runChangedCode,
                icon: _isRunning
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow),
                label: Text(
                  _isRunning ? 'Running tests' : 'Run changed solution',
                ),
              ),
              if (_attempts > 0) Text('Attempts: $_attempts'),
            ],
          ),
          if (_isRunning) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 16),
            SectionCard(
              title: 'Separate test results',
              child: Column(
                children: [
                  Text('Checks: $_passedCount/${whatChangedTestCases.length}'),
                  for (var index = 0; index < _results.length; index++)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        _results[index].passed
                            ? Icons.check_circle
                            : Icons.cancel_outlined,
                        color: _results[index].passed
                            ? AppColors.pass
                            : AppColors.fail,
                      ),
                      title: Text(whatChangedTestCases[index].label),
                      subtitle: Text(
                        _results[index].error.isNotEmpty
                            ? _results[index].error
                            : 'Expected ${_results[index].expected}; '
                                  'actual ${_results[index].actual}',
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (_insight != null) ...[
            const SizedBox(height: 16),
            SectionCard(
              title: 'Requirement met',
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle, color: AppColors.pass),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_insight!)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _practiceHero({required String title, required String subtitle}) {
    return Container(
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
            title,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppColors.onPrimary),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.sidebarText),
          ),
        ],
      ),
    );
  }
}

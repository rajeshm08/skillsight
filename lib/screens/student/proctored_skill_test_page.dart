// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../../domain/proctoring_logic.dart';
import '../../services/proctoring_bridge.dart';
import '../../theme/app_theme.dart';

class ProctoredSkillTestPage extends StatefulWidget {
  const ProctoredSkillTestPage({
    super.key,
    required this.title,
    required this.testBuilder,
    this.onEnded,
  });

  final String title;
  final Widget Function(ProctoringSession session) testBuilder;
  final VoidCallback? onEnded;

  @override
  State<ProctoredSkillTestPage> createState() => _ProctoredSkillTestPageState();
}

class _ProctoredSkillTestPageState extends State<ProctoredSkillTestPage> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final ProctoringSession _session;
  late final JSFunction _eventHandler = ((
    JSString kind,
    JSString message,
  ) => _handleProctorEvent(kind.toDart, message.toDart)).toJS;
  web.HTMLVideoElement? _video;
  bool _consentGiven = false;
  bool _starting = false;
  bool _cameraActive = false;
  bool _testStarted = false;
  bool _modelFailure = false;
  bool _ending = false;
  String? _cameraError;
  String? _modelError;
  Future<void> _warningQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _session = ProctoringSession(
      onFinish: _stopMonitoring,
      onRetake: _restartForRetake,
    );
  }

  @override
  void dispose() {
    stopProctoring();
    _session.dispose();
    super.dispose();
  }

  void _onVideoCreated(Object element) {
    final video = element as web.HTMLVideoElement;
    video
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..setAttribute('playsinline', '')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.transform = 'scaleX(-1)';
    _video = video;
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _startCamera() async {
    final video = _video;
    if (video == null || !_consentGiven || _starting) {
      return;
    }
    setState(() {
      _starting = true;
      _cameraError = null;
      _modelError = null;
    });
    try {
      final modelsLoaded = (await startProctoring(
        video,
        _eventHandler,
      ).toDart).toDart;
      if (!mounted) {
        stopProctoring();
        return;
      }
      setState(() {
        _cameraActive = true;
        _modelFailure = !modelsLoaded;
        _modelError = modelsLoaded ? null : 'The camera is ready, but the face and object detection models could not load.';
      });
      if (modelsLoaded) {
        _beginAssessment(ProctoringMode.cameraAndTab);
      }
    } catch (error) {
      stopProctoring();
      if (mounted) {
        setState(() {
          _cameraActive = false;
          _cameraError = 'Unable to start camera: $error';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _starting = false;
        });
      }
    }
  }

  Future<void> _retryModels() async {
    if (_starting) {
      return;
    }
    setState(() {
      _starting = true;
      _modelError = null;
    });
    try {
      final loaded = (await retryProctoringModels().toDart).toDart;
      if (!mounted) {
        return;
      }
      if (loaded) {
        _beginAssessment(ProctoringMode.cameraAndTab);
      } else {
        setState(() {
          _modelError = 'The detection models still could not load. Retry or continue with tab monitoring only.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _modelError = 'Unable to load the detection models: $error';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _starting = false;
        });
      }
    }
  }

  void _continueWithTabMonitoring() {
    continueWithTabOnly();
    _beginAssessment(ProctoringMode.tabOnly);
  }

  void _beginAssessment(ProctoringMode mode) {
    _session.resumeWithMode(mode);
    setState(() {
      _testStarted = true;
      _cameraActive = mode == ProctoringMode.cameraAndTab;
      _modelFailure = false;
      _modelError = null;
      _cameraError = null;
    });
  }

  void _handleProctorEvent(String kind, String message) {
    if (!mounted || _ending) {
      return;
    }
    if (kind == 'model_error') {
      _session.pauseForModelFailure();
      setState(() {
        _modelFailure = true;
        _modelError = 'Camera detection stopped: $message';
      });
      return;
    }

    final warning = kind == 'camera'
        ? _session.updateCameraViolation(message.isEmpty ? null : message)
        : kind == 'tab'
        ? _session.recordTabViolation()
        : null;
    if (warning == null) {
      return;
    }
    if (warning >= 3) {
      unawaited(_endTest());
      return;
    }
    _warningQueue = _warningQueue.then((_) async {
      if (mounted && !_ending) {
        await _showWarning(warning, message);
      }
    });
  }

  Future<void> _showWarning(int warning, String reason) async {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      return;
    }
    await navigator.push<void>(
      DialogRoute<void>(
        context: navigator.context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text('Warning $warning of 3'),
          content: Text(reason),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('I understand'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _endTest() async {
    if (_ending) {
      return;
    }
    _ending = true;
    final messenger = ScaffoldMessenger.of(context);
    await _session.end();
    if (!mounted) {
      return;
    }
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    Navigator.of(context).pop();
    widget.onEnded?.call();
    messenger.showSnackBar(
      const SnackBar(content: Text('Test ended. Please retake.')),
    );
  }

  Future<void> _exitTest() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit test?'),
        content: const Text('Your progress will not be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Continue test'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Exit without saving'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _session.end();
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _stopMonitoring() async {
    stopProctoring();
    if (mounted) {
      setState(() {
        _cameraActive = false;
      });
    }
  }

  void _restartForRetake() {
    stopProctoring();
    _session.prepareRetake();
    setState(() {
      _consentGiven = false;
      _starting = false;
      _cameraActive = false;
      _testStarted = false;
      _modelFailure = false;
      _cameraError = null;
      _modelError = null;
    });
  }

  String get _modeLabel => switch (_session.mode) {
    ProctoringMode.cameraAndTab => 'Camera + tab monitoring',
    ProctoringMode.tabOnly => 'Tab monitoring only',
    ProctoringMode.notRecorded => 'Camera not started',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildStatusHeader(),
            Expanded(
              child: !_testStarted
                  ? _modelFailure
                        ? _buildModelFallback()
                        : _buildConsent()
                  : Stack(
                      children: [
                        Positioned.fill(
                          child: Navigator(
                            key: _navigatorKey,
                            initialRoute: '/',
                            onGenerateRoute: (settings) =>
                                MaterialPageRoute<void>(
                                  settings: settings,
                                  builder: (_) => widget.testBuilder(_session),
                                ),
                          ),
                        ),
                        if (_modelFailure)
                          Positioned.fill(child: _buildModelFallbackOverlay()),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusHeader() {
    return AnimatedBuilder(
      animation: _session,
      builder: (context, _) {
        final compact = MediaQuery.sizeOf(context).width < 600;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.sidebar,
            border: Border(bottom: BorderSide(color: AppColors.activeSidebar)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: AppColors.onPrimary),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          _modeLabel,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.sidebarText),
                        ),
                        Text(
                          'Warnings: ${_session.warningCount} / 3',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.sidebarText),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ColoredBox(
                  color: AppColors.codeSurface,
                  child: SizedBox(
                    width: compact ? 88 : 120,
                    height: compact ? 56 : 72,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        HtmlElementView.fromTagName(
                          tagName: 'video',
                          onElementCreated: _onVideoCreated,
                        ),
                        if (!_cameraActive)
                          const Center(
                            child: Icon(
                              Icons.videocam_off_outlined,
                              color: AppColors.onPrimary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_testStarted)
                IconButton(
                  tooltip: 'Exit test',
                  onPressed: _exitTest,
                  icon: const Icon(Icons.close),
                  color: AppColors.sidebarText,
                )
              else
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back),
                  color: AppColors.sidebarText,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConsent() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Card(
            color: AppColors.sidebar,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Before you start',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(color: AppColors.onPrimary),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Camera permission is required. Keep your face visible, '
                    'stay in this browser tab, and keep other people and cell '
                    'phones out of view. Camera checks run in this browser; '
                    'video is never recorded or uploaded.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.sidebarText),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'A camera violation must last 2 seconds before it counts. '
                    'All violations share a 5-second cooldown. Warnings 1 and '
                    '2 explain what happened. Warning 3 ends the test without '
                    'saving a score or changing an existing verified badge.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.sidebarText),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _consentGiven,
                    onChanged: (value) =>
                        setState(() => _consentGiven = value ?? false),
                    activeColor: AppColors.primary,
                    checkColor: AppColors.onPrimary,
                    title: Text(
                      'I understand and agree to these rules.',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.onPrimary),
                    ),
                  ),
                  if (_cameraError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _cameraError!,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.sidebarText),
                    ),
                  ],
                  if (_starting) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(
                      color: AppColors.onPrimary,
                      backgroundColor: AppColors.activeSidebar,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Starting the camera and loading on-device checks…',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.sidebarText),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.sidebarText,
                          side: const BorderSide(
                            color: AppColors.activeSidebar,
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Back'),
                      ),
                      FilledButton(
                        onPressed: !_consentGiven || _starting || _video == null
                            ? null
                            : _startCamera,
                        child: Text(
                          _cameraError == null
                              ? 'Agree and enable camera'
                              : 'Retry camera permission',
                        ),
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
  }

  Widget _buildModelFallback() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _fallbackContent(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModelFallbackOverlay() {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.96),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _fallbackContent(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fallbackContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Camera detection unavailable',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Text(
          _modelError ??
              'The camera is enabled, but the detection models could not load.',
        ),
        const SizedBox(height: 12),
        const Text(
          'You can retry the models or continue with tab monitoring only. '
          'That monitoring mode will be recorded on your Proof Card.',
        ),
        if (_starting) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: _starting ? null : _retryModels,
              child: const Text('Retry'),
            ),
            FilledButton(
              onPressed: _starting ? null : _continueWithTabMonitoring,
              child: const Text('Continue with tab monitoring only'),
            ),
          ],
        ),
      ],
    );
  }
}

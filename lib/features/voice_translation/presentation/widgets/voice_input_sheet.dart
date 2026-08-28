import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/service_providers.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/mic_button.dart';
import '../../../../services/speech/speech_recognition_service.dart';
import '../../../../services/translation/language.dart';
import '../../../translation/presentation/widgets/failure_banner.dart';

/// Opens the listening sheet and returns what the user said, or null if they
/// backed out or nothing was heard.
Future<String?> showVoiceInputSheet(
  BuildContext context, {
  required Language language,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: true,
    builder: (BuildContext sheetContext) =>
        _VoiceInputSheet(language: language),
  );
}

class _VoiceInputSheet extends ConsumerStatefulWidget {
  const _VoiceInputSheet({required this.language});

  final Language language;

  @override
  ConsumerState<_VoiceInputSheet> createState() => _VoiceInputSheetState();
}

class _VoiceInputSheetState extends ConsumerState<_VoiceInputSheet> {
  StreamSubscription<SpeechResult>? _resultSub;
  StreamSubscription<bool>? _listeningSub;
  StreamSubscription<double>? _levelSub;
  StreamSubscription<AppFailure>? _failureSub;

  String _transcript = '';
  bool _isListening = false;
  double _level = 0;
  AppFailure? _failure;

  /// Resolved once and held directly.
  ///
  /// `dispose()` has to stop the microphone, and by the time it runs Riverpod
  /// has already torn `ref` down — reading the provider there throws
  /// "Cannot use ref after the widget was disposed". The service itself is
  /// owned by the container and outlives this sheet, so keeping the instance
  /// is both safe and what lets the teardown work.
  late final SpeechRecognitionService _speech;

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechServiceProvider);
    _subscribe();
    // Start as soon as the sheet appears: the user already expressed intent by
    // tapping the microphone, so making them tap again would be friction.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // A sheet dismissed within the first frame would otherwise open the
      // microphone behind a screen that is already gone.
      if (!mounted) return;
      _start();
    });
  }

  void _subscribe() {
    _resultSub = _speech.results.listen((SpeechResult result) {
      if (!mounted) return;
      setState(() => _transcript = result.text);
      if (result.isFinal && result.text.trim().isNotEmpty) {
        _finish(result.text);
      }
    });

    _listeningSub = _speech.listening.listen((bool listening) {
      if (!mounted) return;
      setState(() => _isListening = listening);
    });

    _levelSub = _speech.soundLevel.listen((double level) {
      if (!mounted) return;
      setState(() => _level = level);
    });

    _failureSub = _speech.failures.listen((AppFailure failure) {
      if (!mounted) return;
      setState(() {
        _failure = failure;
        _isListening = false;
      });
    });
  }

  Future<void> _start() async {
    setState(() {
      _failure = null;
      _transcript = '';
    });
    // Listening starts immediately; the haptic is a flourish that must not
    // delay opening the microphone.
    unawaited(HapticFeedback.mediumImpact());
    await _speech.start(widget.language);
  }

  Future<void> _stopAndUse() async {
    await _speech.stop();
    if (!mounted) return;
    if (_transcript.trim().isEmpty) {
      setState(() {
        _failure = const AppFailure(
          kind: AppFailureKind.noSpeechDetected,
          message: "I didn't hear anything. Tap the microphone to try again.",
        );
      });
      return;
    }
    _finish(_transcript);
  }

  void _finish(String text) {
    if (!mounted) return;
    Navigator.of(context).pop(text.trim());
  }

  @override
  void dispose() {
    _resultSub?.cancel();
    _listeningSub?.cancel();
    _levelSub?.cancel();
    _failureSub?.cancel();
    // Never leave the microphone open behind a closed sheet.
    unawaited(_speech.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String status = _failure != null
        ? 'Tap to try again'
        : _isListening
        ? 'Listening…'
        : _transcript.isEmpty
        ? 'Getting ready…'
        : 'Tap to use what I heard';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'Speak in ${widget.language.name}',
            style: context.texts.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            status,
            style: context.texts.bodyMedium?.copyWith(
              color: context.palette.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Center(
              child: SingleChildScrollView(
                child: Text(
                  _transcript.isEmpty ? '…' : _transcript,
                  textAlign: TextAlign.center,
                  textDirection: widget.language.textDirection,
                  style: context.texts.headlineSmall?.copyWith(
                    color: _transcript.isEmpty
                        ? context.palette.textSecondary
                        : context.palette.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          if (_failure != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            FailureBanner(failure: _failure!),
          ],
          const SizedBox(height: AppSpacing.lg),
          MicButton(
            isListening: _isListening,
            soundLevel: _level,
            label: _isListening ? 'Stop listening' : 'Start listening',
            onPressed: _isListening ? _stopAndUse : _start,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

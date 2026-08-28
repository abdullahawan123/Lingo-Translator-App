import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/providers/service_providers.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../services/translation/language.dart';

/// Plays a piece of text aloud, and stops it if tapped again.
///
/// This is the app's "show it or say it" affordance and appears next to every
/// translation, so it is a single widget rather than repeated per screen.
class SpeakButton extends ConsumerStatefulWidget {
  const SpeakButton({
    super.key,
    required this.text,
    required this.language,
    this.compact = false,
  });

  final String text;
  final Language language;

  /// Icon-only rendering for dense lists.
  final bool compact;

  @override
  ConsumerState<SpeakButton> createState() => _SpeakButtonState();
}

class _SpeakButtonState extends ConsumerState<SpeakButton> {
  StreamSubscription<bool>? _subscription;

  /// Tracks whether *this* button started the audio. The speech engine is
  /// shared, so its "speaking" signal alone can't tell two buttons apart.
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _subscription = ref
        .read(ttsServiceProvider)
        .isSpeaking
        .listen((bool speaking) {
          if (!mounted || speaking || !_isSpeaking) return;
          setState(() => _isSpeaking = false);
        });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_isSpeaking) {
      await ref.read(ttsServiceProvider).stop();
      if (mounted) setState(() => _isSpeaking = false);
      return;
    }

    setState(() => _isSpeaking = true);
    try {
      await ref
          .read(ttsServiceProvider)
          .speak(widget.text, widget.language);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSpeaking = false);
      messenger.hideCurrentSnackBar();
      AppFeedback.showFailure(context, ErrorMapper.map(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.text.trim().isNotEmpty;
    final IconData icon = _isSpeaking
        ? Icons.stop_rounded
        : Icons.volume_up_rounded;
    final String label = _isSpeaking ? 'Stop' : 'Listen';

    if (widget.compact) {
      return IconButton(
        onPressed: enabled ? _toggle : null,
        icon: Icon(icon),
        tooltip: label,
      );
    }

    return TextButton.icon(
      onPressed: enabled ? _toggle : null,
      icon: Icon(icon, size: 20),
      label: Text(label),
    );
  }
}

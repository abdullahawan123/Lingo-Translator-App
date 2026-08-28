import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// A microphone button that visibly pulses while listening.
///
/// The pulse is the only cue that the app is recording, so it is paired with a
/// semantic label that changes with state for screen-reader users.
class MicButton extends StatefulWidget {
  const MicButton({
    super.key,
    required this.isListening,
    required this.onPressed,
    this.size = AppSizes.micButtonLarge,
    this.enabled = true,
    this.soundLevel = 0,
    this.label,
  });

  final bool isListening;
  final VoidCallback? onPressed;
  final double size;
  final bool enabled;

  /// Normalised 0..1 loudness, used to make the halo react to the voice.
  final double soundLevel;

  /// Overrides the default accessibility label.
  final String? label;

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isListening) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant MicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isListening && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isListening && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool active = widget.isListening;
    final Color background = !widget.enabled
        ? scheme.surfaceContainerHighest
        : active
        ? scheme.error
        : scheme.primary;
    final Color foreground = !widget.enabled
        ? scheme.onSurfaceVariant
        : active
        ? scheme.onError
        : scheme.onPrimary;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label ?? (active ? 'Stop listening' : 'Speak'),
      child: SizedBox(
        width: widget.size * 1.6,
        height: widget.size * 1.6,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            if (active)
              AnimatedBuilder(
                animation: _controller,
                builder: (BuildContext context, Widget? child) {
                  // Two offset rings give a continuous ripple rather than a
                  // single pulse that visibly restarts.
                  return Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      _halo(_controller.value, scheme),
                      _halo((_controller.value + 0.5) % 1.0, scheme),
                    ],
                  );
                },
              ),
            SizedBox(
              width: widget.size,
              height: widget.size,
              child: Material(
                color: background,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.enabled ? widget.onPressed : null,
                  child: Icon(
                    active ? Icons.stop_rounded : Icons.mic_rounded,
                    size: widget.size * 0.42,
                    color: foreground,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _halo(double t, ColorScheme scheme) {
    final double level = widget.soundLevel.clamp(0.0, 1.0);
    final double scale = 1.0 + (t * (0.45 + level * 0.25));
    return Container(
      width: widget.size * scale,
      height: widget.size * scale,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: scheme.error.withValues(alpha: (1 - t) * 0.22),
      ),
    );
  }
}

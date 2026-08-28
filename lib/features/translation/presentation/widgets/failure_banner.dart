import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

/// An inline, non-alarming explanation of something that went wrong.
///
/// Used in place of a red error snackbar for problems the user can act on, so
/// the message stays on screen next to the button that fixes it.
class FailureBanner extends StatelessWidget {
  const FailureBanner({
    super.key,
    required this.failure,
    this.onAction,
    this.isBusy = false,
    this.onDismiss,
  });

  final AppFailure failure;

  /// Invoked by the banner's action button. When null, a permission failure
  /// still offers to open the system settings.
  final VoidCallback? onAction;

  /// Shows a spinner in place of the action, e.g. while a pack downloads.
  final bool isBusy;

  final VoidCallback? onDismiss;

  bool get _isOffline => failure.kind == AppFailureKind.offline;

  @override
  Widget build(BuildContext context) {
    // Offline is a state of the world, not a mistake, so it gets a calm
    // neutral treatment rather than an error colour.
    final Color background = _isOffline
        ? context.palette.surfaceMuted
        : context.colors.errorContainer;
    final Color foreground = _isOffline
        ? context.palette.textPrimary
        : context.colors.onErrorContainer;

    final VoidCallback? action =
        onAction ??
        (failure.isRecoverableInSettings ? openAppSettings : null);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                _isOffline ? Icons.cloud_off : Icons.info_outline,
                size: 20,
                color: foreground,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  failure.message,
                  style: context.texts.bodyMedium?.copyWith(color: foreground),
                ),
              ),
              if (onDismiss != null)
                InkResponse(
                  onTap: onDismiss,
                  radius: 20,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: Icon(Icons.close, size: 18, color: foreground),
                  ),
                ),
            ],
          ),
          if (isBusy) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  'Downloading…',
                  style: context.texts.bodySmall?.copyWith(color: foreground),
                ),
              ],
            ),
          ] else if (action != null && failure.actionLabel != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonal(
                onPressed: action,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                  ),
                ),
                child: Text(failure.actionLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../errors/app_failure.dart';

/// Presents [AppFailure]s and confirmations to the user.
///
/// Screens call these helpers instead of building their own `SnackBar`s, which
/// guarantees a raw exception can never reach the screen by accident.
class AppFeedback {
  const AppFeedback._();

  /// Shows a failure, wiring up its recovery action when it has one.
  static void showFailure(BuildContext context, AppFailure failure) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(failure.message),
        duration: const Duration(seconds: 5),
        action: failure.isRecoverableInSettings
            ? SnackBarAction(
                label: failure.actionLabel ?? 'Open settings',
                onPressed: openAppSettings,
              )
            : null,
      ),
    );
  }

  /// Shows a short confirmation such as "Copied".
  static void showMessage(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
        action: actionLabel != null && onAction != null
            ? SnackBarAction(label: actionLabel, onPressed: onAction)
            : null,
      ),
    );
  }

  /// A yes/no dialog for destructive actions such as clearing history.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Delete',
    String cancelLabel = 'Cancel',
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(cancelLabel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
                minimumSize: const Size(88, 44),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }
}

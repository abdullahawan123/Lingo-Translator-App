/// The kinds of failure the UI needs to distinguish between.
///
/// Anything the user can act on gets its own value; everything else collapses
/// into [unknown] and is shown with a generic, friendly message.
enum AppFailureKind {
  offline,
  languagePackMissing,
  languagePackDownloadFailed,
  permissionDenied,
  microphoneUnavailable,
  noSpeechDetected,
  speechUnsupportedLanguage,
  cameraUnavailable,
  noTextFound,
  storage,
  unknown,
}

/// A failure that is safe to show to a user.
///
/// Services never throw raw [Exception]s or `PlatformException`s across their
/// interface boundary — they throw this instead, so no screen ever has to know
/// what a `PlatformException` is.
class AppFailure implements Exception {
  const AppFailure({
    required this.kind,
    required this.message,
    this.actionLabel,
    this.cause,
  });

  final AppFailureKind kind;

  /// A complete, friendly sentence. Shown verbatim to the user.
  final String message;

  /// Optional label for a recovery action, e.g. "Open settings".
  final String? actionLabel;

  /// The original error. Kept for logging only — never displayed.
  final Object? cause;

  /// True when the user can fix this themselves in the system settings app.
  bool get isRecoverableInSettings =>
      kind == AppFailureKind.permissionDenied;

  @override
  String toString() => 'AppFailure($kind): $message';
}

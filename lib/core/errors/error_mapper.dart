import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import 'app_failure.dart';

/// Translates low-level errors into [AppFailure]s with human wording.
///
/// This is the single place where technical error text is allowed to be
/// inspected. Every service funnels its `catch` blocks through here.
class ErrorMapper {
  const ErrorMapper._();

  /// Maps an arbitrary [error] thrown by a plugin or platform channel.
  ///
  /// [fallback] lets a caller supply a message tailored to what the user was
  /// doing, used only when the error can't be classified.
  static AppFailure map(Object error, {String? fallback}) {
    if (error is AppFailure) return error;

    if (error is SocketException || error is HttpException) {
      return AppFailure(
        kind: AppFailureKind.offline,
        message:
            "You're offline right now. Connect to the internet and try again.",
        cause: error,
      );
    }

    if (error is TimeoutException) {
      return AppFailure(
        kind: AppFailureKind.unknown,
        message: 'That took longer than expected. Please try again.',
        cause: error,
      );
    }

    if (error is PlatformException) {
      return _mapPlatform(error, fallback: fallback);
    }

    if (error is MissingPluginException) {
      return AppFailure(
        kind: AppFailureKind.unknown,
        message: "This feature isn't available on this device.",
        cause: error,
      );
    }

    return AppFailure(
      kind: AppFailureKind.unknown,
      message: fallback ?? 'Something went wrong. Please try again.',
      cause: error,
    );
  }

  static AppFailure _mapPlatform(PlatformException error, {String? fallback}) {
    final String haystack =
        '${error.code} ${error.message ?? ''}'.toLowerCase();

    if (haystack.contains('permission')) {
      return AppFailure(
        kind: AppFailureKind.permissionDenied,
        message: _permissionMessage(haystack),
        actionLabel: 'Open settings',
        cause: error,
      );
    }

    if (haystack.contains('model') || haystack.contains('download')) {
      return AppFailure(
        kind: AppFailureKind.languagePackMissing,
        message:
            "That language pack isn't ready yet. Download it and try again.",
        actionLabel: 'Language packs',
        cause: error,
      );
    }

    if (haystack.contains('network') ||
        haystack.contains('internet') ||
        haystack.contains('unreachable')) {
      return AppFailure(
        kind: AppFailureKind.offline,
        message:
            "You're offline right now. Connect to the internet and try again.",
        cause: error,
      );
    }

    if (haystack.contains('camera')) {
      return AppFailure(
        kind: AppFailureKind.cameraUnavailable,
        message: "The camera isn't available right now.",
        cause: error,
      );
    }

    if (haystack.contains('audio') || haystack.contains('record')) {
      return AppFailure(
        kind: AppFailureKind.microphoneUnavailable,
        message: "The microphone isn't available right now.",
        cause: error,
      );
    }

    return AppFailure(
      kind: AppFailureKind.unknown,
      message: fallback ?? 'Something went wrong. Please try again.',
      cause: error,
    );
  }

  static String _permissionMessage(String haystack) {
    if (haystack.contains('camera')) {
      return 'Camera access is needed to translate what you see. '
          'You can turn it on in Settings.';
    }
    if (haystack.contains('microphone') ||
        haystack.contains('audio') ||
        haystack.contains('speech') ||
        haystack.contains('record')) {
      return 'Microphone access is needed for voice translation. '
          'You can turn it on in Settings.';
    }
    return 'This feature needs a permission that is currently turned off. '
        'You can turn it on in Settings.';
  }

  /// Speech plugins report failures as short opaque codes such as
  /// `error_no_match` or `error_speech_timeout`. These become plain sentences.
  static AppFailure mapSpeechError(String errorCode, {bool permanent = false}) {
    final String code = errorCode.toLowerCase();

    if (code.contains('no_match') || code.contains('speech_timeout')) {
      return const AppFailure(
        kind: AppFailureKind.noSpeechDetected,
        message: "I couldn't hear that. Try again a little closer to the mic.",
      );
    }
    if (code.contains('permission')) {
      return const AppFailure(
        kind: AppFailureKind.permissionDenied,
        message: 'Microphone access is needed for voice translation. '
            'You can turn it on in Settings.',
        actionLabel: 'Open settings',
      );
    }
    if (code.contains('network')) {
      return const AppFailure(
        kind: AppFailureKind.offline,
        message: 'Voice input needs an internet connection on this device. '
            'You can still type instead.',
      );
    }
    if (code.contains('busy') || code.contains('client')) {
      return const AppFailure(
        kind: AppFailureKind.microphoneUnavailable,
        message: 'The microphone is busy. Close other apps using it '
            'and try again.',
      );
    }
    if (code.contains('language') || code.contains('unsupported')) {
      return const AppFailure(
        kind: AppFailureKind.speechUnsupportedLanguage,
        message: "This device can't listen in that language yet. "
            'You can still type instead.',
      );
    }

    return AppFailure(
      kind: permanent
          ? AppFailureKind.microphoneUnavailable
          : AppFailureKind.noSpeechDetected,
      message: "I couldn't hear that. Please try again.",
    );
  }
}

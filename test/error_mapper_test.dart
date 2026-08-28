import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:translation_app/core/errors/app_failure.dart';
import 'package:translation_app/core/errors/error_mapper.dart';

void main() {
  group('ErrorMapper', () {
    /// The core promise of this class: whatever goes in, what comes out is a
    /// complete sentence with no error codes or class names in it.
    void expectHumanReadable(AppFailure failure) {
      expect(failure.message, isNotEmpty);
      expect(failure.message.trim(), endsWith('.'));
      expect(
        failure.message.toLowerCase(),
        isNot(
          anyOf(
            contains('exception'),
            contains('error_'),
            contains('null'),
            contains('platformexception'),
          ),
        ),
      );
    }

    test('passes an existing AppFailure through unchanged', () {
      const AppFailure original = AppFailure(
        kind: AppFailureKind.storage,
        message: 'Already friendly.',
      );
      expect(ErrorMapper.map(original), same(original));
    });

    test('maps a socket failure to an offline message', () {
      final AppFailure failure = ErrorMapper.map(
        const SocketException('failed host lookup'),
      );
      expect(failure.kind, AppFailureKind.offline);
      expectHumanReadable(failure);
    });

    test('maps a missing model to a language pack message', () {
      final AppFailure failure = ErrorMapper.map(
        PlatformException(code: 'MLKitError', message: 'model not downloaded'),
      );
      expect(failure.kind, AppFailureKind.languagePackMissing);
      expectHumanReadable(failure);
      expect(failure.message, isNot(contains('model')));
    });

    test('maps a camera permission denial with a settings action', () {
      final AppFailure failure = ErrorMapper.map(
        PlatformException(
          code: 'CameraAccessDenied',
          message: 'Camera permission not granted',
        ),
      );
      expect(failure.kind, AppFailureKind.permissionDenied);
      expect(failure.isRecoverableInSettings, isTrue);
      expect(failure.actionLabel, isNotNull);
      expect(failure.message, contains('Camera'));
      expectHumanReadable(failure);
    });

    test('maps an unknown error to a generic but friendly message', () {
      final AppFailure failure = ErrorMapper.map(StateError('boom'));
      expect(failure.kind, AppFailureKind.unknown);
      expectHumanReadable(failure);
    });

    test('uses the supplied fallback for unclassifiable errors', () {
      final AppFailure failure = ErrorMapper.map(
        StateError('boom'),
        fallback: 'That translation did not go through.',
      );
      expect(failure.message, 'That translation did not go through.');
    });

    test('keeps the original error for logging without showing it', () {
      final StateError cause = StateError('boom');
      final AppFailure failure = ErrorMapper.map(cause);
      expect(failure.cause, same(cause));
      expect(failure.message, isNot(contains('boom')));
    });

    group('speech errors', () {
      test('error_no_match becomes a "did not hear" message', () {
        final AppFailure failure = ErrorMapper.mapSpeechError('error_no_match');
        expect(failure.kind, AppFailureKind.noSpeechDetected);
        expectHumanReadable(failure);
      });

      test('error_speech_timeout becomes a "did not hear" message', () {
        final AppFailure failure = ErrorMapper.mapSpeechError(
          'error_speech_timeout',
        );
        expect(failure.kind, AppFailureKind.noSpeechDetected);
      });

      test('a permission error offers to open settings', () {
        final AppFailure failure = ErrorMapper.mapSpeechError(
          'error_insufficient_permissions',
        );
        expect(failure.kind, AppFailureKind.permissionDenied);
        expect(failure.actionLabel, 'Open settings');
      });

      test('a network error explains typing is still available', () {
        final AppFailure failure = ErrorMapper.mapSpeechError('error_network');
        expect(failure.kind, AppFailureKind.offline);
        expect(failure.message.toLowerCase(), contains('type'));
      });

      test('an unrecognised code still produces a usable sentence', () {
        final AppFailure failure = ErrorMapper.mapSpeechError('error_7');
        expectHumanReadable(failure);
      });
    });
  });
}

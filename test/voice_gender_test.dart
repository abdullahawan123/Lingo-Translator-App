import 'package:flutter_test/flutter_test.dart';
import 'package:translation_app/services/tts/flutter_tts_service.dart';
import 'package:translation_app/services/tts/text_to_speech_service.dart';

/// The two platforms describe voices completely differently, so the rules for
/// reading a gender out of one are worth pinning down. The sample names below
/// are real shapes returned by Google's Android engine and by iOS.
void main() {
  VoiceGender? genderOf({String? gender, String? name}) {
    return FlutterTtsService.genderOfVoice(<String, String>{
      'gender': ?gender,
      'name': ?name,
    });
  }

  group('genderOfVoice', () {
    test('trusts the declared gender when the platform reports one', () {
      // iOS 17 and newer.
      expect(genderOf(gender: 'female'), VoiceGender.female);
      expect(genderOf(gender: 'male'), VoiceGender.male);
    });

    test('ignores an unspecified gender and falls through to the name', () {
      expect(
        genderOf(gender: 'unspecified', name: 'en-us-x-sfg#female_1-local'),
        VoiceGender.female,
      );
      expect(genderOf(gender: 'unspecified', name: 'Daniel'), isNull);
    });

    test('reads the gender out of Android voice names', () {
      expect(
        genderOf(name: 'en-us-x-sfg#female_1-local'),
        VoiceGender.female,
      );
      expect(genderOf(name: 'es-es-x-eef#male_2-network'), VoiceGender.male);
    });

    test('does not read "female" as "male"', () {
      // "female" contains "male", so an order-dependent check gets this wrong.
      expect(genderOf(name: 'fr-fr-x-frd#female_3-local'), VoiceGender.female);
    });

    test('only matches "man" as a whole word', () {
      // Otherwise "germany" and "romanian" would both come back as a man.
      expect(genderOf(name: 'de-germany-x-nfh-local'), isNull);
      expect(genderOf(name: 'ro-romanian-x-jfa-local'), isNull);
      expect(genderOf(name: 'en-gb-man-2-local'), VoiceGender.male);
    });

    test('leaves opaque voice names unclassified rather than guessing', () {
      expect(genderOf(name: 'en-us-x-iom-local'), isNull);
      expect(genderOf(name: 'ja-JP-language'), isNull);
      expect(genderOf(), isNull);
    });

    test('current Android voices carry no gender at all', () {
      // Captured from a real device: the modern Google engine reports no
      // `gender` key and names that encode nothing about the speaker. The
      // `#female_1` shape the rules above handle is the older convention, and
      // is no longer what a phone actually returns.
      //
      // This is why VoiceOptions.isLabelled exists. Every one of these coming
      // back null is the normal case, not a parsing bug, and the settings
      // screen has to say so rather than claim the language has one voice.
      const List<String> fromADevice = <String>[
        'en-us-x-tpf-local',
        'es-us-x-sfb-network',
        'fr-ca-x-cab-local',
        'de-de-x-deb-network',
        'ur-PK-language',
        'ru-ru-x-rud-local',
        'vi-vn-x-vif-network',
        'pl-pl-x-bmg-network',
      ];
      for (final String name in fromADevice) {
        expect(
          genderOf(name: name),
          isNull,
          reason: '$name should not be guessed at',
        );
      }
    });
  });
}

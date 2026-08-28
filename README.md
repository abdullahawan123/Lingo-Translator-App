# Lingo

An offline-first translation app for travellers, built with Flutter.

Type or speak something, point the camera at a sign, or pick a ready-made
phrase for the situation you're in. Once a language pack is downloaded,
translation works with no internet connection, no account and no server.

## Why it costs nothing to run

Everything in V1 runs on the device:

| Capability            | Provided by                        | Cost |
| --------------------- | ---------------------------------- | ---- |
| Translation           | Google ML Kit (on-device)          | Free |
| Language detection    | Google ML Kit                      | Free |
| Text recognition/OCR  | Google ML Kit                      | Free |
| Speech to text        | The device's own recogniser        | Free |
| Text to speech        | The device's own voices            | Free |
| Storage               | SQLite on the device               | Free |
| Monetisation          | AdMob                              | Earns |

There is no backend, no paid API and no API key anywhere in the source.

## Requirements

- Flutter 3.44.2 or newer (developed against 3.44.2, Dart 3.12.2)
- Android Studio / Xcode for device builds
- Android: minSdk 24, compileSdk from the Flutter toolchain
- iOS: 15.5 or newer

## Setup

```bash
flutter pub get
flutter run
```

That is the whole setup. No environment file, no credentials, no service
account.

## Features

- **Text translation** between 59 languages, with auto-detect, swap, copy,
  share and read-aloud.
- **Situations** — 120+ hand-written phrases across 10 categories (travel,
  restaurant, hotel, transport, shopping, health, emergency, work, everyday,
  social). Tap one to see it in your chosen language.
- **Phrasebook** with search and starred phrases, saved on the device.
- **Voice input** with live transcription.
- **Conversation mode** — one large button per person, each turn translated
  and read aloud automatically.
- **Camera translation** — photograph a sign or menu, read the text, translate
  it.
- **History** grouped by Today / Yesterday / Earlier, with favourites, delete
  and delete-all.
- **Language packs** — download languages for offline use, remove them to
  reclaim space.
- **Local language, ready in advance** — with permission, the app works out
  which country the phone is in and downloads that language before it is
  needed, so landing somewhere with no signal still leaves a working
  translator. Falls back to the device locale's country when location is
  unavailable, and can be switched off in Settings.
- **Voice choice** — read translations aloud in a woman's or a man's voice,
  or leave it to the device. Which voices exist is up to the device and the
  languages installed on it, so Settings says plainly when a choice will make
  no difference for the current language.
- **Light and dark themes**, respecting the system setting.

## Android configuration

Permissions declared in `android/app/src/main/AndroidManifest.xml`:

| Permission             | Used for                                    |
| ---------------------- | ------------------------------------------- |
| `RECORD_AUDIO`         | Voice input and conversation mode           |
| `CAMERA`               | Camera translation                          |
| `INTERNET`             | Downloading language packs, ads             |
| `ACCESS_NETWORK_STATE` | The offline indicator                       |
| `ACCESS_COARSE_LOCATION` | Working out the country, to pre-fetch its language pack |

The manifest also declares a `<queries>` entry for
`android.speech.RecognitionService`, without which voice input silently fails
on Android 11 and above, and installs the ML Kit OCR model at install time via
the `com.google.mlkit.vision.DEPENDENCIES` meta-data.

## iOS configuration

`ios/Runner/Info.plist` declares `NSMicrophoneUsageDescription`,
`NSSpeechRecognitionUsageDescription`, `NSCameraUsageDescription`,
`NSPhotoLibraryUsageDescription` and `NSLocationWhenInUseUsageDescription`. Each string explains what the app does with
the permission, since iOS shows them verbatim in the prompt.

The Podfile pins `platform :ios, '15.5'`, which ML Kit requires.

## ML Kit language packs

Translation models are downloaded on demand and surfaced to users as
"language packs" in Settings → Language packs. The word "model" never appears
in the interface.

When a translation is attempted with a pack missing, the app names the missing
language and offers a Download button inline rather than failing.

The first download of any pack needs a connection. After that the language
works fully offline.

### Getting the local language in advance

`LocalPackController` (`lib/features/travel/`) runs once when the home screen
first appears. It resolves the device's country — from a coarse location fix
where permission allows, otherwise from the device locale — maps it to a
language via `CountryLanguages`, and downloads that pack if it is missing.

Every step is allowed to fail silently: no permission, no fix, no supported
language for that country and no network all end in the feature saying
nothing. Two behaviours are deliberate:

- The OS permission prompt is never the first the user hears of the feature.
  An in-app card explains it, and only a tap on **Use my location** triggers
  the system dialog.
- If the pack is missing in a country the app has already handled, it is not
  re-downloaded — the only way that state arises is the user deleting it.

## Brand assets

The icon and splash art are generated, not hand-drawn. `tool/make_brand.py`
renders every source image into `assets/branding/`; the platform outputs are
then produced by:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Both are configured at the bottom of `pubspec.yaml`. Re-run them after any
change to `assets/branding/`.

## AdMob

`AdConstants` in `lib/core/constants/app_constants.dart` uses **Google's
official test ad units by default**, so development never touches live
inventory. The Settings screen displays a "Test ads are enabled in this build"
note whenever test units are active.

Supply real unit IDs at build time:

```bash
flutter build appbundle --release \
  --dart-define=ADMOB_BANNER_ID=ca-app-pub-xxxx/yyyy \
  --dart-define=ADMOB_INTERSTITIAL_ID=ca-app-pub-xxxx/zzzz
```

You must also replace the placeholder application IDs, which are Google's
public sample values:

- `android/app/src/main/AndroidManifest.xml` →
  `com.google.android.gms.ads.APPLICATION_ID`
- `ios/Runner/Info.plist` → `GADApplicationIdentifier`

Ad placement rules are enforced centrally in `AdMobAdService`, not per screen:

- No ad on launch.
- No ad during voice input, camera translation or conversation.
- No interstitial immediately after a translation. Interstitials are only
  considered when the user moves to the History or Settings tab, and only
  after at least 12 translations and a 4-minute cooldown.
- A banner sits above the navigation bar and collapses to zero height if it
  fails to load.

## Testing

```bash
flutter analyze   # expected: No issues found!
flutter test      # 49 tests
```

Covered by the automated suite:

- The language catalogue: completeness against ML Kit's 59 languages, unique
  codes, accent-insensitive search, RTL flags, fallback resolution.
- The phrase catalogue: unique ids, every phrase in a real category, no
  placeholder text, emergency phrases short enough to read at a glance.
- `ErrorMapper`: every mapped failure is a complete sentence containing no
  exception names or error codes.
- `HistoryEntry`: database round-trip, and Today/Yesterday/Earlier boundaries.
- `LanguageSelectorBar`: renders the saved pair, swaps correctly, shows
  "Detect" rather than a language code, and handles swapping away from
  auto-detect.

### Manual testing checklist

Automated tests cannot cover the device features. Before release, verify on a
real device:

- Translation: English↔Spanish, a non-Latin script (Japanese), an RTL language
  (Arabic), empty input, very long input, emoji, numbers and URLs.
- Voice: permission granted, permission denied, silence, an unsupported
  language.
- Camera: clear text, small text, several paragraphs, poor lighting, no text
  at all.
- Offline: airplane mode with a pack downloaded (should work), and with a pack
  missing (should offer to download).
- Accessibility: large font sizes, TalkBack/VoiceOver, dark mode.

## Build

```bash
flutter build apk --release        # Android APK
flutter build appbundle --release  # Play Store
flutter build ios --release        # iOS
```

## Before publishing

These are deliberately left as placeholders rather than invented values:

1. **Application ID** — `android/app/build.gradle.kts` still uses
   `com.example.translation_app`. The Play Store rejects `com.example`.
2. **iOS bundle identifier** — set in Xcode.
3. **Signing** — the release build currently signs with the debug keys.
4. **AdMob IDs** — see above.
5. **App icon** — still the default Flutter icon.

## Known limitations

- **Camera translation is still-image, not live AR.** A photo that reliably
  reads a menu was judged more useful than an overlay that sometimes works.
- **Translation quality between two non-English languages** routes through
  English inside ML Kit, so it is weaker than translating to or from English.
- **Voice input needs a connection on some devices**, because it uses the
  platform recogniser. The app explains this rather than failing silently.
- **Text-to-speech coverage varies by device.** Where a voice is missing, the
  app says so instead of playing nothing.
- **Situations phrases are authored in English.** Tapping a phrase translates
  from English into the target language regardless of the selected source.
- **No Terms or Feedback links.** There is no website to point them at yet, and
  a button that goes nowhere would be worse than no button. About contains a
  real, readable privacy explanation instead.
- **Ads are not shown on desktop builds**, which keeps development on macOS
  working; `AdMobAdService.isSupported` gates this.
- **Speaking speed is adjustable, but not voice selection.** The installed
  voice list is device-specific and often full of raw engine identifiers, which
  would be exactly the kind of technical control this app avoids. Speed is
  exposed as Slow / Normal / Fast / Very fast rather than a number.

## Deliberately not included

- **Firebase Analytics and Crashlytics.** Both were considered and left out of
  V1. Adding them means a Firebase project, `google-services.json` /
  `GoogleService-Info.plist` in the repo, a Gradle plugin and a privacy policy
  covering data collection — real setup cost and a privacy story, in exchange
  for telemetry an app with no users yet cannot act on. The app is structured
  so they can be added later without touching feature code.
- **Accounts, backend, sync.** Not needed, and their absence is what keeps
  running costs at zero.
- **Subscriptions.** `AdService.adsEnabled` is the seam a premium tier would
  use; nothing is stubbed in the UI.

## Architecture

See [ARCHITECTURE.md](ARCHITECTURE.md).

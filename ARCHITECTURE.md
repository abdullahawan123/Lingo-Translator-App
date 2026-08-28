# Architecture

## Guiding idea

The app has one architectural bet: **the UI must never know which translation
engine is running.** V1 binds to on-device ML Kit because it costs nothing. A
cloud or AI-backed engine can be added later by writing one new class and
changing one provider — no screen changes.

Everything else follows from keeping that seam clean.

## Folder structure

```
lib/
  main.dart                 Entry point: loads preferences, builds the container
  app.dart                  MaterialApp.router, theme, text-scale clamp

  core/                     Cross-cutting, feature-agnostic
    constants/              App values, ad units, preference keys
    errors/                 AppFailure + ErrorMapper
    providers/              Service and repository wiring
    theme/                  Colours, spacing scale, ThemeData
    widgets/                AppCard, EmptyState, MicButton, AppFeedback…

  services/                 Interfaces + platform implementations
    translation/            TranslationService, LanguagePackService, catalogue
    speech/                 SpeechRecognitionService
    tts/                    TextToSpeechService
    ocr/                    OcrService
    location/               LocationService, country → language table
    storage/                AppDatabase (SQLite), PreferencesService
    ads/                    AdService, AdMob implementation, banner widget

  features/                 One folder per feature, each data/domain/presentation
    translation/
    voice_translation/
    conversation/
    camera_translation/
    phrasebook/
    history/
    travel/                 Pre-downloads the local language pack
    settings/

  routing/                  GoRouter configuration and the tab shell
```

## Layers

```
    Screens / Widgets
           │  watch / read
           ▼
    Riverpod controllers          (feature state, no platform code)
           │  call
           ▼
    Service + repository interfaces
           │  implemented by
           ▼
    ML Kit · speech_to_text · flutter_tts · camera · sqflite · AdMob
```

Dependencies only ever point downward. A widget never imports
`google_mlkit_translation`, `camera` or `sqflite`.

## The translation seam

`services/translation/translation_service.dart` declares:

```dart
abstract class TranslationService {
  Future<TranslationResult> translate({
    required String text,
    required Language source,
    required Language target,
  });
  Future<Language?> detectLanguage(String text);
  Future<void> dispose();
}
```

`MlKitTranslationService` implements it today. To add a cloud provider later:

1. Write `CloudTranslationService implements TranslationService`.
2. Change `translationServiceProvider` to return it, or to return a
   `HybridTranslationService` that tries on-device first and falls back.

No screen, controller or widget changes. That is the whole point.

`LanguagePackService` is deliberately a **separate** interface rather than
methods on `TranslationService`: a cloud engine has no packs at all, and would
simply not register one.

### Language identity

`Language` carries the code, English name, native name, a full locale for
speech, and an RTL flag. `LanguageCatalog` holds all 59 languages ML Kit
supports, plus `kAutoDetectLanguage` — a sentinel resolved by the service
before translating, so nothing downstream has to handle "auto" as a special
case.

Language codes never appear in the interface.

## State management

Riverpod throughout, with no other state library mixed in.

| Provider                | Type                    | Holds                                 |
| ----------------------- | ----------------------- | ------------------------------------- |
| `preferencesServiceProvider` | `Provider` (overridden) | Loaded before `runApp`, read synchronously |
| `settingsProvider`      | `NotifierProvider`      | Theme, auto-speak, speech rate, history opt-out |
| `languageProvider`      | `NotifierProvider`      | The source/target pair, shared app-wide |
| `translationProvider`   | `NotifierProvider`      | Input, result, loading, failure       |
| `conversationProvider`  | `NotifierProvider`      | The conversation transcript           |
| `historyListProvider`   | `AsyncNotifierProvider` | Paged history                         |
| `phraseFavoritesProvider` | `AsyncNotifierProvider` | Saved phrase ids                     |
| `languagePackStatusProvider` | `FutureProvider`   | Which packs are on the device         |
| `connectivityProvider`  | `StreamProvider`        | Online/offline                        |

`PreferencesService` is loaded in `main()` and injected via an override, so
every screen reads settings synchronously and there is no flash of defaults on
launch.

Ephemeral widget state (text controllers, a sheet's in-flight flag) stays in
`setState` where it belongs.

## Data flow: one translation

```
User taps Translate
  → TranslationController.translate()
      → reads languageProvider for the pair
      → TranslationService.translate()
          → resolves auto-detect via LanguageIdentifier
          → checks both language packs are present
          → OnDeviceTranslator.translateText()
      → writes a HistoryEntry (unless history is switched off)
      → invalidates historyListProvider so History and Recent refresh
      → AdService.recordTranslation()   (counts only; shows nothing)
      → speaks the result if auto-speak is on
  → state updates, TranslationResultCard renders
```

A history write failure is swallowed on purpose: the translation already
succeeded and the user should not see an error about a side effect.

## Error handling

Two types carry the whole policy:

- **`AppFailure`** — a failure that is safe to show. It has a `kind`, a
  complete human sentence, and an optional action label.
- **`ErrorMapper`** — the *only* place allowed to inspect technical error text.

Services catch platform exceptions and rethrow `AppFailure`. Nothing else in
the app ever sees a `PlatformException`.

```
PlatformException(MLKitError, model not downloaded)
  → "The Spanish language pack isn't on your device yet. Download it once and
     it works offline after that."  + a Download button

error_no_match
  → "I couldn't hear that. Try again a little closer to the mic."
```

Failures are presented two ways: `FailureBanner` inline, next to the button
that fixes the problem, and `AppFeedback.showFailure` as a snackbar for
transient issues. Permission failures automatically offer "Open settings".

A test asserts that every mapped message is a full sentence containing no
exception names or error codes.

## Storage

One SQLite database (`AppDatabase`), two tables:

- `translation_history` — indexed on `created_at DESC` and `is_favorite`,
  since those are the only two ways it is ever queried. Re-translating the same
  text updates the existing row rather than duplicating it, and never clears a
  favourite the user set.
- `favorite_phrases` — phrase ids only. The wording lives in the app, so saved
  phrases stay correct if the wording is later improved.

Settings and the language pair live in `SharedPreferences` via
`PreferencesService`.

Nothing leaves the device. There is no account, no sync and no analytics.

## Navigation

GoRouter with a `StatefulShellRoute.indexedStack` over four tabs — Translate,
Phrases, History, Settings — so each keeps its own stack and scroll position.

Conversation, Camera, Situations, Language packs and About are pushed onto the
root navigator above the tab bar, since they are focused tasks rather than
destinations. `errorBuilder` catches unknown routes with a screen that has a
way back, so there are no dead ends.

## Theming

`AppTheme` builds light and dark `ThemeData` from two hand-written
`ColorScheme`s. Semantic colours Material has no slot for — success, warning,
the Situations accent, primary/secondary text — live in an `AppPalette`
`ThemeExtension`, reached through `context.palette`.

No widget hard-codes a colour, and spacing comes from the `AppSpacing` /
`AppRadius` / `AppSizes` scales rather than loose numbers.

## Ads

`AdService` is an interface; `AdMobAdService` implements it and
`NoOpAdService` exists for tests and unsupported platforms. Only two files
import `google_mobile_ads`.

All placement rules live in the service. Screens never decide when an ad is
appropriate — `AppShell` simply reports that the user changed tab, and the
service applies the cooldown, the translation count and the loaded-ad check.

`adsEnabled` is the future premium switch: returning false removes every ad
surface without touching a screen.

## Prepared for, but not built

- **Premium tier** — `AdService.adsEnabled` is the flag.
- **Cloud/AI translation** — implement `TranslationService`.
- **Tone variants** (formal/casual) — `Phrase` already carries a second
  hand-written variant and the sheet already has the toggle for it. An AI
  engine would extend the same shape rather than replace it.

None of these are stubbed in the UI. Nothing in the app claims to do something
it does not do.

## Performance notes

- One `OnDeviceTranslator` is alive at a time; the previous is closed when the
  language pair changes, because each holds a native object.
- OCR recognisers are cached per script, not rebuilt per photo.
- `flutter_tts`'s slow `isLanguageAvailable` check is memoised.
- History loads 40 rows at a time.
- The camera controller is released when the app is backgrounded.
- Every controller, subscription, focus node and animation controller is
  disposed; the streams in the speech and TTS services are closed.

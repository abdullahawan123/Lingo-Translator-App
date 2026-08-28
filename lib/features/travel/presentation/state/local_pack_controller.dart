import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/providers/service_providers.dart';
import '../../../../services/location/country_languages.dart';
import '../../../../services/location/location_service.dart';
import '../../../../services/storage/preferences_service.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/translation/language_catalog.dart';
import '../../../../services/translation/translation_service.dart';
import '../../../translation/presentation/state/language_controller.dart';
import '../../../translation/presentation/state/translation_controller.dart';

/// What the offline-readiness feature is doing, from the user's point of view.
enum LocalPackStage {
  /// Nothing worth showing: the feature is off, or everything it wanted is
  /// already on the device.
  idle,

  /// Location permission has never been asked for. The card explains the trade
  /// before the OS prompt appears, so the prompt is not the first the user
  /// hears of it.
  offering,

  /// Working out which country the device is in.
  locating,

  /// Fetching packs.
  downloading,

  /// Everything planned is on the device and will work with no connection.
  ready,

  /// The packs cannot be fetched right now because there is no connection.
  waitingForNetwork,

  /// The essentials are handled, but the widely spoken extras are being held
  /// back because the only connection available is a metered one.
  offeringExtras,

  /// A download was attempted and failed.
  failed,
}

/// State of "have the languages that matter ready before they are needed".
@immutable
class LocalPackState {
  const LocalPackState({
    this.stage = LocalPackStage.idle,
    this.language,
    this.countryCode,
    this.current,
    this.done = 0,
    this.total = 0,
    this.othersDone = 0,
    this.heldBack = 0,
    this.failure,
    this.isDismissed = false,
    this.isInteractive = false,
  });

  final LocalPackStage stage;

  /// The language for the current country, once one is known. This is the
  /// headline of the card even while extras are downloading behind it, because
  /// it is the one the user is about to need.
  final Language? language;

  /// ISO 3166-1 alpha-2 code of the country [language] came from.
  final String? countryCode;

  /// The pack being fetched right now.
  final Language? current;

  /// Progress through this run: [done] of [total] packs fetched.
  final int done;
  final int total;

  /// How many of those were something other than [language].
  ///
  /// Counted separately because the card names the local language and then
  /// counts the rest, and "the rest" is not [done] minus one whenever the local
  /// pack was already on the device and never joined the queue.
  final int othersDone;

  /// How many extra packs are sitting behind a "not on mobile data" rule.
  final int heldBack;

  final AppFailure? failure;

  /// Set when the user closes the card. Kept in memory only: a new country, or
  /// a fresh launch, is allowed to speak up again.
  final bool isDismissed;

  /// True once the user has acted on the card.
  ///
  /// It is what separates "quietly checking on launch", which must stay
  /// invisible, from "the user pressed Allow and is waiting for an answer",
  /// which must not.
  final bool isInteractive;

  /// Roughly what the held-back downloads would cost, in megabytes.
  int get heldBackSizeMb => heldBack * AppConstants.languagePackSizeMb;

  /// Whether there is anything for the user to see.
  bool get hasSomethingToSay {
    if (isDismissed) return false;
    switch (stage) {
      case LocalPackStage.idle:
        return false;
      case LocalPackStage.offering:
        return true;
      case LocalPackStage.locating:
        return isInteractive;
      case LocalPackStage.offeringExtras:
        return heldBack > 0;
      case LocalPackStage.downloading:
        return current != null;
      case LocalPackStage.ready:
      case LocalPackStage.waitingForNetwork:
      case LocalPackStage.failed:
        return language != null || done > 0 || total > 0;
    }
  }

  LocalPackState copyWith({
    LocalPackStage? stage,
    Language? language,
    String? countryCode,
    Language? current,
    int? done,
    int? total,
    int? othersDone,
    int? heldBack,
    AppFailure? failure,
    bool? isDismissed,
    bool? isInteractive,
    bool clearFailure = false,
    bool clearCurrent = false,
  }) {
    return LocalPackState(
      stage: stage ?? this.stage,
      language: language ?? this.language,
      countryCode: countryCode ?? this.countryCode,
      current: clearCurrent ? null : (current ?? this.current),
      done: done ?? this.done,
      total: total ?? this.total,
      othersDone: othersDone ?? this.othersDone,
      heldBack: heldBack ?? this.heldBack,
      failure: clearFailure ? null : (failure ?? this.failure),
      isDismissed: isDismissed ?? this.isDismissed,
      isInteractive: isInteractive ?? this.isInteractive,
    );
  }
}

/// Downloads the languages the user is about to need, before they ask.
///
/// Two jobs, in priority order. First the language of wherever the user is,
/// because stepping off a plane into no signal is the whole reason this app
/// exists. Then a short list of widely spoken languages, so that a phone with
/// no signal is still useful to somebody who never left home.
///
/// The two are treated differently on purpose. The local pack is worth mobile
/// data; six extra packs are not, so those wait for Wi-Fi unless the user says
/// otherwise. Every step is allowed to fail: no permission, no fix, no network
/// and no supported language all end quietly rather than in an error.
class LocalPackController extends Notifier<LocalPackState> {
  /// Set when this notifier is torn down — by `ref.invalidate`, or by the whole
  /// container going away. Every step here spans awaits on the network and the
  /// GPS, so any of them can finish after that point; writing `state` then
  /// throws, exactly like using a widget's `ref` after dispose.
  bool _isDisposed = false;

  /// Guards against two passes overlapping — launch, a connectivity change and
  /// a Retry tap can all fire at once. Deliberately separate from the visible
  /// stage: the stage says what the user is being told, which is not the same
  /// question as whether work is already under way.
  bool _isRunning = false;

  /// Set by [downloadExtrasNow] to spend mobile data this once, without
  /// changing any saved setting.
  bool _allowMeteredExtras = false;

  @override
  LocalPackState build() {
    ref.onDispose(() => _isDisposed = true);

    // A pack that could not be fetched on a plane's wifi should arrive as soon
    // as there is a real connection, without the user doing anything. Reaching
    // Wi-Fi is also what releases the extras that mobile data was holding back.
    ref.listen<AsyncValue<bool>>(connectivityProvider, (
      AsyncValue<bool>? previous,
      AsyncValue<bool> next,
    ) {
      final bool isOnline = next.valueOrNull ?? false;
      if (isOnline && state.stage == LocalPackStage.waitingForNetwork) {
        unawaited(prepare());
      }
    });

    ref.listen<AsyncValue<bool>>(unmeteredConnectionProvider, (
      AsyncValue<bool>? previous,
      AsyncValue<bool> next,
    ) {
      final bool isUnmetered = next.valueOrNull ?? false;
      if (isUnmetered && state.stage == LocalPackStage.offeringExtras) {
        unawaited(prepare());
      }
    });

    // Providers are lazy, so this starts the moment the home screen first
    // watches it — after the first frame, never before it.
    Future<void>.microtask(prepare);

    return const LocalPackState();
  }

  /// The only way this notifier updates itself: a no-op once disposed.
  void _emit(LocalPackState next) {
    if (_isDisposed) return;
    state = next;
  }

  PreferencesService get _prefs => ref.read(preferencesServiceProvider);
  LocationService get _location => ref.read(locationServiceProvider);
  LanguagePackService get _packs => ref.read(languagePackServiceProvider);

  /// Works out what should be on the device and makes sure it is.
  ///
  /// Safe to call from anywhere — launch, the connectivity listeners, a Retry
  /// tap — because a second call while one is already in flight is dropped.
  Future<void> prepare() async {
    if (_isRunning) return;
    _isRunning = true;
    try {
      await _prepare();
    } finally {
      _isRunning = false;
    }
  }

  Future<void> _prepare() async {
    final (Language?, String?) local = await _resolveLocal();
    if (_isDisposed) return;
    // Waiting on the user to answer the location offer; nothing else to do
    // until they do.
    if (state.stage == LocalPackStage.offering) return;

    final (Language? resolved, String? country) = local;
    Language? localLanguage = resolved;

    // The pack is missing in a country already handled once, which means the
    // user removed it themselves. Putting it back would be rude.
    if (localLanguage != null &&
        _prefs.localPackCountry == country &&
        !await _packs.isDownloaded(localLanguage.code)) {
      localLanguage = null;
    }
    if (_isDisposed) return;

    if (localLanguage != null) {
      _emit(state.copyWith(language: localLanguage, countryCode: country));
    }

    // The local pack is worth mobile data. The extras are not, so they are a
    // separate queue with a stricter rule about when they may run.
    final List<Language> essentials = await _missing(_essentials(localLanguage));
    final List<Language> everyExtra = await _missing(_extras());
    if (_isDisposed) return;

    // The local language is very often a popular one too. Subtracting the
    // essentials keeps it out of the queue twice, and keeps the held-back
    // count — which the card turns into a megabyte figure — honest.
    final Set<String> essentialCodes = <String>{
      for (final Language language in essentials) language.code,
    };
    final List<Language> extras = everyExtra
        .where((Language l) => !essentialCodes.contains(l.code))
        .toList(growable: false);

    if (essentials.isEmpty && extras.isEmpty) {
      await _recordCountry(localLanguage, country);
      _emit(
        state.copyWith(
          stage: localLanguage == null
              ? LocalPackStage.idle
              : LocalPackStage.ready,
          heldBack: 0,
          clearCurrent: true,
          clearFailure: true,
        ),
      );
      return;
    }

    final bool isOnline = ref.read(connectivityProvider).valueOrNull ?? true;
    if (!isOnline) {
      // Say nothing at all if the only outstanding work is the optional kind:
      // "6 languages are waiting for a connection" is not news anyone asked for.
      _emit(
        state.copyWith(
          stage: essentials.isEmpty
              ? LocalPackStage.idle
              : LocalPackStage.waitingForNetwork,
          clearCurrent: true,
        ),
      );
      return;
    }

    final bool isUnmetered =
        ref.read(unmeteredConnectionProvider).valueOrNull ?? false;
    final bool mayFetchExtras = isUnmetered || _allowMeteredExtras;

    final List<Language> queue = <Language>[
      ...essentials,
      if (mayFetchExtras) ...extras,
    ];

    if (queue.isEmpty) {
      // Only the extras are left, and they are waiting for Wi-Fi. Offer them
      // rather than deciding for the user.
      await _recordCountry(localLanguage, country);
      _emit(
        state.copyWith(
          stage: LocalPackStage.offeringExtras,
          heldBack: extras.length,
          clearCurrent: true,
          clearFailure: true,
        ),
      );
      return;
    }

    await _run(
      queue,
      localLanguage: localLanguage,
      country: country,
      heldBack: mayFetchExtras ? 0 : extras.length,
    );
  }

  /// Fetches [queue] one pack at a time.
  ///
  /// Sequential on purpose: six concurrent model downloads on a hotel Wi-Fi
  /// finish no sooner and make the one that matters — the local language, which
  /// is first in the queue — arrive last.
  Future<void> _run(
    List<Language> queue, {
    required Language? localLanguage,
    required String? country,
    required int heldBack,
  }) async {
    _emit(
      state.copyWith(
        stage: LocalPackStage.downloading,
        done: 0,
        total: queue.length,
        othersDone: 0,
        heldBack: heldBack,
        clearFailure: true,
      ),
    );

    int done = 0;
    int othersDone = 0;

    for (final Language language in queue) {
      if (_isDisposed) return;
      _emit(state.copyWith(current: language, done: done));

      try {
        await _packs.download(language.code);
        await _prefs.forgetRemovedPack(language.code);
      } catch (error) {
        // A failed extra is not worth an error message — the app still works,
        // and the next launch will try again. A failed local pack is, because
        // the user was told it was coming.
        if (localLanguage != null && language.code == localLanguage.code) {
          _emit(
            state.copyWith(
              stage: LocalPackStage.failed,
              done: done,
              clearCurrent: true,
              failure: ErrorMapper.map(
                error,
                fallback: "${language.name} couldn't be downloaded just now.",
              ),
            ),
          );
          return;
        }
        continue;
      }

      done++;
      if (localLanguage == null || language.code != localLanguage.code) {
        othersDone++;
      }

      if (_isDisposed) return;
      // The packs screen and the translate error banner both read this, so
      // they update as each pack lands rather than only at the end.
      ref.invalidate(languagePackStatusProvider);
    }

    if (_isDisposed) return;
    await _recordCountry(localLanguage, country);
    // Ends on the good news even when extras are still outstanding: those
    // arrive by themselves on the next Wi-Fi, and "done, but also not done" is
    // not a useful thing to tell someone who just got what they needed.
    _emit(
      state.copyWith(
        stage: LocalPackStage.ready,
        done: done,
        othersDone: othersDone,
        clearCurrent: true,
        clearFailure: true,
      ),
    );
  }

  /// Where the user is, and the language spoken there.
  ///
  /// Returns nulls — never an error — when the feature is switched off, the
  /// country is unknown, or nothing the app translates is spoken there. All
  /// three are ordinary, and the extras queue still runs after any of them.
  Future<(Language?, String?)> _resolveLocal() async {
    if (!_prefs.localPackAuto) return (null, null);

    final LocationAccess access = await _location.access();
    if (_isDisposed) return (null, null);

    // Asking is worth it, and has never been asked. Explain first — the card
    // is the explanation, and the OS prompt only follows if the user agrees.
    if (access == LocationAccess.askable && !_prefs.localPackAsked) {
      _emit(state.copyWith(stage: LocalPackStage.offering, clearFailure: true));
      return (null, null);
    }

    _emit(state.copyWith(stage: LocalPackStage.locating, clearFailure: true));

    final String? country = await _resolveCountry(access);
    if (_isDisposed) return (null, null);
    return (CountryLanguages.forCountry(country), country);
  }

  /// The only pack worth spending mobile data on: the language of wherever the
  /// user is standing, which they may need before they next see Wi-Fi.
  List<Language> _essentials(Language? localLanguage) =>
      _dedupe(<Language?>[localLanguage]);

  /// The packs that make the app useful offline in general.
  ///
  /// The pair currently on screen comes first — it is what this user actually
  /// translates, and both sides have to be present for that to work offline —
  /// followed by the widely spoken languages most travellers meet.
  List<Language> _extras() {
    if (!_prefs.popularPacksAuto) return const <Language>[];
    final LanguagePair pair = ref.read(languageProvider);
    return _dedupe(<Language?>[
      if (!pair.isAutoDetect) pair.source,
      pair.target,
      for (final String code in AppConstants.offlineStarterCodes)
        LanguageCatalog.byCode(code),
    ]);
  }

  static List<Language> _dedupe(List<Language?> languages) {
    final Set<String> seen = <String>{};
    return <Language>[
      for (final Language? language in languages)
        if (language != null && seen.add(language.code)) language,
    ];
  }

  /// Narrows [wanted] to what is neither already downloaded nor deliberately
  /// deleted by the user.
  Future<List<Language>> _missing(List<Language> wanted) async {
    if (wanted.isEmpty) return const <Language>[];
    final Set<String> removed = _prefs.removedPackCodes;
    final List<Language> candidates = wanted
        .where((Language l) => !removed.contains(l.code))
        .toList(growable: false);
    if (candidates.isEmpty) return const <Language>[];

    final List<bool> present = await Future.wait(
      candidates.map((Language l) => _packs.isDownloaded(l.code)),
    );
    return <Language>[
      for (int i = 0; i < candidates.length; i++)
        if (!present[i]) candidates[i],
    ];
  }

  /// Remembers that this country has been handled, so relaunching here does
  /// not start the whole dance again.
  Future<void> _recordCountry(Language? localLanguage, String? country) async {
    if (localLanguage == null || country == null) return;
    await _prefs.setLocalPackCountry(country);
  }

  /// The device's country, preferring a real fix and falling back to the
  /// locale the phone is set up with.
  Future<String?> _resolveCountry(LocationAccess access) async {
    if (access == LocationAccess.granted) {
      final String? located = await _location.currentCountryCode();
      if (located != null) return located;
    }
    return _location.localeCountryCode();
  }

  /// The user accepted the offer: ask the OS, then carry on.
  Future<void> allowLocation() async {
    await _prefs.setLocalPackAsked(true);
    _emit(
      state.copyWith(
        stage: LocalPackStage.locating,
        isInteractive: true,
        clearFailure: true,
      ),
    );
    await _location.requestAccess();
    await prepare();
  }

  /// The user turned the offer down. The locale's country is still a decent
  /// guess, so the feature carries on without location rather than switching
  /// itself off.
  Future<void> declineLocation() async {
    await _prefs.setLocalPackAsked(true);
    await prepare();
  }

  /// The user chose to spend mobile data on the extra packs.
  ///
  /// Deliberately not saved: it applies to this download, not to every future
  /// one on every future network.
  Future<void> downloadExtrasNow() async {
    _allowMeteredExtras = true;
    _emit(state.copyWith(isInteractive: true, clearFailure: true));
    try {
      await prepare();
    } finally {
      _allowMeteredExtras = false;
    }
  }

  /// The user would rather the extras waited for Wi-Fi. They still will — this
  /// only takes the offer off the screen.
  void keepExtrasForWifi() => dismiss();

  Future<void> retry() async {
    _emit(state.copyWith(isInteractive: true, clearFailure: true));
    await prepare();
  }

  /// Hides the card for this session without changing any setting.
  void dismiss() => _emit(state.copyWith(isDismissed: true));
}

final NotifierProvider<LocalPackController, LocalPackState> localPackProvider =
    NotifierProvider<LocalPackController, LocalPackState>(
      LocalPackController.new,
    );

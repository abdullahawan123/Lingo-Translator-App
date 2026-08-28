import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:translation_app/core/constants/app_constants.dart';
import 'package:translation_app/core/providers/service_providers.dart';
import 'package:translation_app/features/travel/presentation/state/local_pack_controller.dart';
import 'package:translation_app/services/location/location_service.dart';
import 'package:translation_app/services/storage/preferences_service.dart';
import 'package:translation_app/services/translation/translation_service.dart';

/// A location service whose answers the test dictates outright.
class _FakeLocationService implements LocationService {
  /// Defaults describe a phone in France that was set up in the UK, so any
  /// test that confuses the two fails loudly.
  LocationAccess accessResult = LocationAccess.granted;
  String? country = 'FR';
  String? locale = 'GB';

  int requestCount = 0;

  @override
  Future<LocationAccess> access() async => accessResult;

  @override
  Future<LocationAccess> requestAccess() async {
    requestCount++;
    accessResult = LocationAccess.granted;
    return accessResult;
  }

  @override
  Future<String?> currentCountryCode() async =>
      accessResult == LocationAccess.granted ? country : null;

  @override
  String? localeCountryCode() => locale;
}

/// Records what was downloaded so tests can assert on it.
class _FakePackService implements LanguagePackService {
  _FakePackService({Set<String>? installed})
    : installed = installed ?? <String>{};

  final Set<String> installed;
  final List<String> downloadCalls = <String>[];

  /// When set, [download] throws it instead of succeeding.
  Object? downloadError;

  /// Codes that fail while everything else succeeds, for testing a queue that
  /// has to survive one bad entry.
  final Set<String> failingCodes = <String>{};

  @override
  Future<bool> isDownloaded(String languageCode) async =>
      installed.contains(languageCode);

  @override
  Future<Set<String>> downloadedCodes() async => installed;

  @override
  Future<void> download(String languageCode) async {
    downloadCalls.add(languageCode);
    final Object? error = downloadError;
    if (error != null) throw error;
    if (failingCodes.contains(languageCode)) {
      throw Exception('$languageCode is unavailable');
    }
    installed.add(languageCode);
  }

  @override
  Future<void> delete(String languageCode) async {
    installed.remove(languageCode);
  }
}

void main() {
  late _FakeLocationService location;
  late _FakePackService packs;

  /// Builds a container and runs the controller's launch-time pass, exactly as
  /// the home screen does by watching the provider.
  Future<ProviderContainer> boot({
    Map<String, Object> prefs = const <String, Object>{},
    bool isOnline = true,
    bool isUnmetered = false,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      // The popular-language packs are a separate feature with its own tests
      // below. Off by default here so that every assertion about download
      // calls is about the local pack and nothing else.
      'popular_packs': false,
      ...prefs,
    });
    final PreferencesService preferences = await PreferencesService.create();

    final ProviderContainer container = ProviderContainer(
      overrides: <Override>[
        preferencesServiceProvider.overrideWithValue(preferences),
        locationServiceProvider.overrideWithValue(location),
        languagePackServiceProvider.overrideWithValue(packs),
        connectivityProvider.overrideWith(
          (Ref ref) => Stream<bool>.value(isOnline),
        ),
        unmeteredConnectionProvider.overrideWith(
          (Ref ref) => Stream<bool>.value(isUnmetered),
        ),
      ],
    );
    addTearDown(container.dispose);

    // Resolve connectivity first: the controller reads it synchronously, and a
    // still-loading stream would read as "assume online".
    await container.read(connectivityProvider.future);
    await container.read(unmeteredConnectionProvider.future);

    container.read(localPackProvider);
    await pumpEventQueue();
    return container;
  }

  setUp(() {
    location = _FakeLocationService();
    packs = _FakePackService();
  });

  test('downloads the language of the country the device is in', () async {
    final ProviderContainer container = await boot();
    final LocalPackState state = container.read(localPackProvider);

    expect(packs.downloadCalls, <String>['fr']);
    expect(state.stage, LocalPackStage.ready);
    expect(state.language?.code, 'fr');
    expect(state.countryCode, 'FR');
    expect(state.hasSomethingToSay, isTrue);
  });

  test('asks before using location, and downloads nothing yet', () async {
    location.accessResult = LocationAccess.askable;

    final ProviderContainer container = await boot();

    expect(container.read(localPackProvider).stage, LocalPackStage.offering);
    expect(packs.downloadCalls, isEmpty);
    expect(location.requestCount, 0);
  });

  test('accepting the offer prompts the OS and then downloads', () async {
    location.accessResult = LocationAccess.askable;
    final ProviderContainer container = await boot();

    await container.read(localPackProvider.notifier).allowLocation();

    expect(location.requestCount, 1);
    expect(packs.downloadCalls, <String>['fr']);
    expect(container.read(localPackProvider).stage, LocalPackStage.ready);
  });

  test('declining still uses the locale country, without prompting', () async {
    location
      ..accessResult = LocationAccess.askable
      ..locale = 'JP';
    final ProviderContainer container = await boot();

    await container.read(localPackProvider.notifier).declineLocation();

    expect(location.requestCount, 0);
    expect(packs.downloadCalls, <String>['ja']);
    expect(container.read(localPackProvider).language?.code, 'ja');
  });

  test('falls back to the locale country when there is no fix', () async {
    location
      ..country = null
      ..locale = 'IT';

    final ProviderContainer container = await boot();

    expect(packs.downloadCalls, <String>['it']);
    expect(container.read(localPackProvider).countryCode, 'IT');
  });

  test('says nothing when the country has no supported language', () async {
    location
      ..country = 'ZZ'
      ..locale = null;

    final ProviderContainer container = await boot();

    expect(packs.downloadCalls, isEmpty);
    expect(container.read(localPackProvider).stage, LocalPackStage.idle);
    expect(container.read(localPackProvider).hasSomethingToSay, isFalse);
  });

  test('does nothing at all when the setting is off', () async {
    final ProviderContainer container = await boot(
      prefs: <String, Object>{'local_pack_auto': false},
    );

    expect(packs.downloadCalls, isEmpty);
    expect(container.read(localPackProvider).stage, LocalPackStage.idle);
  });

  test('reports ready without re-downloading an installed pack', () async {
    packs.installed.add('fr');

    final ProviderContainer container = await boot();

    expect(packs.downloadCalls, isEmpty);
    expect(container.read(localPackProvider).stage, LocalPackStage.ready);
  });

  test('does not put back a pack the user deleted in this country', () async {
    // The country was handled before, yet the pack is gone: the only way that
    // happens is the user removing it, and re-downloading would undo them.
    final ProviderContainer container = await boot(
      prefs: <String, Object>{'local_pack_country': 'FR'},
    );

    expect(packs.downloadCalls, isEmpty);
    expect(container.read(localPackProvider).stage, LocalPackStage.idle);
  });

  test('waits for a connection instead of failing when offline', () async {
    final ProviderContainer container = await boot(isOnline: false);
    final LocalPackState state = container.read(localPackProvider);

    expect(packs.downloadCalls, isEmpty);
    expect(state.stage, LocalPackStage.waitingForNetwork);
    expect(state.language?.code, 'fr');
  });

  test('surfaces a failed download with a way to retry', () async {
    packs.downloadError = Exception('network went away');

    final ProviderContainer container = await boot();
    expect(container.read(localPackProvider).stage, LocalPackStage.failed);
    expect(container.read(localPackProvider).failure, isNotNull);

    packs.downloadError = null;
    await container.read(localPackProvider.notifier).retry();

    expect(container.read(localPackProvider).stage, LocalPackStage.ready);
  });

  test('dismissing hides the card without undoing the download', () async {
    final ProviderContainer container = await boot();
    container.read(localPackProvider.notifier).dismiss();

    final LocalPackState state = container.read(localPackProvider);
    expect(state.hasSomethingToSay, isFalse);
    expect(state.stage, LocalPackStage.ready);
  });

  test('remembers the country so a relaunch stays quiet', () async {
    final ProviderContainer container = await boot();
    expect(container.read(localPackProvider).stage, LocalPackStage.ready);

    final PreferencesService prefs = container.read(
      preferencesServiceProvider,
    );
    expect(prefs.localPackCountry, 'FR');
  });

  group('popular packs', () {
    test('fetches the local language and the common ones over Wi-Fi', () async {
      final ProviderContainer container = await boot(
        prefs: <String, Object>{'popular_packs': true},
        isUnmetered: true,
      );

      // The local language leads, because it is the one that has to be there
      // if the download is cut off half way.
      expect(packs.downloadCalls.first, 'fr');
      expect(
        packs.downloadCalls,
        containsAll(AppConstants.offlineStarterCodes),
      );
      // The pair on screen is included, and 'fr' is not fetched twice.
      expect(packs.downloadCalls, containsAll(<String>['en', 'es']));
      expect(
        packs.downloadCalls.toSet().length,
        packs.downloadCalls.length,
      );
      final LocalPackState state = container.read(localPackProvider);
      expect(state.stage, LocalPackStage.ready);
      // The local pack is counted apart from the rest, so the card can name it
      // and then count what came with it.
      expect(state.othersDone, state.done - 1);
    });

    test('counts the extras correctly when the local pack was already there', () async {
      packs.installed.add('fr');

      final ProviderContainer container = await boot(
        prefs: <String, Object>{'popular_packs': true},
        isUnmetered: true,
      );

      final LocalPackState state = container.read(localPackProvider);
      // 'fr' never joined the queue, so every download was one of the others.
      expect(state.othersDone, state.done);
      expect(state.done, packs.downloadCalls.length);
    });

    test('spends mobile data on the local pack only', () async {
      final ProviderContainer container = await boot(
        prefs: <String, Object>{'popular_packs': true},
      );

      expect(packs.downloadCalls, <String>['fr']);
      final LocalPackState state = container.read(localPackProvider);
      // Reported as done: the extras land on the next Wi-Fi without asking.
      expect(state.stage, LocalPackStage.ready);
      expect(state.heldBack, greaterThan(0));
    });

    test('offers the extras when there is nothing else to say', () async {
      // The local pack is already installed, so the card would otherwise be
      // silent and the offer costs the user nothing.
      packs.installed.add('fr');

      final ProviderContainer container = await boot(
        prefs: <String, Object>{'popular_packs': true},
      );

      final LocalPackState state = container.read(localPackProvider);
      expect(packs.downloadCalls, isEmpty);
      expect(state.stage, LocalPackStage.offeringExtras);
      expect(state.hasSomethingToSay, isTrue);
      expect(state.heldBackSizeMb, greaterThan(0));
    });

    test('accepting the offer spends mobile data on them', () async {
      packs.installed.add('fr');
      final ProviderContainer container = await boot(
        prefs: <String, Object>{'popular_packs': true},
      );

      await container.read(localPackProvider.notifier).downloadExtrasNow();

      expect(packs.downloadCalls, containsAll(<String>['en', 'es']));
      expect(container.read(localPackProvider).stage, LocalPackStage.ready);
    });

    test('leaves packs the user deleted by hand alone', () async {
      final ProviderContainer container = await boot(
        prefs: <String, Object>{
          'popular_packs': true,
          'removed_packs': <String>['de', 'ar'],
        },
        isUnmetered: true,
      );

      expect(packs.downloadCalls, isNot(contains('de')));
      expect(packs.downloadCalls, isNot(contains('ar')));
      expect(packs.downloadCalls, contains('fr'));
      expect(container.read(localPackProvider).stage, LocalPackStage.ready);
    });

    test('a failed extra does not fail the whole run', () async {
      packs.failingCodes.add('de');

      final ProviderContainer container = await boot(
        prefs: <String, Object>{'popular_packs': true},
        isUnmetered: true,
      );

      final LocalPackState state = container.read(localPackProvider);
      expect(state.stage, LocalPackStage.ready);
      expect(packs.installed, contains('fr'));
      // The queue carried on past the broken one.
      expect(packs.installed, contains('zh'));
    });

    test('downloads nothing extra when the setting is off', () async {
      final ProviderContainer container = await boot(
        prefs: <String, Object>{'popular_packs': false},
        isUnmetered: true,
      );

      expect(packs.downloadCalls, <String>['fr']);
      expect(container.read(localPackProvider).heldBack, 0);
    });
  });
}

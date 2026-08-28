import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/providers/service_providers.dart';
import 'services/storage/preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The app is designed portrait-first; locking orientation keeps the camera
  // and conversation layouts predictable.
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Preferences are loaded before the first frame so that the saved theme and
  // language pair are applied immediately, with no flash of the defaults.
  final PreferencesService preferences = await PreferencesService.create();

  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[
      preferencesServiceProvider.overrideWithValue(preferences),
    ],
  );

  // Ads initialise in the background: nothing on screen waits for the SDK, and
  // a failure here degrades to "no ads" rather than blocking launch.
  unawaited(
    container.read(adServiceProvider).initialize().catchError((Object _) {}),
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const LingoApp(),
    ),
  );
}

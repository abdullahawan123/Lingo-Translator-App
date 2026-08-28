import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:translation_app/core/providers/service_providers.dart';
import 'package:translation_app/core/theme/app_theme.dart';
import 'package:translation_app/features/translation/presentation/state/language_controller.dart';
import 'package:translation_app/features/translation/presentation/widgets/language_selector_bar.dart';
import 'package:translation_app/services/storage/preferences_service.dart';

/// Exercises the language pair state through the real widget, using in-memory
/// preferences rather than a mock so the persistence path is covered too.
void main() {
  late ProviderContainer container;

  Future<Widget> buildSubject({Map<String, Object> prefs = const {}}) async {
    SharedPreferences.setMockInitialValues(prefs);
    final PreferencesService preferences = await PreferencesService.create();

    container = ProviderContainer(
      overrides: <Override>[
        preferencesServiceProvider.overrideWithValue(preferences),
      ],
    );
    addTearDown(container.dispose);

    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: LanguageSelectorBar()),
      ),
    );
  }

  testWidgets('shows From and To with the default pair', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildSubject());

    expect(find.text('From'), findsOneWidget);
    expect(find.text('To'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Spanish'), findsOneWidget);
  });

  testWidgets('restores the saved language pair', (WidgetTester tester) async {
    await tester.pumpWidget(
      await buildSubject(
        prefs: <String, Object>{
          'source_language': 'fr',
          'target_language': 'ja',
        },
      ),
    );

    expect(find.text('French'), findsOneWidget);
    expect(find.text('Japanese'), findsOneWidget);
  });

  testWidgets('swapping exchanges the two languages', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildSubject());

    await tester.tap(find.byIcon(Icons.swap_horiz));
    await tester.pumpAndSettle();

    final LanguagePair pair = container.read(languageProvider);
    expect(pair.source.code, 'es');
    expect(pair.target.code, 'en');
  });

  testWidgets('auto-detect shows "Detect" rather than a language code', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      await buildSubject(prefs: <String, Object>{'source_language': 'auto'}),
    );

    expect(find.text('Detect'), findsOneWidget);
    // Codes must never leak into the interface.
    expect(find.text('auto'), findsNothing);
  });

  testWidgets('swapping away from auto-detect picks a concrete language', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      await buildSubject(
        prefs: <String, Object>{
          'source_language': 'auto',
          'target_language': 'de',
        },
      ),
    );

    await tester.tap(find.byIcon(Icons.swap_horiz));
    await tester.pumpAndSettle();

    final LanguagePair pair = container.read(languageProvider);
    expect(pair.source.code, 'de');
    expect(pair.isAutoDetect, isFalse);
    expect(pair.target.code, isNot('de'));
  });
}

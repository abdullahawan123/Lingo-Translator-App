import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/camera_translation/presentation/screens/camera_translation_screen.dart';
import '../features/conversation/presentation/screens/conversation_screen.dart';
import '../features/history/presentation/screens/history_screen.dart';
import '../features/phrasebook/presentation/screens/phrasebook_screen.dart';
import '../features/phrasebook/presentation/screens/situation_screen.dart';
import '../features/settings/presentation/screens/about_screen.dart';
import '../features/settings/presentation/screens/language_packs_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/translation/presentation/screens/home_screen.dart';
import 'app_shell.dart';

/// Every route in the app, in one place.
class AppRoutes {
  const AppRoutes._();

  static const String home = '/';
  static const String phrasebook = '/phrasebook';
  static const String history = '/history';
  static const String settings = '/settings';

  static const String conversation = '/conversation';
  static const String camera = '/camera';
  static const String languagePacks = '/settings/language-packs';
  static const String about = '/settings/about';

  /// Situations open at `/situations/restaurant`.
  static const String situation = '/situations/:categoryId';

  static String situationPath(String categoryId) => '/situations/$categoryId';
}

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// The app's router.
///
/// The four tabs live in a [StatefulShellRoute] so each keeps its own
/// navigation stack and scroll position when switching between them.
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.home,
  routes: <RouteBase>[
    StatefulShellRoute.indexedStack(
      builder:
          (
            BuildContext context,
            GoRouterState state,
            StatefulNavigationShell shell,
          ) {
            return AppShell(shell: shell);
          },
      branches: <StatefulShellBranch>[
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.home,
              builder: (BuildContext context, GoRouterState state) =>
                  const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.phrasebook,
              builder: (BuildContext context, GoRouterState state) =>
                  const PhrasebookScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.history,
              builder: (BuildContext context, GoRouterState state) =>
                  const HistoryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: AppRoutes.settings,
              builder: (BuildContext context, GoRouterState state) =>
                  const SettingsScreen(),
              routes: <RouteBase>[
                GoRoute(
                  path: 'language-packs',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (BuildContext context, GoRouterState state) =>
                      const LanguagePacksScreen(),
                ),
                GoRoute(
                  path: 'about',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (BuildContext context, GoRouterState state) =>
                      const AboutScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    ),

    // Full-screen experiences, pushed above the tab bar.
    GoRoute(
      path: AppRoutes.conversation,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) =>
          const ConversationScreen(),
    ),
    GoRoute(
      path: AppRoutes.camera,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) =>
          const CameraTranslationScreen(),
    ),
    GoRoute(
      path: AppRoutes.situation,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return SituationScreen(
          categoryId: state.pathParameters['categoryId'] ?? 'travel',
        );
      },
    ),
  ],
  errorBuilder: (BuildContext context, GoRouterState state) =>
      const _RouteNotFoundScreen(),
);

/// Shown if a link ever points somewhere that no longer exists.
///
/// Users should never reach this, but a dead end with no way back would be
/// worse than a plain screen with a button home.
class _RouteNotFoundScreen extends StatelessWidget {
  const _RouteNotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Not found')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text("That page isn't available."),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go(AppRoutes.home),
              child: const Text('Go to Translate'),
            ),
          ],
        ),
      ),
    );
  }
}

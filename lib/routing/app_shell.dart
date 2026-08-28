import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers/service_providers.dart';
import '../services/ads/ad_banner_slot.dart';
import '../services/ads/ad_service.dart';

/// The four-tab frame around the main screens.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  static const int _historyTabIndex = 2;
  static const int _settingsTabIndex = 3;

  void _onTabSelected(int index) {
    final bool reselected = index == widget.shell.currentIndex;
    widget.shell.goBranch(index, initialLocation: reselected);

    // Interstitials are only ever considered when the user moves to a browsing
    // tab: never on launch, never mid-translation, never during voice or
    // camera. The ad service still applies its own cooldown on top of this.
    if (!reselected &&
        (index == _historyTabIndex || index == _settingsTabIndex)) {
      unawaited(ref.read(adServiceProvider).maybeShowInterstitial());
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdService ads = ref.watch(adServiceProvider);

    return Scaffold(
      body: widget.shell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (ads.adsEnabled) const AdBannerSlot(),
          NavigationBar(
            selectedIndex: widget.shell.currentIndex,
            onDestinationSelected: _onTabSelected,
            destinations: const <NavigationDestination>[
              NavigationDestination(
                icon: Icon(Icons.translate_outlined),
                selectedIcon: Icon(Icons.translate),
                label: 'Translate',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book),
                label: 'Phrases',
              ),
              NavigationDestination(
                icon: Icon(Icons.history_outlined),
                selectedIcon: Icon(Icons.history),
                label: 'History',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Settings',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../services/translation/language.dart';
import '../../../translation/presentation/state/language_controller.dart';
import '../state/local_pack_controller.dart';

/// Tells the user, in one line, that the language where they are is being
/// looked after.
///
/// It appears only when it has something to say, and disappears for good once
/// dismissed, because a permanent banner about a thing that already worked is
/// just noise.
class LocalPackCard extends ConsumerWidget {
  const LocalPackCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LocalPackState state = ref.watch(localPackProvider);
    if (!state.hasSomethingToSay) return const SizedBox.shrink();

    final LocalPackController controller = ref.read(localPackProvider.notifier);
    final Language? language = state.language;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _Leading(stage: state.stage),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(_title(state), style: context.texts.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    _message(state),
                    style: context.texts.bodySmall?.copyWith(
                      color: context.palette.textSecondary,
                    ),
                  ),
                  if (_actions(context, ref, state, controller, language)
                      case final List<Widget> actions
                      when actions.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(spacing: AppSpacing.sm, children: actions),
                  ],
                ],
              ),
            ),
            IconButton(
              onPressed: controller.dismiss,
              icon: const Icon(Icons.close_rounded, size: 20),
              tooltip: 'Hide',
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  String _title(LocalPackState state) {
    final String name = state.language?.name ?? 'the local language';
    switch (state.stage) {
      case LocalPackStage.offering:
        return 'Get ready for where you are';
      case LocalPackStage.locating:
        return 'Finding where you are…';
      case LocalPackStage.downloading:
        return 'Getting ${state.current?.name ?? name} ready';
      case LocalPackStage.offeringExtras:
        return 'Add the languages most people need';
      case LocalPackStage.ready:
        // Without a country there is no "local language" to name, so the count
        // is the only honest headline.
        if (state.language == null) {
          return '${_countWord(state.done)} ready to use offline';
        }
        return '$name is ready to use offline';
      case LocalPackStage.waitingForNetwork:
        return '$name is waiting for a connection';
      case LocalPackStage.failed:
        return "$name couldn't be downloaded";
      case LocalPackStage.idle:
        return '';
    }
  }

  /// "1 language" / "4 languages", so the sentences above read properly.
  static String _countWord(int count) =>
      count == 1 ? '1 language' : '$count languages';

  String _message(LocalPackState state) {
    final String name = state.language?.name ?? 'the local language';
    switch (state.stage) {
      case LocalPackStage.offering:
        return 'Lingo can use your location to download the language spoken '
            'around you, so it works before you lose signal. Your location '
            'never leaves this device.';
      case LocalPackStage.locating:
        return 'This only takes a moment.';
      case LocalPackStage.downloading:
        if (state.total > 1) {
          return '${state.done} of ${state.total} downloaded. These work with '
              'no connection once they land.';
        }
        return 'Downloading now so it works with no connection later.';
      case LocalPackStage.offeringExtras:
        return "You're on mobile data, so the extras are waiting. "
            '${_countWord(state.heldBack)} — roughly '
            '${state.heldBackSizeMb} MB — will download by themselves on '
            'the next Wi-Fi.';
      case LocalPackStage.ready:
        if (state.language == null) {
          return 'Translation between them works with no connection at all.';
        }
        if (state.othersDone > 0) {
          return 'You can translate to and from $name with no connection, '
              'along with ${_countWord(state.othersDone)}.';
        }
        return 'You can translate to and from $name with no connection.';
      case LocalPackStage.waitingForNetwork:
        return "It'll download by itself as soon as you're back online.";
      case LocalPackStage.failed:
        return state.failure?.message ?? 'Check your connection and try again.';
      case LocalPackStage.idle:
        return '';
    }
  }

  List<Widget> _actions(
    BuildContext context,
    WidgetRef ref,
    LocalPackState state,
    LocalPackController controller,
    Language? language,
  ) {
    switch (state.stage) {
      case LocalPackStage.offering:
        return <Widget>[
          FilledButton(
            onPressed: controller.allowLocation,
            child: const Text('Use my location'),
          ),
          TextButton(
            onPressed: controller.declineLocation,
            child: const Text('Not now'),
          ),
        ];
      case LocalPackStage.failed:
        return <Widget>[
          FilledButton.tonal(
            onPressed: controller.retry,
            child: const Text('Try again'),
          ),
        ];
      case LocalPackStage.offeringExtras:
        return <Widget>[
          FilledButton.tonal(
            onPressed: controller.downloadExtrasNow,
            child: const Text('Download now'),
          ),
          TextButton(
            onPressed: controller.keepExtrasForWifi,
            child: const Text('Wait for Wi-Fi'),
          ),
        ];
      case LocalPackStage.ready:
        if (language == null) return const <Widget>[];
        // The pack being ready is only half the job: offering the switch is
        // what turns it into a translation the user actually wanted.
        final LanguagePair pair = ref.watch(languageProvider);
        if (pair.target.code == language.code) return const <Widget>[];
        return <Widget>[
          FilledButton.tonal(
            onPressed: () =>
                ref.read(languageProvider.notifier).setTarget(language),
            child: Text('Translate to ${language.name}'),
          ),
        ];
      case LocalPackStage.locating:
      case LocalPackStage.downloading:
      case LocalPackStage.waitingForNetwork:
      case LocalPackStage.idle:
        return const <Widget>[];
    }
  }
}

/// The status icon, which carries most of the meaning at a glance.
class _Leading extends StatelessWidget {
  const _Leading({required this.stage});

  final LocalPackStage stage;

  @override
  Widget build(BuildContext context) {
    if (stage == LocalPackStage.locating ||
        stage == LocalPackStage.downloading) {
      return const SizedBox(
        width: 34,
        height: 34,
        child: Padding(
          padding: EdgeInsets.all(6),
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }

    final (IconData icon, Color color) = switch (stage) {
      LocalPackStage.ready => (
        Icons.offline_pin_rounded,
        context.palette.success,
      ),
      LocalPackStage.waitingForNetwork => (
        Icons.cloud_off_rounded,
        context.palette.textSecondary,
      ),
      LocalPackStage.failed => (
        Icons.error_outline_rounded,
        context.colors.error,
      ),
      LocalPackStage.offeringExtras => (
        Icons.wifi_rounded,
        context.colors.primary,
      ),
      _ => (Icons.travel_explore_rounded, context.colors.primary),
    };

    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }
}

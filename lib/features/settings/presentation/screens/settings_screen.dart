import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/providers/service_providers.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../routing/app_router.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/tts/text_to_speech_service.dart';
import '../../../history/presentation/state/history_controller.dart';
import '../../../phrasebook/presentation/state/phrasebook_controller.dart';
import '../../../translation/presentation/state/language_controller.dart';
import '../../../translation/presentation/widgets/language_picker_sheet.dart';
import '../state/settings_controller.dart';
import '../widgets/settings_section.dart';

/// Short and plain: only choices a normal user would want to make.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _clearHistory(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Delete all history?',
      message:
          'This removes every translation saved on this device. '
          'It cannot be undone.',
      confirmLabel: 'Delete all',
    );
    if (!confirmed || !context.mounted) return;

    await ref.read(historyListProvider.notifier).clearAll();
    if (!context.mounted) return;
    AppFeedback.showMessage(context, 'History deleted');
  }

  Future<void> _clearSavedPhrases(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await AppFeedback.confirm(
      context,
      title: 'Remove saved phrases?',
      message: 'The phrases you starred will be unstarred.',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !context.mounted) return;

    await ref.read(phraseFavoritesProvider.notifier).clear();
    if (!context.mounted) return;
    AppFeedback.showMessage(context, 'Saved phrases removed');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppSettings settings = ref.watch(settingsProvider);
    final SettingsController controller = ref.read(settingsProvider.notifier);
    final LanguagePair pair = ref.watch(languageProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.sm,
          AppSpacing.screenPadding,
          AppSpacing.xxxl,
        ),
        children: <Widget>[
          SettingsSection(
            title: 'Appearance',
            children: <Widget>[
              _ThemeSelector(
                value: settings.themeMode,
                onChanged: controller.setThemeMode,
              ),
            ],
          ),

          SettingsSection(
            title: 'Languages',
            children: <Widget>[
              ListTile(
                title: const Text('Translate from'),
                subtitle: Text(pair.source.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final LanguageController languages = ref.read(
                    languageProvider.notifier,
                  );
                  final Language? chosen = await showLanguagePicker(
                    context,
                    selected: pair.source,
                    allowAutoDetect: true,
                    title: 'Translate from',
                  );
                  if (chosen != null) await languages.setSource(chosen);
                },
              ),
              ListTile(
                title: const Text('Translate to'),
                subtitle: Text(pair.target.name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final LanguageController languages = ref.read(
                    languageProvider.notifier,
                  );
                  final Language? chosen = await showLanguagePicker(
                    context,
                    selected: pair.target,
                    allowAutoDetect: false,
                    title: 'Translate to',
                  );
                  if (chosen != null) await languages.setTarget(chosen);
                },
              ),
              ListTile(
                title: const Text('Language packs'),
                subtitle: const Text('Download languages to use them offline'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.languagePacks),
              ),
              SwitchListTile(
                value: settings.localPackAuto,
                onChanged: controller.setLocalPackAuto,
                title: const Text('Get the local language ready'),
                subtitle: const Text(
                  'Use your location to download the language spoken around '
                  'you, before you lose signal',
                ),
              ),
              SwitchListTile(
                value: settings.popularPacksAuto,
                onChanged: controller.setPopularPacksAuto,
                title: const Text('Keep common languages offline'),
                subtitle: Text(
                  'Also download ${AppConstants.offlineStarterCodes.length} '
                  'widely spoken languages, so Lingo is useful with no signal '
                  'anywhere. Only over Wi-Fi.',
                ),
              ),
            ],
          ),

          SettingsSection(
            title: 'Speech',
            children: <Widget>[
              SwitchListTile(
                value: settings.autoSpeak,
                onChanged: controller.setAutoSpeak,
                title: const Text('Read translations aloud'),
                subtitle: const Text(
                  'Speak each translation as soon as it appears',
                ),
              ),
              _VoiceSelector(
                value: settings.voiceGender,
                onChanged: controller.setVoiceGender,
              ),
              _SpeechRateSlider(
                value: settings.speechRate,
                onChanged: controller.setSpeechRate,
              ),
            ],
          ),

          SettingsSection(
            title: 'Privacy',
            children: <Widget>[
              SwitchListTile(
                value: settings.saveHistory,
                onChanged: controller.setSaveHistory,
                title: const Text('Save my history'),
                subtitle: const Text(
                  'Your translations are stored on this device only',
                ),
              ),
              ListTile(
                title: const Text('Delete all history'),
                trailing: const Icon(Icons.delete_outline),
                onTap: () => _clearHistory(context, ref),
              ),
              ListTile(
                title: const Text('Remove saved phrases'),
                trailing: const Icon(Icons.star_border_rounded),
                onTap: () => _clearSavedPhrases(context, ref),
              ),
            ],
          ),

          SettingsSection(
            title: 'About',
            children: <Widget>[
              ListTile(
                title: const Text('About this app'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.about),
              ),
            ],
          ),

          if (ref.watch(adServiceProvider).usingTestAds)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Text(
                'Test ads are enabled in this build.',
                textAlign: TextAlign.center,
                style: context.texts.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector({required this.value, required this.onChanged});

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: SegmentedButton<ThemeMode>(
        segments: const <ButtonSegment<ThemeMode>>[
          ButtonSegment<ThemeMode>(
            value: ThemeMode.light,
            label: Text('Light'),
            icon: Icon(Icons.light_mode_outlined),
          ),
          ButtonSegment<ThemeMode>(
            value: ThemeMode.dark,
            label: Text('Dark'),
            icon: Icon(Icons.dark_mode_outlined),
          ),
          ButtonSegment<ThemeMode>(
            value: ThemeMode.system,
            label: Text('Auto'),
            icon: Icon(Icons.brightness_auto_outlined),
          ),
        ],
        selected: <ThemeMode>{value},
        onSelectionChanged: (Set<ThemeMode> selection) =>
            onChanged(selection.first),
        showSelectedIcon: false,
      ),
    );
  }
}

/// Picks which of the device's voices reads translations aloud.
///
/// Whether a device has both a woman's and a man's voice is entirely up to the
/// languages installed on it, so the control says plainly when a choice will
/// make no difference for the current language instead of pretending it will.
/// The preview speaks the language's own name, which is the shortest thing
/// that is genuinely in that language and enough to hear the difference.
class _VoiceSelector extends ConsumerStatefulWidget {
  const _VoiceSelector({required this.value, required this.onChanged});

  final VoiceGender value;
  final ValueChanged<VoiceGender> onChanged;

  @override
  ConsumerState<_VoiceSelector> createState() => _VoiceSelectorState();
}

class _VoiceSelectorState extends ConsumerState<_VoiceSelector> {
  bool _isPreviewing = false;

  Future<void> _preview() async {
    // Resolved before the await: the settings screen can be popped while the
    // phrase is still playing.
    final TextToSpeechService tts = ref.read(ttsServiceProvider);
    final Language target = ref.read(languageProvider).target;

    setState(() => _isPreviewing = true);
    try {
      await tts.speak(target.nativeName, target);
    } catch (error) {
      if (!mounted) return;
      AppFeedback.showFailure(context, ErrorMapper.map(error));
    } finally {
      if (mounted) setState(() => _isPreviewing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Language target = ref.watch(languageProvider).target;
    final AsyncValue<VoiceOptions> async = ref.watch(availableVoicesProvider);
    final VoiceOptions voices = async.valueOrNull ?? VoiceOptions.unknown;

    // While the list is still loading, saying nothing is better than saying
    // something wrong, so every note below waits for a real answer.
    final bool isResolved = async.hasValue;

    // The device never says which voices are men's and which are women's, so
    // neither option can be honoured — on Android that is every device. The
    // buttons are disabled rather than left there doing nothing.
    final bool isUnlabelled = isResolved && !voices.isLabelled;

    // The device does label its voices, and simply hasn't got this one.
    final bool isChoiceMissing =
        isResolved &&
        voices.isLabelled &&
        widget.value != VoiceGender.device &&
        !voices.available.contains(widget.value);

    final bool isChoiceIgnored = isUnlabelled || isChoiceMissing;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text('Voice', style: context.texts.titleSmall)),
              TextButton.icon(
                onPressed: _isPreviewing ? null : _preview,
                icon: Icon(
                  _isPreviewing
                      ? Icons.graphic_eq_rounded
                      : Icons.volume_up_rounded,
                  size: 20,
                ),
                label: const Text('Hear it'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          SegmentedButton<VoiceGender>(
            segments: <ButtonSegment<VoiceGender>>[
              const ButtonSegment<VoiceGender>(
                value: VoiceGender.device,
                label: Text('Default'),
              ),
              ButtonSegment<VoiceGender>(
                value: VoiceGender.female,
                label: const Text('Woman'),
                enabled: !isUnlabelled,
              ),
              ButtonSegment<VoiceGender>(
                value: VoiceGender.male,
                label: const Text('Man'),
                enabled: !isUnlabelled,
              ),
            ],
            selected: <VoiceGender>{widget.value},
            onSelectionChanged: (Set<VoiceGender> selection) =>
                widget.onChanged(selection.first),
            showSelectedIcon: false,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _note(voices, target, isUnlabelled: isUnlabelled,
                isChoiceMissing: isChoiceMissing),
            style: context.texts.bodySmall?.copyWith(
              color: isChoiceIgnored
                  ? context.palette.warning
                  : context.palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  /// The line under the buttons, which has to be true on every device.
  String _note(
    VoiceOptions voices,
    Language target, {
    required bool isUnlabelled,
    required bool isChoiceMissing,
  }) {
    if (isUnlabelled) {
      // Naming the count keeps this from sounding like the phone is broken:
      // the voices are there, the phone just won't say whose they are.
      final String voiceCount = voices.voiceCount == 1
          ? 'its one ${target.name} voice'
          : 'its ${voices.voiceCount} ${target.name} voices';
      return "This device doesn't say which of $voiceCount are a man's and "
          "which are a woman's, so Lingo uses the one it picks itself.";
    }
    if (isChoiceMissing) {
      final String wanted = widget.value == VoiceGender.female
          ? "a woman's voice"
          : "a man's voice";
      return 'This device has no $wanted for ${target.name}, so translations '
          'in ${target.name} use the voice it does have.';
    }
    return 'Used when translations are read aloud. Not every language has '
        'both voices installed.';
  }
}

class _SpeechRateSlider extends StatelessWidget {
  const _SpeechRateSlider({required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Speaking speed', style: context.texts.titleSmall),
          Slider(
            value: value,
            min: 0.25,
            max: 1.0,
            divisions: 3,
            label: _label(value),
            onChanged: onChanged,
          ),
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.sm),
            child: Text(_label(value), style: context.texts.bodySmall),
          ),
        ],
      ),
    );
  }

  /// Plain words rather than a number: "0.75" means nothing to a user.
  String _label(double value) {
    if (value <= 0.3) return 'Slow';
    if (value <= 0.55) return 'Normal';
    if (value <= 0.8) return 'Fast';
    return 'Very fast';
  }
}

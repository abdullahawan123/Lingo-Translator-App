import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/providers/service_providers.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../routing/app_router.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/translation/language_catalog.dart';
import '../../../../services/translation/translation_service.dart';
import '../../../translation/presentation/state/language_controller.dart';
import '../../../translation/presentation/state/translation_controller.dart';
import '../../../translation/presentation/widgets/failure_banner.dart';
import '../../../translation/presentation/widgets/speak_button.dart';
import '../../domain/phrase.dart';
import '../state/phrasebook_controller.dart';

/// Shows a ready-made phrase translated into the current target language.
Future<void> showPhraseSheet(BuildContext context, Phrase phrase) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) => _PhraseSheet(phrase: phrase),
  );
}

class _PhraseSheet extends ConsumerStatefulWidget {
  const _PhraseSheet({required this.phrase});

  final Phrase phrase;

  @override
  ConsumerState<_PhraseSheet> createState() => _PhraseSheetState();
}

class _PhraseSheetState extends ConsumerState<_PhraseSheet> {
  /// Phrases are authored in English, so that is always the source.
  static final Language _sourceLanguage = LanguageCatalog.defaultSource;

  bool _useNatural = false;
  bool _isLoading = true;
  bool _isDownloading = false;
  String? _translation;
  AppFailure? _failure;

  String get _sourceText => _useNatural
      ? (widget.phrase.naturalText ?? widget.phrase.text)
      : widget.phrase.text;

  Language get _target => ref.read(languageProvider).target;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _translate());
  }

  Future<void> _translate() async {
    setState(() {
      _isLoading = true;
      _failure = null;
    });

    try {
      final TranslationResult result = await ref
          .read(translationServiceProvider)
          .translate(
            text: _sourceText,
            source: _sourceLanguage,
            target: _target,
          );
      if (!mounted) return;
      setState(() {
        _translation = result.translatedText;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _failure = ErrorMapper.map(error);
      });
    }
  }

  Future<void> _downloadPack() async {
    setState(() => _isDownloading = true);
    try {
      final packs = ref.read(languagePackServiceProvider);
      for (final Language language in <Language>[_sourceLanguage, _target]) {
        if (!await packs.isDownloaded(language.code)) {
          await packs.download(language.code);
        }
      }
      if (!mounted) return;
      setState(() => _isDownloading = false);
      ref.invalidate(languagePackStatusProvider);
      await _translate();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _failure = ErrorMapper.map(error);
      });
    }
  }

  Future<void> _openInTranslate() async {
    final String text = _sourceText;

    // Everything needed after the pop is captured first. Once this sheet is
    // dismissed its `ref` and `context` are no longer usable, but the router
    // and the notifiers are owned by the app and outlive it.
    final GoRouter router = GoRouter.of(context);
    final LanguageController languages = ref.read(languageProvider.notifier);
    final TranslationController translation = ref.read(
      translationProvider.notifier,
    );

    Navigator.of(context).pop();

    await languages.setSource(_sourceLanguage);
    await translation.translateText(text);
    router.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final Set<String> favorites =
        ref.watch(phraseFavoritesProvider).valueOrNull ?? const <String>{};
    final bool isSaved = favorites.contains(widget.phrase.id);
    final Language target = ref.watch(languageProvider).target;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.xxl,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (widget.phrase.hasNaturalVariant) ...<Widget>[
              _VariantToggle(
                useNatural: _useNatural,
                onChanged: (bool value) {
                  setState(() => _useNatural = value);
                  _translate();
                },
              ),
              const SizedBox(height: AppSpacing.lg),
            ],

            Text(
              _sourceText,
              style: context.texts.titleMedium?.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Divider(),
            const SizedBox(height: AppSpacing.lg),

            Text(
              target.name,
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_failure != null)
              FailureBanner(
                failure: _failure!,
                isBusy: _isDownloading,
                onAction:
                    _failure!.kind == AppFailureKind.languagePackMissing
                    ? _downloadPack
                    : null,
              )
            else
              SelectableText(
                _translation ?? '',
                textDirection: target.textDirection,
                style: context.texts.headlineSmall?.copyWith(height: 1.3),
              ),

            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                if (_translation != null && _failure == null)
                  SpeakButton(text: _translation!, language: target),
                const Spacer(),
                IconButton(
                  onPressed: () async {
                    unawaited(HapticFeedback.selectionClick());
                    await ref
                        .read(phraseFavoritesProvider.notifier)
                        .toggle(widget.phrase.id);
                    if (!context.mounted) return;
                    AppFeedback.showMessage(
                      context,
                      isSaved ? 'Removed from saved' : 'Saved to your phrases',
                    );
                  },
                  tooltip: isSaved ? 'Remove from saved' : 'Save this phrase',
                  icon: Icon(
                    isSaved ? Icons.star_rounded : Icons.star_border_rounded,
                    color: isSaved ? context.palette.warning : null,
                  ),
                ),
                IconButton(
                  onPressed: _translation == null
                      ? null
                      : () async {
                          await Clipboard.setData(
                            ClipboardData(text: _translation!),
                          );
                          if (!context.mounted) return;
                          AppFeedback.showMessage(context, 'Copied');
                        },
                  tooltip: 'Copy',
                  icon: const Icon(Icons.copy_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: _openInTranslate,
              icon: const Icon(Icons.edit_outlined, size: 20),
              label: const Text('Edit this phrase'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Switches between the direct wording and the softer one.
///
/// Both are written by hand and the labels avoid implying anything was
/// generated: it is simply another way to say the same thing.
class _VariantToggle extends StatelessWidget {
  const _VariantToggle({required this.useNatural, required this.onChanged});

  final bool useNatural;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<bool>(
      segments: const <ButtonSegment<bool>>[
        ButtonSegment<bool>(value: false, label: Text('Direct')),
        ButtonSegment<bool>(value: true, label: Text('Softer')),
      ],
      selected: <bool>{useNatural},
      onSelectionChanged: (Set<bool> selection) =>
          onChanged(selection.first),
      showSelectedIcon: false,
    );
  }
}

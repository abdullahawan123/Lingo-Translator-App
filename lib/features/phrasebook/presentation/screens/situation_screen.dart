import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../translation/presentation/widgets/language_selector_bar.dart';
import '../../data/phrase_catalog.dart';
import '../../domain/phrase.dart';
import '../widgets/phrase_tile.dart';

/// Every phrase for one situation, translated on tap.
class SituationScreen extends ConsumerWidget {
  const SituationScreen({super.key, required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PhraseCategory? category = PhraseCatalog.categoryById(categoryId);

    if (category == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Phrases')),
        body: const Center(child: Text("That situation isn't available.")),
      );
    }

    final List<Phrase> phrases = PhraseCatalog.forCategory(category.id);
    final bool isEmergency = category.id == PhraseCatalog.emergency.id;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Text(category.emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: AppSpacing.sm),
            Text(category.name),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.sm,
          AppSpacing.screenPadding,
          AppSpacing.xxxl,
        ),
        children: <Widget>[
          Text(category.description, style: context.texts.bodyMedium),
          const SizedBox(height: AppSpacing.lg),
          const LanguageSelectorBar(),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Tap a phrase to see it in your chosen language.',
            style: context.texts.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          for (final Phrase phrase in phrases)
            PhraseTile(phrase: phrase, emphasise: isEmergency),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../routing/app_router.dart';
import '../../data/phrase_catalog.dart';
import '../../domain/phrase.dart';

/// The horizontal row of situations on the home screen.
///
/// This is the answer to "I don't know what to type": the user picks the
/// situation they are in and gets phrases that already work.
class SituationsStrip extends StatelessWidget {
  const SituationsStrip({super.key});

  static const double _cardWidth = 132;
  static const double _stripHeight = 128;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _stripHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        itemCount: PhraseCatalog.featured.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (BuildContext context, int index) {
          final PhraseCategory category = PhraseCatalog.featured[index];
          return SituationCard(
            category: category,
            width: _cardWidth,
            onTap: () => context.push(AppRoutes.situationPath(category.id)),
          );
        },
      ),
    );
  }
}

/// A single situation tile, reused by the home strip and the phrasebook grid.
class SituationCard extends StatelessWidget {
  const SituationCard({
    super.key,
    required this.category,
    required this.onTap,
    this.width,
  });

  final PhraseCategory category;
  final VoidCallback onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final int phraseCount = PhraseCatalog.forCategory(category.id).length;

    return Semantics(
      button: true,
      label: '${category.name}. $phraseCount phrases. ${category.description}',
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        child: Material(
          color: context.colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: context.colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    category.emoji,
                    style: const TextStyle(fontSize: 30),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        category.name,
                        style: context.texts.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '$phraseCount phrases',
                        style: context.texts.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

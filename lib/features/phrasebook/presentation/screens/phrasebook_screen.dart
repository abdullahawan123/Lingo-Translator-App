import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../routing/app_router.dart';
import '../../data/phrase_catalog.dart';
import '../../domain/phrase.dart';
import '../state/phrasebook_controller.dart';
import '../widgets/phrase_tile.dart';
import '../widgets/situations_strip.dart';

/// Browse every situation, search all phrases, and see the ones you saved.
class PhrasebookScreen extends ConsumerStatefulWidget {
  const PhrasebookScreen({super.key});

  @override
  ConsumerState<PhrasebookScreen> createState() => _PhrasebookScreenState();
}

class _PhrasebookScreenState extends ConsumerState<PhrasebookScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String query = ref.watch(phraseSearchQueryProvider);
    final bool searching = query.trim().isNotEmpty;
    final List<Phrase> saved = ref.watch(savedPhrasesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Phrases')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.sm,
          AppSpacing.screenPadding,
          AppSpacing.xxxl,
        ),
        children: <Widget>[
          TextField(
            controller: _searchController,
            onChanged: (String value) =>
                ref.read(phraseSearchQueryProvider.notifier).state = value,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search phrases',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searching
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        ref.read(phraseSearchQueryProvider.notifier).state = '';
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          if (searching)
            ..._buildSearchResults(query)
          else ...<Widget>[
            if (saved.isNotEmpty) ...<Widget>[
              const SectionHeader(
                title: 'Saved',
                subtitle: 'The phrases you starred',
              ),
              for (final Phrase phrase in saved) PhraseTile(phrase: phrase),
              const SizedBox(height: AppSpacing.xl),
            ],
            const SectionHeader(
              title: 'Situations',
              subtitle: 'Pick where you are',
            ),
            const _CategoryGrid(),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildSearchResults(String query) {
    final List<Phrase> matches = PhraseCatalog.search(query);
    if (matches.isEmpty) {
      return <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.huge),
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No phrases found',
            message:
                'Nothing matches “${query.trim()}”. Try a different word, or '
                'type what you want to say on the Translate screen.',
          ),
        ),
      ];
    }

    return <Widget>[
      SectionHeader(
        title: '${matches.length} ${matches.length == 1 ? 'phrase' : 'phrases'}',
      ),
      for (final Phrase phrase in matches) PhraseTile(phrase: phrase),
    ];
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        childAspectRatio: 1.25,
      ),
      itemCount: PhraseCatalog.categories.length,
      itemBuilder: (BuildContext context, int index) {
        final PhraseCategory category = PhraseCatalog.categories[index];
        return SituationCard(
          category: category,
          onTap: () => context.push(AppRoutes.situationPath(category.id)),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../services/translation/language.dart';
import '../../../../services/translation/language_catalog.dart';
import '../state/language_controller.dart';

/// Bottom sheet for choosing a language.
///
/// Returns the chosen [Language], or null if the user dismissed it.
Future<Language?> showLanguagePicker(
  BuildContext context, {
  required Language selected,
  required bool allowAutoDetect,
  required String title,
}) {
  return showModalBottomSheet<Language>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext sheetContext) {
      return _LanguagePickerSheet(
        selected: selected,
        allowAutoDetect: allowAutoDetect,
        title: title,
      );
    },
  );
}

class _LanguagePickerSheet extends ConsumerStatefulWidget {
  const _LanguagePickerSheet({
    required this.selected,
    required this.allowAutoDetect,
    required this.title,
  });

  final Language selected;
  final bool allowAutoDetect;
  final String title;

  @override
  ConsumerState<_LanguagePickerSheet> createState() =>
      _LanguagePickerSheetState();
}

class _LanguagePickerSheetState extends ConsumerState<_LanguagePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool searching = _query.trim().isNotEmpty;
    final List<Language> matches = LanguageCatalog.search(_query);
    final List<Language> recents = ref.watch(recentLanguagesProvider);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              0,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(widget.title, style: context.texts.titleLarge),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  tooltip: 'Close',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: TextField(
              controller: _searchController,
              onChanged: (String value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search languages',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searching
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: searching
                ? _buildSearchResults(matches)
                : _buildBrowse(recents),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(List<Language> matches) {
    if (matches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxxl),
          child: Text(
            'No languages match “${_query.trim()}”.',
            style: context.texts.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      itemCount: matches.length,
      itemBuilder: (BuildContext context, int index) {
        return _LanguageTile(
          language: matches[index],
          isSelected: matches[index].code == widget.selected.code,
          onTap: () => Navigator.of(context).pop(matches[index]),
        );
      },
    );
  }

  Widget _buildBrowse(List<Language> recents) {
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      children: <Widget>[
        if (widget.allowAutoDetect) ...<Widget>[
          _LanguageTile(
            language: kAutoDetectLanguage,
            isSelected:
                widget.selected.code == kAutoDetectLanguage.code,
            subtitleOverride: 'Work it out from what I type',
            leadingIcon: Icons.auto_awesome,
            onTap: () => Navigator.of(context).pop(kAutoDetectLanguage),
          ),
          const Divider(height: AppSpacing.xxl),
        ],
        if (recents.isNotEmpty) ...<Widget>[
          const _GroupLabel(label: 'Recent'),
          for (final Language language in recents)
            _LanguageTile(
              language: language,
              isSelected: language.code == widget.selected.code,
              onTap: () => Navigator.of(context).pop(language),
            ),
          const SizedBox(height: AppSpacing.lg),
        ],
        const _GroupLabel(label: 'Popular'),
        for (final Language language in LanguageCatalog.popular)
          _LanguageTile(
            language: language,
            isSelected: language.code == widget.selected.code,
            onTap: () => Navigator.of(context).pop(language),
          ),
        const SizedBox(height: AppSpacing.lg),
        const _GroupLabel(label: 'All languages'),
        for (final Language language in LanguageCatalog.all)
          _LanguageTile(
            language: language,
            isSelected: language.code == widget.selected.code,
            onTap: () => Navigator.of(context).pop(language),
          ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Text(
        label,
        style: context.texts.labelLarge?.copyWith(
          color: context.palette.textSecondary,
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.language,
    required this.isSelected,
    required this.onTap,
    this.subtitleOverride,
    this.leadingIcon,
  });

  final Language language;
  final bool isSelected;
  final VoidCallback onTap;
  final String? subtitleOverride;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    // The native name is only worth showing when it differs from the English
    // one, otherwise every row reads "English / English".
    final String? subtitle =
        subtitleOverride ??
        (language.nativeName == language.name ? null : language.nativeName);

    return ListTile(
      onTap: onTap,
      selected: isSelected,
      selectedTileColor: context.colors.primary.withValues(alpha: 0.08),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      leading: CircleAvatar(
        backgroundColor: isSelected
            ? context.colors.primary
            : context.palette.surfaceMuted,
        foregroundColor: isSelected
            ? context.colors.onPrimary
            : context.palette.textSecondary,
        child: leadingIcon != null
            ? Icon(leadingIcon, size: 20)
            : Text(
                language.initial,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
      ),
      title: Text(language.name),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              textDirection: subtitleOverride == null
                  ? language.textDirection
                  : null,
            ),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: context.colors.primary)
          : null,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

/// What the app does with your data, in plain language.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.lg,
          AppSpacing.screenPadding,
          AppSpacing.xxxl,
        ),
        children: <Widget>[
          Text(AppConstants.appName, style: context.texts.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(AppConstants.appTagline, style: context.texts.bodyMedium),
          const SizedBox(height: AppSpacing.lg),
          const _VersionLine(),

          const SizedBox(height: AppSpacing.xxl),
          const _Section(
            title: 'Your privacy',
            body:
                'There is no account and no server. Your translation history '
                'and saved phrases are stored on this device only, and are '
                'deleted when you delete them or uninstall the app.\n\n'
                'You can clear everything at any time from Settings.',
          ),
          const _Section(
            title: 'How translation works',
            body:
                'Translation runs on your device using downloadable language '
                'packs. Once a language is downloaded it keeps working with '
                'no internet connection.\n\n'
                'Voice input uses your phone’s own speech recognition, which '
                'on some devices needs a connection.',
          ),
          const _Section(
            title: 'A note on accuracy',
            body:
                'Automatic translation is very good at getting the meaning '
                'across, but it is not perfect. For anything medical, legal or '
                'official, please use a professional translator.',
          ),
          const _Section(
            title: 'Ads',
            body:
                'This app is free and shows occasional ads. Ads are never '
                'shown while you are speaking, using the camera, or in the '
                'middle of a translation.',
          ),
        ],
      ),
    );
  }
}

class _VersionLine extends StatelessWidget {
  const _VersionLine();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (BuildContext context, AsyncSnapshot<PackageInfo> snapshot) {
        final PackageInfo? info = snapshot.data;
        // Reads the real installed version rather than a number copied here by
        // hand that would drift out of date.
        final String label = info == null
            ? 'Version'
            : 'Version ${info.version} (${info.buildNumber})';
        return Text(label, style: context.texts.bodySmall);
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: context.texts.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            style: context.texts.bodyMedium?.copyWith(
              color: context.palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

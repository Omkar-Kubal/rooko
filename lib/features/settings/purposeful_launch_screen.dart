import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/app_typography.dart';
import 'creator_shelf_screen.dart';
import 'hashtag_shelf_screen.dart';
import 'youtube_destination_screen.dart';

class PurposefulLaunchScreen extends StatelessWidget {
  const PurposefulLaunchScreen({
    super.key,
    required this.openInstagramProfile,
    required this.openInstagramHashtag,
    required this.openInstagramApp,
    required this.openYoutubeDestination,
    required this.openYoutubeSearch,
    required this.openYoutubeApp,
    required this.openExternalBrowser,
    required this.onSuccessfulLaunch,
  });

  final Future<bool> Function(String handle) openInstagramProfile;
  final Future<bool> Function(String tag) openInstagramHashtag;
  final Future<bool> Function() openInstagramApp;
  final Future<bool> Function(String url) openYoutubeDestination;
  final Future<bool> Function(String query) openYoutubeSearch;
  final Future<bool> Function() openYoutubeApp;
  final Future<bool> Function(Uri uri) openExternalBrowser;
  final VoidCallback onSuccessfulLaunch;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.maybePop(context),
          icon: const AppIcon(
            icon: AppIcons.back,
            semanticLabel: 'Back',
            size: AppIconSizes.large,
          ),
        ),
        title: Text('Start with purpose', style: AppTypography.pageTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x4,
          AppSpacing.x3,
          AppSpacing.x4,
          AppSpacing.x8,
        ),
        children: [
          Text(
            'Choose a saved place to begin.',
            style: AppTypography.body.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.x3),
          _DestinationChoice(
            key: const ValueKey('purposeful-launch-creator'),
            icon: AppIcons.creatorGroup,
            title: 'Creator',
            subtitle: 'Open a saved Instagram profile',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CreatorShelfScreen(
                  openInstagramProfile: openInstagramProfile,
                  openInstagramApp: openInstagramApp,
                  openInBrowser: openExternalBrowser,
                  showOpenAppNormally: true,
                  onSuccessfulLaunch: onSuccessfulLaunch,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          _DestinationChoice(
            key: const ValueKey('purposeful-launch-hashtag'),
            icon: AppIcons.hashtag,
            title: 'Hashtag',
            subtitle: 'Open a saved Instagram search',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HashtagShelfScreen(
                  openInstagramHashtag: openInstagramHashtag,
                  openInstagramApp: openInstagramApp,
                  openInBrowser: openExternalBrowser,
                  showOpenAppNormally: true,
                  onSuccessfulLaunch: onSuccessfulLaunch,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          _DestinationChoice(
            key: const ValueKey('purposeful-launch-long-video'),
            icon: AppIcons.externalLink,
            title: 'Long video',
            subtitle: 'Open a saved YouTube destination or search',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => YoutubeDestinationScreen(
                  openYoutubeDestination: openYoutubeDestination,
                  openYoutubeSearch: openYoutubeSearch,
                  openYoutubeApp: openYoutubeApp,
                  openInBrowser: openExternalBrowser,
                  onSuccessfulLaunch: onSuccessfulLaunch,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DestinationChoice extends StatelessWidget {
  const _DestinationChoice({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final AppIconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x4,
          vertical: AppSpacing.x1,
        ),
        leading: AppIcon(icon: icon, size: AppIconSizes.large),
        title: Text(title, style: AppTypography.cardTitle),
        subtitle: Text(
          subtitle,
          style: AppTypography.supporting.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        trailing: const AppIcon(icon: AppIcons.next),
        onTap: onTap,
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/app_typography.dart';
import 'creator_shelf_screen.dart';
import 'daily_count_limit_screen.dart';
import 'hashtag_shelf_screen.dart';
import 'sleep_routine_screen.dart';
import 'youtube_destination_screen.dart';

class FocusToolsScreen extends StatelessWidget {
  const FocusToolsScreen({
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

  final InstagramProfileOpener openInstagramProfile;
  final InstagramHashtagOpener openInstagramHashtag;
  final InstagramAppOpener openInstagramApp;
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
        title: Text('Focus tools', style: AppTypography.pageTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x4,
          AppSpacing.x3,
          AppSpacing.x4,
          AppSpacing.x8,
        ),
        children: [
          const _FocusToolsSectionTitle('Shelves'),
          Card(
            color: colors.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: ListTile(
              key: const ValueKey('focus-tools-creator-shelf'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x4,
                vertical: AppSpacing.x1,
              ),
              leading: const AppIcon(
                icon: AppIcons.creatorGroup,
                size: AppIconSizes.large,
              ),
              title: Text('Creator shelf', style: AppTypography.cardTitle),
              subtitle: Text(
                'Saved Instagram profiles',
                style: AppTypography.supporting.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              trailing: const AppIcon(icon: AppIcons.next),
              onTap: () => _showFocusToolSheet(
                context,
                CreatorShelfScreen(
                  openInstagramProfile: openInstagramProfile,
                  openInBrowser: openExternalBrowser,
                  inBottomSheet: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          Card(
            color: colors.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: ListTile(
              key: const ValueKey('focus-tools-hashtag-shelf'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x4,
                vertical: AppSpacing.x1,
              ),
              leading: const AppIcon(
                icon: AppIcons.hashtag,
                size: AppIconSizes.large,
              ),
              title: Text('Hashtag shelf', style: AppTypography.cardTitle),
              subtitle: Text(
                'Saved Instagram searches',
                style: AppTypography.supporting.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              trailing: const AppIcon(icon: AppIcons.next),
              onTap: () => _showFocusToolSheet(
                context,
                HashtagShelfScreen(
                  openInstagramHashtag: openInstagramHashtag,
                  openInstagramApp: openInstagramApp,
                  openInBrowser: openExternalBrowser,
                  inBottomSheet: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          Card(
            color: colors.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: ListTile(
              key: const ValueKey('focus-tools-youtube-shelf'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x4,
                vertical: AppSpacing.x1,
              ),
              leading: const AppIcon(
                icon: AppIcons.externalLink,
                size: AppIconSizes.large,
              ),
              title: Text('YouTube shelf', style: AppTypography.cardTitle),
              subtitle: Text(
                'Saved YouTube destinations and search',
                style: AppTypography.supporting.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              trailing: const AppIcon(icon: AppIcons.next),
              onTap: () => _showFocusToolSheet(
                context,
                YoutubeDestinationScreen(
                  openYoutubeDestination: openYoutubeDestination,
                  openYoutubeSearch: openYoutubeSearch,
                  openYoutubeApp: openYoutubeApp,
                  openInBrowser: openExternalBrowser,
                  onSuccessfulLaunch: onSuccessfulLaunch,
                  inBottomSheet: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x6),
          const _FocusToolsSectionTitle('Pauses'),
          Card(
            color: colors.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: ListTile(
              key: const ValueKey('focus-tools-sleep-routine'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x4,
                vertical: AppSpacing.x1,
              ),
              leading: const AppIcon(
                icon: AppIcons.timer,
                size: AppIconSizes.large,
              ),
              title: Text('Sleep routine', style: AppTypography.cardTitle),
              subtitle: Text(
                'Schedule a pause for Reels and Shorts',
                style: AppTypography.supporting.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              trailing: const AppIcon(icon: AppIcons.next),
              onTap: () => _showFocusToolSheet(
                context,
                const SleepRoutineScreen(inBottomSheet: true),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.x3),
          Card(
            color: colors.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: ListTile(
              key: const ValueKey('focus-tools-daily-count-limit'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.x4,
                vertical: AppSpacing.x1,
              ),
              leading: const AppIcon(
                icon: AppIcons.limits,
                size: AppIconSizes.large,
              ),
              title: Text('Daily count limit', style: AppTypography.cardTitle),
              subtitle: Text(
                'Pause Reels and Shorts at your count',
                style: AppTypography.supporting.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              trailing: const AppIcon(icon: AppIcons.next),
              onTap: () => showDailyCountLimitSheet(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _FocusToolsSectionTitle extends StatelessWidget {
  const _FocusToolsSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: AppSpacing.x2, bottom: AppSpacing.x2),
    child: Semantics(
      header: true,
      child: Text(
        title.toUpperCase(),
        style: AppTypography.supporting.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

Future<void> showDailyCountLimitSheet(BuildContext context) =>
    _showFocusToolSheet(context, const DailyCountLimitScreen());

Future<void> _showFocusToolSheet(BuildContext context, Widget content) {
  final reduceMotion = MediaQuery.of(context).disableAnimations;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    barrierColor: AppColors.scrim,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
    ),
    clipBehavior: Clip.antiAlias,
    sheetAnimationStyle: reduceMotion
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 320),
            reverseDuration: Duration(milliseconds: 260),
          ),
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.sizeOf(sheetContext).height * 0.95,
      child: content,
    ),
  );
}

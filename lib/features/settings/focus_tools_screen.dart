import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/pro/pro_controller.dart';
import 'creator_shelf_screen.dart';
import 'daily_count_limit_screen.dart';
import 'focus_tool_accent.dart';
import 'hashtag_shelf_screen.dart';
import 'rooko_pro_paywall.dart';
import 'sleep_routine_screen.dart';
import 'youtube_destination_screen.dart';

class FocusToolsScreen extends StatefulWidget {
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
    this.pro,
  });

  final InstagramProfileOpener openInstagramProfile;
  final InstagramHashtagOpener openInstagramHashtag;
  final InstagramAppOpener openInstagramApp;
  final Future<bool> Function(String url) openYoutubeDestination;
  final Future<bool> Function(String query) openYoutubeSearch;
  final Future<bool> Function() openYoutubeApp;
  final Future<bool> Function(Uri uri) openExternalBrowser;
  final VoidCallback onSuccessfulLaunch;

  /// Rooko Pro state; defaults to the shared controller.
  final ProController? pro;

  @override
  State<FocusToolsScreen> createState() => _FocusToolsScreenState();
}

class _FocusToolsScreenState extends State<FocusToolsScreen> {
  ProController get _pro => widget.pro ?? ProController.shared;

  @override
  void initState() {
    super.initState();
    unawaited(_pro.load());
  }

  bool get _locked => _pro.loaded && !_pro.active;

  Future<void> _open(
    ProFocusTool tool,
    Future<void> Function() openTool,
  ) async {
    if (!_pro.loaded) await _pro.load();
    if (!mounted) return;
    if (_pro.active) {
      await openTool();
    } else {
      await showLockedFocusToolSheet(context, tool, pro: _pro);
    }
  }

  Widget _toolTile({
    required ProFocusTool tool,
    required String key,
    required String subtitle,
    required Future<void> Function() openTool,
  }) {
    final colors = Theme.of(context).colorScheme;
    final accent = FocusToolAccentStyle.text(context, tool.accent);
    return Card(
      color: colors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: ListTile(
        key: ValueKey(key),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.x4,
          vertical: AppSpacing.x1,
        ),
        leading: AppIcon(
          icon: tool.icon,
          size: AppIconSizes.large,
          color: accent,
        ),
        title: Text(
          tool.title,
          style: AppTypography.cardTitle.copyWith(color: accent),
        ),
        subtitle: Text(
          subtitle,
          style: AppTypography.supporting.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        trailing: _locked
            ? const ProLockChip()
            : AppIcon(icon: AppIcons.next, color: accent),
        onTap: () => _open(tool, openTool),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _pro,
      builder: (context, _) => Scaffold(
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
          actions: [
            IconButton(
              key: const ValueKey('focus-tools-pro-crown'),
              tooltip: 'View Rooko Pro',
              onPressed: () => showRookoProPaywall(context, pro: _pro),
              icon: AppIcon(
                icon: AppIcons.crown,
                semanticLabel: 'View Rooko Pro',
                size: AppIconSizes.large,
                color: proGold(context),
              ),
            ),
            const SizedBox(width: AppSpacing.x1),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x4,
            AppSpacing.x3,
            AppSpacing.x4,
            AppSpacing.x8,
          ),
          children: [
            if (_locked) ...[
              ProUnlockBanner(
                onTap: () => showRookoProPaywall(context, pro: _pro),
              ),
              const SizedBox(height: AppSpacing.x6),
            ],
            const _FocusToolsSectionTitle('Shelves'),
            _toolTile(
              tool: ProFocusTool.creatorShelf,
              key: 'focus-tools-creator-shelf',
              subtitle: 'Saved Instagram profiles',
              openTool: () => _showFocusToolSheet(
                context,
                CreatorShelfScreen(
                  openInstagramProfile: widget.openInstagramProfile,
                  openInBrowser: widget.openExternalBrowser,
                  inBottomSheet: true,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x3),
            _toolTile(
              tool: ProFocusTool.hashtagShelf,
              key: 'focus-tools-hashtag-shelf',
              subtitle: 'Saved Instagram searches',
              openTool: () => _showFocusToolSheet(
                context,
                HashtagShelfScreen(
                  openInstagramHashtag: widget.openInstagramHashtag,
                  openInstagramApp: widget.openInstagramApp,
                  openInBrowser: widget.openExternalBrowser,
                  inBottomSheet: true,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x3),
            _toolTile(
              tool: ProFocusTool.youtubeShelf,
              key: 'focus-tools-youtube-shelf',
              subtitle: 'Saved YouTube destinations and search',
              openTool: () => _showFocusToolSheet(
                context,
                YoutubeDestinationScreen(
                  openYoutubeDestination: widget.openYoutubeDestination,
                  openYoutubeSearch: widget.openYoutubeSearch,
                  openYoutubeApp: widget.openYoutubeApp,
                  openInBrowser: widget.openExternalBrowser,
                  onSuccessfulLaunch: widget.onSuccessfulLaunch,
                  inBottomSheet: true,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.x6),
            const _FocusToolsSectionTitle('Pauses'),
            _toolTile(
              tool: ProFocusTool.sleepRoutine,
              key: 'focus-tools-sleep-routine',
              subtitle: 'Schedule a pause for Reels and Shorts',
              openTool: () => _showFocusToolSheet(
                context,
                const SleepRoutineScreen(inBottomSheet: true),
              ),
            ),
            const SizedBox(height: AppSpacing.x3),
            _toolTile(
              tool: ProFocusTool.dailyCountLimit,
              key: 'focus-tools-daily-count-limit',
              subtitle: 'Pause Reels and Shorts at your count',
              openTool: () => showDailyCountLimitSheet(context),
            ),
          ],
        ),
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
    builder: (sheetContext) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.95,
      ),
      child: content,
    ),
  );
}

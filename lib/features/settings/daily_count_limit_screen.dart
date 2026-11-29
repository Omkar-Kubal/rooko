import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/platform/daily_count_limit_platform.dart';
import 'focus_tool_accent.dart';
import 'focus_tool_sheet_header.dart';

class DailyCountLimitScreen extends StatefulWidget {
  const DailyCountLimitScreen({
    super.key,
    this.platform = const MethodChannelDailyCountLimitPlatform(),
  });

  final DailyCountLimitPlatform platform;

  @override
  State<DailyCountLimitScreen> createState() => _DailyCountLimitScreenState();
}

class _DailyCountLimitScreenState extends State<DailyCountLimitScreen>
    with WidgetsBindingObserver {
  DailyCountLimitSnapshot? _snapshot;
  bool _busy = false;
  bool _awaitingAccessibilityReturn = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_awaitingAccessibilityReturn) {
      _awaitingAccessibilityReturn = false;
      _completeAccessibilitySetup();
    } else {
      _refresh();
    }
  }

  Future<void> _completeAccessibilitySetup() async {
    await _refresh();
    final snapshot = _snapshot;
    if (!mounted || snapshot == null) return;
    if (!snapshot.accessibilityEnabled || !snapshot.serviceOperational) {
      setState(
        () => _error = 'Rooko Accessibility is still unavailable. Turn it on, then enable the limit.',
      );
      return;
    }
    if (!snapshot.trackingConsent || !snapshot.disclosureAccepted) return;
    try {
      await widget.platform.setEnabled(true);
      await _refresh();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Could not enable the limit.');
      }
    }
  }

  Future<void> _refresh({bool clearError = true}) async {
    try {
      final snapshot = await widget.platform.getSnapshot();
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        if (clearError) _error = null;
      });
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.message ?? 'Limit status is unavailable.',
        );
      }
    }
  }

  Future<bool> _showDisclosure() async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Daily count limit', style: AppTypography.sectionTitle),
          content: const SingleChildScrollView(
            child: Text(
              'Rooko uses your combined Reels and Shorts count to pause recognized feeds '
              'when you reach the limit you choose. Counts can be estimates, so a pause '
              'can come early or late. Rooko briefly checks bounded visible screen '
              'identifiers in selected Instagram and YouTube feeds. It does not read '
              'messages or save posts, labels, images, or videos for this limit. '
              'Your limit, consent, and Unblock for today date stay on this device. '
              'You can turn the limit off or revoke Accessibility access at any time.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Agree and continue'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _toggle(bool enabled) async {
    final snapshot = _snapshot;
    if (snapshot == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (enabled && !snapshot.disclosureAccepted) {
        if (!await _showDisclosure()) return;
        await widget.platform.setDisclosureConsent(true);
      }
      if (enabled && !snapshot.trackingConsent) {
        if (mounted) {
          setState(
            () => _error = 'Set up Rooko tracking before enabling this limit.',
          );
        }
        return;
      }
      if (enabled &&
          (!snapshot.accessibilityEnabled || !snapshot.serviceOperational)) {
        final opened = await widget.platform.openAccessibilitySettings();
        if (opened) _awaitingAccessibilityReturn = true;
        if (mounted && !opened) {
          setState(
            () => _error = 'Android Accessibility Settings could not open.',
          );
        }
        return;
      }
      await widget.platform.setEnabled(enabled);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Could not update the limit.');
      }
    } finally {
      await _refresh(clearError: false);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changeLimit(int delta) async {
    final snapshot = _snapshot;
    if (snapshot == null || _busy) return;
    final limit = (snapshot.limit + delta).clamp(10, 500);
    if (limit == snapshot.limit) return;
    setState(() => _busy = true);
    try {
      await widget.platform.saveConfig(snapshot.enabled, limit);
      await _refresh();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Could not save the limit.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openAccessibilitySettings() async {
    try {
      final opened = await widget.platform.openAccessibilitySettings();
      if (opened) {
        _awaitingAccessibilityReturn = true;
      } else if (mounted) {
        setState(
          () => _error = 'Android Accessibility Settings could not open.',
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () => _error =
              error.message ?? 'Android Accessibility Settings could not open.',
        );
      }
    }
  }

  Future<void> _unblock() async {
    final colors = Theme.of(context).colorScheme;
    final limit = _snapshot?.limit;
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('Unblock for today?', style: AppTypography.pageTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reels and Shorts open again in Instagram and YouTube until midnight.',
                  style: AppTypography.body,
                ),
                if (limit != null) ...[
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    'Your limit of $limit stays on for tomorrow.',
                    style: AppTypography.body.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
            actionsPadding: const EdgeInsets.fromLTRB(
              AppSpacing.x6,
              0,
              AppSpacing.x6,
              AppSpacing.x6,
            ),
            actions: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    style: _primaryPill(colors),
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Keep feeds paused'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: _secondaryPill(colors),
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Unblock until midnight'),
                  ),
                ],
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.platform.unblockForToday();
      await _refresh();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.message ?? 'Could not unblock today.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _status(DailyCountLimitSnapshot value) => switch (value.status) {
    DailyCountLimitStatus.disabled => 'Limit is off',
    DailyCountLimitStatus.needsConsent =>
      'Review the disclosure to turn on the limit.',
    DailyCountLimitStatus.needsTracking =>
      'Set up Rooko tracking to use this limit.',
    DailyCountLimitStatus.needsAccessibility =>
      'Accessibility access is needed.',
    DailyCountLimitStatus.serviceUnavailable =>
      'Rooko Accessibility is not running.',
    DailyCountLimitStatus.unavailableTotal => 'Today’s count is unavailable.',
    DailyCountLimitStatus.recognitionUnavailable =>
      'Feed recognition is unavailable for the selected apps.',
    DailyCountLimitStatus.pauseUnavailable =>
      'Pause is unavailable on this screen.',
    DailyCountLimitStatus.unblocked => 'Feeds open until midnight',
    DailyCountLimitStatus.reached => 'Limit reached',
    DailyCountLimitStatus.below =>
      '${(value.limit - (value.total ?? 0)).clamp(0, value.limit)} left today',
  };

  /// Neutral fill for tiles, tracks, and secondary pills in each theme.
  Color _quietFill() => Theme.of(context).brightness == Brightness.dark
      ? AppColors.accentDark
      : AppColors.dividerLight;

  ButtonStyle _primaryPill(ColorScheme colors) => FilledButton.styleFrom(
    backgroundColor: FocusToolAccentStyle.text(
      context,
      FocusToolAccent.combined,
    ),
    foregroundColor: FocusToolAccentStyle.onAccent(context),
    disabledBackgroundColor: colors.onSurface.withValues(alpha: 0.38),
    minimumSize: const Size.fromHeight(52),
    shape: const StadiumBorder(),
    textStyle: AppTypography.button,
  );

  ButtonStyle _secondaryPill(ColorScheme colors) => FilledButton.styleFrom(
    backgroundColor: _quietFill(),
    foregroundColor: colors.onSurface,
    minimumSize: const Size.fromHeight(52),
    shape: const StadiumBorder(),
    textStyle: AppTypography.button,
  );

  Widget _sectionLabel(String title) => Text(
    title.toUpperCase(),
    style: AppTypography.supporting.copyWith(
      color: FocusToolAccentStyle.text(context, FocusToolAccent.combined),
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
    ),
  );

  Widget _statusChip(ColorScheme colors, AppIconData icon, String label) =>
      Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: _quietFill(),
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              icon: icon,
              size: 16,
              color: FocusToolAccentStyle.text(
                context,
                FocusToolAccent.combined,
              ),
            ),
            const SizedBox(width: AppSpacing.x2),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppTypography.button.copyWith(
                  color: FocusToolAccentStyle.text(
                    context,
                    FocusToolAccent.combined,
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _hero(ColorScheme colors, DailyCountLimitSnapshot? snapshot) {
    final limit = snapshot?.limit ?? 100;
    final total = snapshot?.total;
    final status = snapshot?.status;
    final unblocked = status == DailyCountLimitStatus.unblocked;
    final paused = status == DailyCountLimitStatus.reached;
    final active = snapshot?.enabled == true;
    final fraction = total == null ? 0.0 : (total / limit).clamp(0.0, 1.0);
    final fillColor = unblocked
        ? (Theme.of(context).brightness == Brightness.dark
              ? AppColors.outlineDark
              : AppColors.outlineLight)
        : FocusToolAccentStyle.text(context, FocusToolAccent.combined);
    return Column(
      children: [
        if (paused) ...[
          _statusChip(colors, AppIcons.pause, 'Feeds paused'),
          const SizedBox(height: AppSpacing.x4),
        ] else if (unblocked) ...[
          _statusChip(colors, AppIcons.unlock, 'Unblocked for today'),
          const SizedBox(height: AppSpacing.x4),
        ] else
          const SizedBox(height: AppSpacing.x2),
        Semantics(
          label:
              '${total ?? 'Unknown'} of $limit Reels and Shorts counted today',
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  total?.toString() ?? '–',
                  style: AppTypography.metric.copyWith(
                    fontSize: 72,
                    height: 80 / 72,
                    letterSpacing: -1,
                    color: total == null
                        ? colors.onSurfaceVariant
                        : FocusToolAccentStyle.text(
                            context,
                            FocusToolAccent.combined,
                          ),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: AppSpacing.x2),
                Text(
                  '/ $limit',
                  style: AppTypography.pageTitle.copyWith(
                    fontWeight: FontWeight.w500,
                    color:
                        status == DailyCountLimitStatus.below ||
                            status == DailyCountLimitStatus.reached ||
                            status == DailyCountLimitStatus.unblocked
                        ? FocusToolAccentStyle.text(
                            context,
                            FocusToolAccent.combined,
                          )
                        : colors.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
        ExcludeSemantics(
          child: Text(
            'Reels and Shorts counted today',
            textAlign: TextAlign.center,
            style: AppTypography.supporting.copyWith(
              fontSize: AppTypeScale.small,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.x6),
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: SizedBox(
              height: 8,
              width: double.infinity,
              child: Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: _quietFill())),
                  if (active)
                    FractionallySizedBox(
                      widthFactor: fraction,
                      heightFactor: 1,
                      child: ColoredBox(color: fillColor),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.x2),
        Semantics(
          liveRegion: true,
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.x3,
              runSpacing: AppSpacing.x1,
              children: [
                Text(
                  snapshot == null
                      ? 'Loading limit status…'
                      : _status(snapshot),
                  style: AppTypography.supporting.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  unblocked ? 'Back on tomorrow' : 'Resets at midnight',
                  style: AppTypography.supporting.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _limitSwitch(ColorScheme colors, DailyCountLimitSnapshot? snapshot) =>
      MergeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Limit on',
                      style: AppTypography.cardTitle.copyWith(
                        color: FocusToolAccentStyle.text(
                          context,
                          FocusToolAccent.combined,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pauses only recognized feeds',
                      style: AppTypography.supporting.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: snapshot?.enabled ?? false,
                onChanged: _busy || snapshot == null ? null : _toggle,
              ),
            ],
          ),
        ),
      );

  Widget _stepButton({
    required ColorScheme colors,
    required AppIconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      fixedSize: const Size.square(48),
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      disabledBackgroundColor: colors.surface.withValues(alpha: 0.5),
    ),
    icon: AppIcon(icon: icon, size: 20, semanticLabel: tooltip),
  );

  Widget _limitStepper(ColorScheme colors, DailyCountLimitSnapshot? snapshot) {
    final limit = snapshot?.limit ?? 100;
    final ready = !_busy && snapshot != null;
    return Container(
      constraints: const BoxConstraints(minHeight: 80),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x3,
        vertical: AppSpacing.x2,
      ),
      decoration: BoxDecoration(
        color: _quietFill(),
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Row(
        children: [
          _stepButton(
            colors: colors,
            icon: AppIcons.remove,
            tooltip: 'Decrease limit by 10',
            onPressed: ready && limit > 10 ? () => _changeLimit(-10) : null,
          ),
          Expanded(
            child: Semantics(
              label: 'Daily limit $limit Reels and Shorts',
              excludeSemantics: true,
              child: Column(
                children: [
                  Text(
                    '$limit',
                    style: AppTypography.pageTitle.copyWith(
                      fontSize: AppTypeScale.xLarge,
                      height: 34 / 28,
                      color: FocusToolAccentStyle.text(
                        context,
                        FocusToolAccent.combined,
                      ),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'Reels and Shorts a day',
                    textAlign: TextAlign.center,
                    style: AppTypography.supporting.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _stepButton(
            colors: colors,
            icon: AppIcons.add,
            tooltip: 'Increase limit by 10',
            onPressed: ready && limit < 500 ? () => _changeLimit(10) : null,
          ),
        ],
      ),
    );
  }

  Widget _appRow(
    ColorScheme colors,
    String title,
    String asset,
    FocusToolAccent accent,
    DailyCountLimitTarget target,
  ) {
    final note = !target.installed
        ? 'Not installed'
        : !target.available
        ? 'This version is not supported'
        : target.estimated
        ? 'Estimated recognition'
        : 'Recognition ready';
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            Image.asset(
              asset,
              width: 28,
              height: 28,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: AppSpacing.x4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.cardTitle.copyWith(
                      color: FocusToolAccentStyle.text(context, accent),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    note,
                    style: AppTypography.supporting.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (target.count != null)
              Semantics(
                label: '${target.count} counted today',
                excludeSemantics: true,
                child: Text(
                  '${target.count}',
                  style: AppTypography.body.copyWith(
                    color: FocusToolAccentStyle.text(context, accent),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final snapshot = _snapshot;
    final status = snapshot?.status;
    final reached = status == DailyCountLimitStatus.reached;
    final unblocked = status == DailyCountLimitStatus.unblocked;
    final needsAccessibility =
        snapshot?.enabled == true &&
        (status == DailyCountLimitStatus.needsAccessibility ||
            status == DailyCountLimitStatus.serviceUnavailable);
    final targets =
        snapshot?.targets ?? const <String, DailyCountLimitTarget>{};
    final rows = <Widget>[
      if (targets['instagram']?.selected == true)
        _appRow(
          colors,
          'Instagram Reels',
          'assets/supported-app-icons/instagram.png',
          FocusToolAccent.instagram,
          targets['instagram']!,
        ),
      if (targets['youtube']?.selected == true)
        _appRow(
          colors,
          'YouTube Shorts',
          'assets/supported-app-icons/youtube-shorts.png',
          FocusToolAccent.youtube,
          targets['youtube']!,
        ),
    ];
    final footnote = reached
        ? 'Opens both feeds until midnight. Your limit stays on for tomorrow.'
        : unblocked
        ? 'Turning the limit off also keeps feeds open.'
        : 'At your limit, both feeds pause. Messages, search and long videos keep working.';

    return Material(
      color: colors.surface,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FocusToolSheetHeader(
              title: 'Daily count limit',
              accent: FocusToolAccent.combined,
            ),
            Flexible(
              fit: FlexFit.loose,
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x6,
                  AppSpacing.x2,
                  AppSpacing.x6,
                  AppSpacing.x8,
                ),
                children: [
                  _hero(colors, snapshot),
                  if (reached || unblocked) ...[
                    const SizedBox(height: AppSpacing.x6),
                    Text(
                      reached
                          ? 'Reels and Shorts are paused in Instagram and YouTube. Messages, search and long videos still work.'
                          : 'Rooko keeps counting. Your limit of ${snapshot!.limit} pauses Reels and Shorts again from tomorrow.',
                      style: AppTypography.body.copyWith(
                        fontSize: AppTypeScale.small,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.x6),
                  _limitSwitch(colors, snapshot),
                  if (needsAccessibility)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _openAccessibilitySettings,
                        child: const Text('Open Accessibility settings'),
                      ),
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.x2),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: AppTypography.supporting.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.x6),
                  _sectionLabel('Daily limit'),
                  const SizedBox(height: AppSpacing.x3),
                  _limitStepper(colors, snapshot),
                  if (rows.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.x6),
                    _sectionLabel('Pauses feeds in'),
                    const SizedBox(height: AppSpacing.x1),
                    ...rows,
                  ],
                  const SizedBox(height: AppSpacing.x6),
                  if (reached) ...[
                    FilledButton(
                      style: _primaryPill(colors),
                      onPressed: _busy ? null : _unblock,
                      child: const Text('Unblock for today'),
                    ),
                    const SizedBox(height: AppSpacing.x3),
                  ],
                  Text(
                    footnote,
                    textAlign: TextAlign.center,
                    style: AppTypography.supporting.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

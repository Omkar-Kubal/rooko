import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/platform/privacy_policy_link.dart';
import '../../core/pro/pro_controller.dart';
import '../../core/pro/pro_products.dart';
import 'focus_tool_accent.dart';

/// The five tools one Rooko Pro subscription unlocks (SRS FR-079).
enum ProFocusTool {
  creatorShelf(
    'Creator shelf',
    'Instagram',
    AppIcons.creatorGroup,
    FocusToolAccent.instagram,
    'Save the Instagram creators you follow on purpose and open their profiles directly.',
  ),
  hashtagShelf(
    'Hashtag shelf',
    'Instagram',
    AppIcons.hashtag,
    FocusToolAccent.instagram,
    'Save the hashtags you care about and open their Instagram search in one tap.',
  ),
  youtubeShelf(
    'YouTube shelf',
    'YouTube',
    AppIcons.externalLink,
    FocusToolAccent.youtube,
    'Save YouTube videos, playlists, and channels, or search, without starting in Shorts.',
  ),
  sleepRoutine(
    'Sleep routine',
    'Both apps',
    AppIcons.timer,
    FocusToolAccent.combined,
    'Pick your nights. Reels and Shorts pause in Instagram and YouTube until morning. Messages, search, and long videos still work.',
  ),
  dailyCountLimit(
    'Daily count limit',
    'Both apps',
    AppIcons.limits,
    FocusToolAccent.combined,
    'Set one daily count. When you reach it, Reels and Shorts pause in both apps. Everything else stays open.',
  );

  const ProFocusTool(
    this.title,
    this.appLabel,
    this.icon,
    this.accent,
    this.description,
  );

  final String title;
  final String appLabel;
  final AppIconData icon;
  final FocusToolAccent accent;
  final String description;
}

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color proGold(BuildContext context) =>
    _isDark(context) ? AppColors.proGoldDark : AppColors.proGoldLight;

Color proGoldContainer(BuildContext context) => _isDark(context)
    ? AppColors.proGoldContainerDark
    : AppColors.proGoldContainerLight;

Color _primaryFill(BuildContext context) =>
    _isDark(context) ? AppColors.textOnDark : AppColors.ink;

Color _onPrimaryFill(BuildContext context) =>
    _isDark(context) ? AppColors.ink : AppColors.textOnDark;

ButtonStyle _primaryButtonStyle(BuildContext context) => FilledButton.styleFrom(
  backgroundColor: _primaryFill(context),
  foregroundColor: _onPrimaryFill(context),
  minimumSize: const Size.fromHeight(54),
  shape: const StadiumBorder(),
  textStyle: AppTypography.cardTitle,
);

/// Opens the Rooko Pro paywall as a full-screen page. Completes with true only
/// when Pro unlocked and the user chose Open Focus tools.
Future<bool> showRookoProPaywall(
  BuildContext context, {
  ProController? pro,
}) async =>
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => RookoProPaywallScreen(pro: pro ?? ProController.shared),
      ),
    ) ??
    false;

/// Gold "ROOKO PRO" label with a crown.
class ProLabelChip extends StatelessWidget {
  const ProLabelChip({super.key});

  @override
  Widget build(BuildContext context) {
    final gold = proGold(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x3,
        vertical: AppSpacing.x1,
      ),
      decoration: BoxDecoration(
        color: proGoldContainer(context),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(icon: AppIcons.crown, size: AppIconSizes.small, color: gold),
          const SizedBox(width: AppSpacing.x1 + 2),
          Text(
            'ROOKO PRO',
            style: AppTypography.supporting.copyWith(
              color: gold,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small gold "PRO" chip with a lock, shown on locked Focus tools rows.
class ProLockChip extends StatelessWidget {
  const ProLockChip({super.key});

  @override
  Widget build(BuildContext context) {
    final gold = proGold(context);
    return Semantics(
      label: 'Requires Rooko Pro',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x2 + 2,
            vertical: AppSpacing.x1,
          ),
          decoration: BoxDecoration(
            color: proGoldContainer(context),
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                icon: AppIcons.lock,
                size: AppIconSizes.badge,
                color: gold,
              ),
              const SizedBox(width: AppSpacing.x1),
              Text(
                'PRO',
                style: AppTypography.supporting.copyWith(
                  color: gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Focus tools banner shown while Pro is not active.
class ProUnlockBanner extends StatelessWidget {
  const ProUnlockBanner({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: proGoldContainer(context),
      borderRadius: BorderRadius.circular(AppRadii.card + 4),
      child: InkWell(
        key: const ValueKey('focus-tools-pro-banner'),
        borderRadius: BorderRadius.circular(AppRadii.card + 4),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.x4,
            vertical: AppSpacing.x3,
          ),
          child: Row(
            children: [
              Image.asset(
                'assets/brand/paper/eye-states/rook-eyes-victorious-512.png',
                width: 56,
                height: 56,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: AppSpacing.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Unlock all 5 tools', style: AppTypography.cardTitle),
                    const SizedBox(height: 2),
                    Text(
                      'Rooko Pro · see plans',
                      style: AppTypography.supporting.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.x2),
              ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.x4,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: proGold(context),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    'Get Pro',
                    style: AppTypography.supporting.copyWith(
                      color: _isDark(context)
                          ? AppColors.ink
                          : AppColors.textOnDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet shown when a locked Focus tool is tapped.
Future<void> showLockedFocusToolSheet(
  BuildContext context,
  ProFocusTool tool, {
  ProController? pro,
}) async {
  final reduceMotion = MediaQuery.of(context).disableAnimations;
  final openPlans = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    barrierColor: AppColors.scrim,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
    ),
    sheetAnimationStyle: reduceMotion ? AnimationStyle.noAnimation : null,
    builder: (sheetContext) {
      final colors = Theme.of(sheetContext).colorScheme;
      final accent = FocusToolAccentStyle.text(sheetContext, tool.accent);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.x6 - 4,
          0,
          AppSpacing.x6 - 4,
          AppSpacing.x6,
        ),
        child: Column(
          key: ValueKey('locked-tool-sheet-${tool.name}'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const ProLabelChip(),
                const Spacer(),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(sheetContext, false),
                  icon: const AppIcon(
                    icon: AppIcons.close,
                    semanticLabel: 'Close',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.x3),
            Row(
              children: [
                AppIcon(
                  icon: tool.icon,
                  size: AppIconSizes.large,
                  color: accent,
                ),
                const SizedBox(width: AppSpacing.x3),
                Expanded(
                  child: Text(
                    tool.title,
                    style: AppTypography.pageTitle.copyWith(color: accent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.x2),
            Text(
              tool.description,
              style: AppTypography.supporting.copyWith(
                color: colors.onSurfaceVariant,
                fontSize: 15,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpacing.x6),
            FilledButton(
              key: const ValueKey('locked-tool-see-plans'),
              style: _primaryButtonStyle(sheetContext),
              onPressed: () => Navigator.pop(sheetContext, true),
              child: const Text('See Pro plans'),
            ),
            const SizedBox(height: AppSpacing.x3),
            Text(
              'One purchase unlocks all 5 Focus tools.',
              textAlign: TextAlign.center,
              style: AppTypography.supporting.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    },
  );
  if (openPlans == true && context.mounted) {
    await showRookoProPaywall(context, pro: pro);
  }
}

class RookoProPaywallScreen extends StatefulWidget {
  const RookoProPaywallScreen({
    super.key,
    required this.pro,
    this.openPrivacyPolicy = launchPublicPrivacyPolicy,
  });

  final ProController pro;
  final Future<bool> Function(Uri uri) openPrivacyPolicy;

  @override
  State<RookoProPaywallScreen> createState() => _RookoProPaywallScreenState();
}

class _RookoProPaywallScreenState extends State<RookoProPaywallScreen> {
  ProPlanId? _selectedPlanId;
  bool _launching = false;
  bool _restoring = false;
  bool _showedUnlocked = false;
  StreamSubscription<ProPurchaseOutcome>? _outcomes;

  ProController get _pro => widget.pro;

  @override
  void initState() {
    super.initState();
    _pro.addListener(_onProChanged);
    _outcomes = _pro.purchaseOutcomes.listen(_onOutcome);
    unawaited(
      _pro.loaded && _pro.plans.isEmpty ? _pro.reloadCatalog() : _pro.load(),
    );
  }

  @override
  void dispose() {
    _pro.removeListener(_onProChanged);
    _outcomes?.cancel();
    super.dispose();
  }

  void _onProChanged() {
    if (!mounted) return;
    if (_pro.active && !_showedUnlocked) {
      // Swap in place so the route's result can report the unlock to its caller.
      setState(() => _showedUnlocked = true);
      return;
    }
    setState(() {});
  }

  void _onOutcome(ProPurchaseOutcome outcome) {
    if (!mounted) return;
    setState(() => _launching = false);
    final message = switch (outcome) {
      ProPurchaseOutcome.pending =>
        'Purchase pending. Pro unlocks when Google Play confirms it.',
      ProPurchaseOutcome.error => "Purchase didn't finish. Try again.",
      ProPurchaseOutcome.purchased || ProPurchaseOutcome.cancelled => null,
    };
    if (message != null) _showMessage(message);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  ProPlan? _selectedPlan(List<ProPlan> plans) {
    if (plans.isEmpty) return null;
    return plans.firstWhere(
      (plan) => plan.id == _selectedPlanId,
      orElse: () => plans.first,
    );
  }

  Future<void> _continue() async {
    final plan = _selectedPlan(_pro.plans);
    if (plan == null || _launching) return;
    setState(() => _launching = true);
    final opened = await _pro.purchase(plan.id);
    if (!mounted) return;
    if (!opened) {
      setState(() => _launching = false);
      _showMessage("Google Play couldn't open. Try again.");
    }
  }

  Future<void> _restore() async {
    if (_restoring) return;
    setState(() => _restoring = true);
    final active = await _pro.restore();
    if (!mounted) return;
    setState(() => _restoring = false);
    if (!active) _showMessage('No Rooko Pro purchase found on this account.');
  }

  @override
  Widget build(BuildContext context) {
    if (_showedUnlocked) {
      return RookoProUnlockedScreen(
        onOpenFocusTools: () => Navigator.of(context).pop(true),
      );
    }
    final colors = Theme.of(context).colorScheme;
    final plans = _pro.plans;
    final selected = _selectedPlan(plans);
    final saving = proYearlySavingPercent(
      plans.where((plan) => plan.id == ProPlanId.yearly).firstOrNull,
      plans.where((plan) => plan.id == ProPlanId.monthly).firstOrNull,
    );
    final lifetimeSelected = selected?.id == ProPlanId.lifetime;
    final trialLabel = describeProPeriod(
      selected?.freeTrialPeriod,
      trial: true,
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.x2),
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('pro-paywall-close'),
                    tooltip: 'Close',
                    onPressed: () => Navigator.maybePop(context),
                    icon: const AppIcon(
                      icon: AppIcons.close,
                      semanticLabel: 'Close',
                    ),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const ValueKey('pro-paywall-restore'),
                        onPressed: _restoring ? null : _restore,
                        style: TextButton.styleFrom(
                          foregroundColor: colors.onSurfaceVariant,
                        ),
                        child: Text(
                          _restoring ? 'Checking…' : 'Restore purchase',
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.x6 - 4,
                  0,
                  AppSpacing.x6 - 4,
                  AppSpacing.x4,
                ),
                children: [
                  Center(
                    child: Image.asset(
                      'assets/brand/paper/eye-states/rook-eyes-victorious-512.png',
                      width: 112,
                      height: 112,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const Center(child: ProLabelChip()),
                  const SizedBox(height: AppSpacing.x3),
                  Text(
                    'Unlock Focus tools',
                    textAlign: TextAlign.center,
                    style: AppTypography.pageTitle.copyWith(fontSize: 28),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    'Open what you came for. Pause Reels and Shorts on your schedule.',
                    textAlign: TextAlign.center,
                    style: AppTypography.supporting.copyWith(
                      color: colors.onSurfaceVariant,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x4),
                  _ToolList(),
                  const SizedBox(height: AppSpacing.x4),
                  if (!_pro.loaded || (_pro.loading && plans.isEmpty))
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.x4),
                      child: Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: 'Loading plans',
                        ),
                      ),
                    )
                  else if (plans.isEmpty)
                    _PlansUnavailable(onRetry: _pro.reloadCatalog)
                  else
                    Semantics(
                      container: true,
                      label: 'Choose a plan',
                      child: Column(
                        children: [
                          for (final plan in plans) ...[
                            _PlanCard(
                              plan: plan,
                              selected: plan.id == selected?.id,
                              badge:
                                  plan.id == ProPlanId.yearly && saving != null
                                  ? 'SAVE $saving%'
                                  : null,
                              onTap: () =>
                                  setState(() => _selectedPlanId = plan.id),
                            ),
                            const SizedBox(height: AppSpacing.x2),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.x6 - 4,
                AppSpacing.x2,
                AppSpacing.x6 - 4,
                AppSpacing.x3,
              ),
              child: Column(
                children: [
                  FilledButton(
                    key: const ValueKey('pro-paywall-continue'),
                    style: _primaryButtonStyle(context),
                    onPressed: selected == null || _launching
                        ? null
                        : _continue,
                    child: Text(
                      _launching
                          ? 'Opening Google Play…'
                          : trialLabel != null
                          ? 'Start free trial'
                          : lifetimeSelected
                          ? 'Unlock for ${selected!.price}'
                          : 'Continue',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    lifetimeSelected
                        ? 'One-time purchase through Google Play. '
                              'Tracking, Progress, and Rook stay free.'
                        : 'Renews automatically. Cancel anytime in Google Play. '
                              'Tracking, Progress, and Rook stay free.',
                    textAlign: TextAlign.center,
                    style: AppTypography.supporting.copyWith(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        widget.openPrivacyPolicy(publicPrivacyPolicyUri),
                    style: TextButton.styleFrom(
                      foregroundColor: colors.onSurfaceVariant,
                      textStyle: AppTypography.supporting.copyWith(
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    child: const Text('Privacy Policy'),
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

class _ToolList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.x4,
        vertical: AppSpacing.x1 + 2,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.card + 4),
      ),
      child: Column(
        children: [
          for (final tool in ProFocusTool.values)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 46),
              child: Row(
                children: [
                  AppIcon(
                    icon: tool.icon,
                    size: AppIconSizes.standard,
                    color: FocusToolAccentStyle.text(context, tool.accent),
                  ),
                  const SizedBox(width: AppSpacing.x3 + 2),
                  Expanded(
                    child: Text(
                      tool.title,
                      style: AppTypography.cardTitle.copyWith(fontSize: 15),
                    ),
                  ),
                  Text(
                    tool.appLabel,
                    style: AppTypography.supporting.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PlansUnavailable extends StatelessWidget {
  const _PlansUnavailable({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('pro-plans-unavailable'),
      padding: const EdgeInsets.all(AppSpacing.x4),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.card + 2),
      ),
      child: Column(
        children: [
          Text(
            "Plans aren't available right now.",
            textAlign: TextAlign.center,
            style: AppTypography.cardTitle.copyWith(fontSize: 15),
          ),
          const SizedBox(height: AppSpacing.x1),
          Text(
            'Check your connection and Google Play, then try again.',
            textAlign: TextAlign.center,
            style: AppTypography.supporting.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final ProPlan plan;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = _isDark(context);
    final name = switch (plan.id) {
      ProPlanId.yearly => 'Yearly',
      ProPlanId.monthly => 'Monthly',
      ProPlanId.lifetime => 'Lifetime',
    };
    final period = describeProPeriod(plan.billingPeriod);
    final trial = describeProPeriod(plan.freeTrialPeriod, trial: true);
    final detail = period == null
        ? 'Pay once. Keep all five tools.'
        : trial != null
        ? '$trial, then billed every $period'
        : 'Billed every $period';
    final ring = selected
        ? colors.onSurface
        : (dark ? AppColors.outlineDark : AppColors.outlineLight);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label:
          '$name, ${plan.price}${period == null ? ' once' : ' per $period'}'
          '${badge == null ? '' : ', $badge'}',
      child: ExcludeSemantics(
        child: Material(
          color: selected && dark
              ? AppColors.accentDark
              : colors.surfaceContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card + 2),
            side: BorderSide(
              color: selected ? colors.onSurface : Colors.transparent,
              width: 2,
            ),
          ),
          child: InkWell(
            key: ValueKey('pro-plan-${plan.id.name}'),
            borderRadius: BorderRadius.circular(AppRadii.card + 2),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.x4,
                  vertical: AppSpacing.x2 + 2,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: ring, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: selected
                          ? Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.onSurface,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: AppSpacing.x3 + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: AppSpacing.x2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(name, style: AppTypography.cardTitle),
                              if (badge != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.x2,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: proGold(context),
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                  child: Text(
                                    badge!,
                                    style: AppTypography.supporting.copyWith(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: dark
                                          ? AppColors.ink
                                          : AppColors.textOnDark,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            detail,
                            style: AppTypography.supporting.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.x2),
                    Text(plan.price, style: AppTypography.cardTitle),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RookoProUnlockedScreen extends StatelessWidget {
  const RookoProUnlockedScreen({super.key, this.onOpenFocusTools});

  /// Called by Open Focus tools; defaults to closing this page.
  final VoidCallback? onOpenFocusTools;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.x6 - 4,
            AppSpacing.x8,
            AppSpacing.x6 - 4,
            AppSpacing.x4,
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    Center(
                      child: Image.asset(
                        'assets/brand/paper/eye-states/rook-eyes-victorious-512.png',
                        width: 180,
                        height: 180,
                        excludeFromSemantics: true,
                      ),
                    ),
                    const Center(child: ProLabelChip()),
                    const SizedBox(height: AppSpacing.x3),
                    Text(
                      'Focus tools unlocked',
                      textAlign: TextAlign.center,
                      style: AppTypography.pageTitle.copyWith(fontSize: 28),
                    ),
                    const SizedBox(height: AppSpacing.x2),
                    Text(
                      'All five are ready. Set up the one you need first.',
                      textAlign: TextAlign.center,
                      style: AppTypography.supporting.copyWith(
                        color: colors.onSurfaceVariant,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.x6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.x4,
                        vertical: AppSpacing.x1 + 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        borderRadius: BorderRadius.circular(AppRadii.card + 4),
                      ),
                      child: Column(
                        children: [
                          for (final tool in ProFocusTool.values)
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Row(
                                children: [
                                  AppIcon(
                                    icon: AppIcons.success,
                                    size: AppIconSizes.small,
                                    color: FocusToolAccentStyle.text(
                                      context,
                                      tool.accent,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.x3),
                                  Text(
                                    tool.title,
                                    style: AppTypography.cardTitle.copyWith(
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                key: const ValueKey('pro-unlocked-open'),
                style: _primaryButtonStyle(context),
                onPressed:
                    onOpenFocusTools ?? () => Navigator.maybePop(context),
                child: const Text('Open Focus tools'),
              ),
              const SizedBox(height: AppSpacing.x2),
              Text(
                'Manage purchases in Google Play.',
                style: AppTypography.supporting.copyWith(
                  color: colors.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

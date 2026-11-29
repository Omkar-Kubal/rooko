import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';

enum FocusToolAccent { instagram, youtube, combined }

abstract final class FocusToolAccentStyle {
  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color text(BuildContext context, FocusToolAccent accent) {
    final dark = _isDark(context);
    return switch (accent) {
      FocusToolAccent.instagram =>
        dark ? AppColors.instagramPinkDark : AppColors.instagramPinkLight,
      FocusToolAccent.youtube =>
        dark ? AppColors.youtubeRedDark : AppColors.youtubeRedLight,
      FocusToolAccent.combined =>
        dark ? AppColors.focusCombinedDark : AppColors.focusCombinedLight,
    };
  }

  static List<Color> ruleColors(BuildContext context, FocusToolAccent accent) {
    final dark = _isDark(context);
    return switch (accent) {
      FocusToolAccent.instagram =>
        dark
            ? const [
                AppColors.instagramPurpleDark,
                AppColors.instagramPinkDark,
                AppColors.instagramOrangeDark,
              ]
            : const [
                AppColors.instagramPurpleLight,
                AppColors.instagramPinkLight,
                AppColors.instagramOrangeLight,
              ],
      FocusToolAccent.youtube => [text(context, accent), text(context, accent)],
      FocusToolAccent.combined => [
        text(context, FocusToolAccent.instagram),
        text(context, FocusToolAccent.youtube),
      ],
    };
  }

  static ButtonStyle primaryButton(
    BuildContext context,
    FocusToolAccent accent,
  ) => FilledButton.styleFrom(
    backgroundColor: text(context, accent),
    foregroundColor: onAccent(context),
  );

  static Color onAccent(BuildContext context) =>
      _isDark(context) ? AppColors.ink : AppColors.textOnDark;
}

class FocusToolAccentRule extends StatelessWidget {
  const FocusToolAccentRule({super.key, required this.accent});

  final FocusToolAccent accent;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 40,
      height: AppSpacing.x1,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.pill),
        gradient: LinearGradient(
          colors: FocusToolAccentStyle.ruleColors(context, accent),
        ),
      ),
    ),
  );
}

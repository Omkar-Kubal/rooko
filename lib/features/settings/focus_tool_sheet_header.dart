import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/app_typography.dart';
import 'focus_tool_accent.dart';

class FocusToolSheetHeader extends StatelessWidget {
  const FocusToolSheetHeader({
    super.key,
    required this.title,
    required this.accent,
  });

  final String title;
  final FocusToolAccent accent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.x4,
      AppSpacing.x1,
      AppSpacing.x2,
      AppSpacing.x1,
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.sectionTitle.copyWith(
                  color: FocusToolAccentStyle.text(context, accent),
                ),
              ),
              const SizedBox(height: AppSpacing.x1),
              FocusToolAccentRule(accent: accent),
            ],
          ),
        ),
        IconButton(
          key: const ValueKey('focus-tool-sheet-close'),
          tooltip: 'Close $title',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const AppIcon(icon: AppIcons.close, semanticLabel: 'Close'),
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';

enum AppStatusTone {
  neutral,
  info,
  success,
  warning,
  error,
}

/// Compact pill badge used to display status or category labels.
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    required this.label,
    this.tone = AppStatusTone.neutral,
    this.icon,
    super.key,
  });

  final String label;
  final AppStatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final foreground = switch (tone) {
      AppStatusTone.neutral => colorScheme.onSurfaceVariant,
      AppStatusTone.info => AppColors.info,
      AppStatusTone.success => AppColors.success,
      AppStatusTone.warning => AppColors.warning,
      AppStatusTone.error => AppColors.error,
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: foreground.withAlpha(26),
        borderRadius: AppRadius.fullBorder,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 14, color: foreground),
              const SizedBox(width: AppSpacing.xs),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

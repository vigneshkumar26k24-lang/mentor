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

/// High-contrast accessible status pill pairing clear text with an icon so
/// meaning is never conveyed by color alone.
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final foreground = switch (tone) {
      AppStatusTone.neutral => theme.colorScheme.onSurfaceVariant,
      AppStatusTone.info => isDark ? AppColors.infoDark : AppColors.info,
      AppStatusTone.success =>
        isDark ? AppColors.successDark : AppColors.success,
      AppStatusTone.warning =>
        isDark ? AppColors.warningDark : AppColors.warning,
      AppStatusTone.error => isDark ? AppColors.errorDark : AppColors.error,
    };

    final resolvedIcon = icon ??
        switch (tone) {
          AppStatusTone.neutral => null,
          AppStatusTone.info => Icons.schedule_rounded,
          AppStatusTone.success => Icons.check_circle_rounded,
          AppStatusTone.warning => Icons.hourglass_top_rounded,
          AppStatusTone.error => Icons.cancel_rounded,
        };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: foreground.withAlpha(isDark ? 42 : 24),
        borderRadius: AppRadius.fullBorder,
        border: Border.all(
          color: foreground.withAlpha(isDark ? 120 : 80),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (resolvedIcon != null) ...<Widget>[
              Icon(resolvedIcon, size: 16, color: foreground),
              const SizedBox(width: AppSpacing.xs),
            ],
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

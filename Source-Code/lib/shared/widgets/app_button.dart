import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';

enum AppButtonVariant {
  primary,
  tonal,
  outlined,
  text,
}

/// Senior-friendly Material 3 button with large 56dp+ touch targets,
/// clear icons, readable labels, loading state, and optional full-width layout.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
    this.isLarge = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool isExpanded;
  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final minHeight = isLarge
        ? AppTouchTargets.largeButtonHeight
        : AppTouchTargets.buttonHeight;
    final iconSize = isLarge ? 24.0 : 22.0;

    final content = Row(
      mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (isLoading)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          )
        else if (icon != null)
          Icon(icon, size: iconSize),
        if (isLoading || icon != null) const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
      ],
    );

    final sizeOverride = ButtonStyle(
      minimumSize: WidgetStateProperty.all(
        Size(AppTouchTargets.minInteractive, minHeight),
      ),
    );

    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
          onPressed: effectiveOnPressed,
          style: sizeOverride,
          child: content,
        ),
      AppButtonVariant.tonal => FilledButton.tonal(
          onPressed: effectiveOnPressed,
          style: sizeOverride,
          child: content,
        ),
      AppButtonVariant.outlined => OutlinedButton(
          onPressed: effectiveOnPressed,
          style: sizeOverride,
          child: content,
        ),
      AppButtonVariant.text => TextButton(
          onPressed: effectiveOnPressed,
          style: sizeOverride,
          child: content,
        ),
    };

    if (isExpanded) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}

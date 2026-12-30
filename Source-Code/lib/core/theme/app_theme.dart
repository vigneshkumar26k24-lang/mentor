import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/theme/app_text_theme.dart';

/// Material 3 accessible theme factory for Mentorio (light and dark modes).
///
/// Uses high-contrast surfaces, larger readable typography, visible borders,
/// and 56dp+ button touch targets for comfortable, senior-friendly use.
abstract final class AppTheme {
  static ThemeData get light => _buildTheme(Brightness.light);

  static ThemeData get dark => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final primaryText =
        isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final background =
        isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final surfaceVariant =
        isDark ? AppColors.darkSurfaceVariant : AppColors.lightSurfaceVariant;
    final outline = isDark ? AppColors.darkOutline : AppColors.lightOutline;
    final primary = isDark ? AppColors.primaryLight : AppColors.primary;
    final secondary = isDark ? AppColors.secondaryLight : AppColors.secondary;
    final error = isDark ? AppColors.errorDark : AppColors.error;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      primary: primary,
      onPrimary: isDark ? AppColors.darkBackground : Colors.white,
      primaryContainer: isDark
          ? AppColors.primaryDark
          : AppColors.primaryContainerLight,
      onPrimaryContainer:
          isDark ? AppColors.darkTextPrimary : AppColors.primaryDark,
      secondary: secondary,
      onSecondary: isDark ? AppColors.darkBackground : Colors.white,
      secondaryContainer: isDark
          ? AppColors.darkSurfaceVariant
          : AppColors.secondaryContainerLight,
      tertiary: isDark ? AppColors.warningDark : AppColors.tertiary,
      error: error,
      onError: isDark ? AppColors.darkBackground : Colors.white,
      surface: surface,
      onSurface: primaryText,
      onSurfaceVariant: secondaryText,
      outline: outline,
    );

    final textTheme = AppTextTheme.build(primaryText, secondaryText);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      iconTheme: IconThemeData(
        size: AppTouchTargets.iconSize,
        color: primaryText,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: primaryText,
        elevation: 0,
        scrolledUnderElevation: 1,
        toolbarHeight: 68,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
        iconTheme: IconThemeData(
          size: AppTouchTargets.iconSize,
          color: primaryText,
        ),
        shape: Border(
          bottom: BorderSide(color: outline, width: 1.5),
        ),
      ),
      cardTheme: CardTheme(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgBorder,
          side: BorderSide(color: outline, width: 1.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: textTheme.bodyMedium,
        labelStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdBorder,
          borderSide: BorderSide(color: outline, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBorder,
          borderSide: BorderSide(color: outline, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBorder,
          borderSide: BorderSide(color: primary, width: 2.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBorder,
          borderSide: BorderSide(color: error, width: 2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdBorder,
          borderSide: BorderSide(color: error, width: 2.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(
            AppTouchTargets.minInteractive,
            AppTouchTargets.buttonHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.mdBorder,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            AppTouchTargets.minInteractive,
            AppTouchTargets.buttonHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          side: BorderSide(color: primary, width: 1.8),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.mdBorder,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(
            AppTouchTargets.minInteractive,
            AppTouchTargets.minInteractive,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStateProperty.all(
            const Size(0, AppTouchTargets.buttonHeight),
          ),
          textStyle: WidgetStateProperty.all(textTheme.labelMedium),
          side: WidgetStateProperty.all(
            BorderSide(color: outline, width: 1.5),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(
            AppTouchTargets.minInteractive,
            AppTouchTargets.minInteractive,
          ),
          iconSize: AppTouchTargets.iconSize,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        height: AppTouchTargets.navBarHeight,
        indicatorColor: colorScheme.primary.withAlpha(36),
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: AppTouchTargets.iconSize,
            color: isSelected ? colorScheme.primary : secondaryText,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? colorScheme.primary : secondaryText,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        minWidth: 88,
        minExtendedWidth: 248,
        indicatorColor: colorScheme.primary.withAlpha(36),
        selectedIconTheme: IconThemeData(
          color: colorScheme.primary,
          size: AppTouchTargets.iconSize,
        ),
        unselectedIconTheme: IconThemeData(
          color: secondaryText,
          size: AppTouchTargets.iconSize,
        ),
        selectedLabelTextStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.primary,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: secondaryText,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: outline,
        thickness: 1.5,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.fullBorder,
        ),
        side: BorderSide(color: outline, width: 1.2),
        labelStyle: textTheme.labelMedium?.copyWith(color: primaryText),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.mdBorder,
        ),
        backgroundColor: isDark ? surfaceVariant : AppColors.lightTextPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
      ),
    );
  }
}

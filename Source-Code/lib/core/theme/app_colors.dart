import 'package:flutter/material.dart';

/// High-contrast, WCAG AA/AAA-friendly color tokens for Mentorio.
///
/// Light text/accent values are chosen to maintain strong contrast against
/// white surfaces (and vice versa in dark mode) for effortless readability.
abstract final class AppColors {
  // Brand core (accessible Indigo + calm Teal).
  static const Color primary = Color(0xFF3730A3); // Indigo 800 (~9.5:1 on white)
  static const Color primaryContainerLight = Color(0xFFE0E7FF); // Indigo 100
  static const Color primaryLight = Color(0xFFA5B4FC); // Indigo 300 (dark mode)
  static const Color primaryDark = Color(0xFF1E1B4B); // Indigo 950

  static const Color secondary = Color(0xFF0F766E); // Teal 700 (~5.4:1 on white)
  static const Color secondaryContainerLight = Color(0xFFCCFBF1); // Teal 100
  static const Color secondaryLight = Color(0xFF5EEAD4); // Teal 300 (dark mode)
  static const Color tertiary = Color(0xFFB45309); // Amber 700 (~5.0:1 on white)

  // Semantic feedback (AA+ contrast on white).
  static const Color success = Color(0xFF047857); // Emerald 700 (~5.5:1)
  static const Color warning = Color(0xFFB45309); // Amber 700 (~5.0:1)
  static const Color error = Color(0xFFB91C1C); // Red 700 (~6.5:1)
  static const Color info = Color(0xFF1D4ED8); // Blue 700 (~6.7:1)

  // Accessible dark-mode semantic accents.
  static const Color successDark = Color(0xFF6EE7B7);
  static const Color warningDark = Color(0xFFFCD34D);
  static const Color errorDark = Color(0xFFFCA5A5);
  static const Color infoDark = Color(0xFF93C5FD);

  // Neutral light surfaces (soft off-white background reduces screen glare).
  static const Color lightBackground = Color(0xFFF6F8FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEEF2F6);
  static const Color lightOutline = Color(0xFFCBD5E1); // Clear visible borders
  static const Color lightTextPrimary = Color(0xFF0F172A); // ~17:1 contrast
  static const Color lightTextSecondary = Color(0xFF334155); // ~10:1 contrast

  // Neutral dark surfaces.
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF141D2E);
  static const Color darkSurfaceVariant = Color(0xFF1E293B);
  static const Color darkOutline = Color(0xFF475569);
  static const Color darkTextPrimary = Color(0xFFF8FAFC); // ~16:1 contrast
  static const Color darkTextSecondary = Color(0xFFCBD5E1); // ~10.5:1 contrast
}

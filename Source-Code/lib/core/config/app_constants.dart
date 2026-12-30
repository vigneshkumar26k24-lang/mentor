/// Shared application-wide constants.
abstract final class AppConstants {
  static const String appName = 'Mentorio';
  static const String appTagline = 'Grow faster with guided mentorship';
  static const String appVersion = '1.0.0';

  // Responsive layout breakpoints (logical pixels).
  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 1024;
  static const double maxContentWidth = 1200;

  // Pagination & timing defaults.
  static const int defaultPageSize = 20;
  static const Duration animationDuration = Duration(milliseconds: 220);
  static const Duration simulatedLatency = Duration(milliseconds: 180);

  // Local storage keys.
  static const String themeModeKey = 'mentorio_theme_mode';
  static const String textScaleKey = 'mentorio_text_scale';
  static const String userRoleKey = 'mentorio_user_role';
  static const String onboardingCompleteKey = 'mentorio_onboarding_complete';
}

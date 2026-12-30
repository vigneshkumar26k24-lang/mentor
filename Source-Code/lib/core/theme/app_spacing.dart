import 'package:flutter/material.dart';

/// Consistent spacing, border radius, and senior-friendly touch target tokens.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double xxl = 36;
  static const double xxxl = 48;

  static const EdgeInsets pagePaddingMobile = EdgeInsets.all(lg);
  static const EdgeInsets pagePaddingDesktop = EdgeInsets.symmetric(
    horizontal: xl,
    vertical: xl,
  );
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);
}

/// Accessible touch target and icon sizing constants (exceeds WCAG 48dp min).
abstract final class AppTouchTargets {
  static const double minInteractive = 48;
  static const double buttonHeight = 56;
  static const double largeButtonHeight = 62;
  static const double navBarHeight = 76;
  static const double iconSize = 26;
  static const double largeIconSize = 30;
}

abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
  static const double full = 999;

  static const BorderRadius smBorder = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdBorder = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgBorder = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlBorder = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius fullBorder = BorderRadius.all(
    Radius.circular(full),
  );
}

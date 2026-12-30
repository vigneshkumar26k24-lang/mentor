import 'package:flutter/material.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';

/// Centers page content within a readable maximum width on Web / large tablets
/// while applying adaptive horizontal padding.
class ResponsiveContentContainer extends StatelessWidget {
  const ResponsiveContentContainer({
    required this.child,
    this.maxWidth = AppConstants.maxContentWidth,
    this.padding,
    super.key,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final effectivePadding = padding ??
        (isMobile
            ? AppSpacing.pagePaddingMobile
            : AppSpacing.pagePaddingDesktop);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: effectivePadding,
          child: child,
        ),
      ),
    );
  }
}

/// Renders distinct layouts for mobile, tablet, and desktop breakpoints.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    required this.mobile,
    this.tablet,
    this.desktop,
    super.key,
  });

  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;

  @override
  Widget build(BuildContext context) {
    return switch (Responsive.of(context)) {
      DeviceScreenType.desktop => desktop ?? tablet ?? mobile,
      DeviceScreenType.tablet => tablet ?? mobile,
      DeviceScreenType.mobile => mobile,
    };
  }
}

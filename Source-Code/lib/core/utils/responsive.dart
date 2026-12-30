import 'package:flutter/widgets.dart';
import 'package:mentorio/core/config/app_constants.dart';

/// Device viewport classifications for adaptive Android and Web layouts.
enum DeviceScreenType {
  mobile,
  tablet,
  desktop,
}

abstract final class Responsive {
  static DeviceScreenType screenTypeForWidth(double width) {
    if (width >= AppConstants.tabletBreakpoint) {
      return DeviceScreenType.desktop;
    }
    if (width >= AppConstants.mobileBreakpoint) {
      return DeviceScreenType.tablet;
    }
    return DeviceScreenType.mobile;
  }

  static DeviceScreenType of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return screenTypeForWidth(width);
  }

  static bool isMobile(BuildContext context) =>
      of(context) == DeviceScreenType.mobile;

  static bool isTablet(BuildContext context) =>
      of(context) == DeviceScreenType.tablet;

  static bool isDesktop(BuildContext context) =>
      of(context) == DeviceScreenType.desktop;
}

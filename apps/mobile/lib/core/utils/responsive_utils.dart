import 'package:flutter/material.dart';

enum DeviceType { phone, tablet, wallPanel }

class ResponsiveUtils {
  ResponsiveUtils._();

  static const double tabletBreakpoint    = 600;
  static const double wallPanelBreakpoint = 1200;

  static const double minTouchTarget = 48.0;

  static DeviceType deviceTypeOf(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= wallPanelBreakpoint) return DeviceType.wallPanel;
    if (width >= tabletBreakpoint) return DeviceType.tablet;
    return DeviceType.phone;
  }

  static bool isTabletOrLarger(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletBreakpoint;

  static bool isWallPanel(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= wallPanelBreakpoint;

  static double _scaleFactor(BuildContext context) {
    switch (deviceTypeOf(context)) {
      case DeviceType.wallPanel: return 1.35;
      case DeviceType.tablet:    return 1.15;
      case DeviceType.phone:     return 1.0;
    }
  }

  static double scale(BuildContext context, double base, {double max = 1.6}) {
    final factor = _scaleFactor(context).clamp(1.0, max);
    return base * factor;
  }

  static int gridColumns(BuildContext context, {int phoneColumns = 2}) {
    switch (deviceTypeOf(context)) {
      case DeviceType.wallPanel: return phoneColumns + 3;
      case DeviceType.tablet:    return phoneColumns + 1;
      case DeviceType.phone:     return phoneColumns;
    }
  }

  static EdgeInsets contentPadding(BuildContext context) {
    switch (deviceTypeOf(context)) {
      case DeviceType.wallPanel:
        return const EdgeInsets.symmetric(horizontal: 48, vertical: 20);
      case DeviceType.tablet:
        return const EdgeInsets.symmetric(horizontal: 32, vertical: 16);
      case DeviceType.phone:
        return const EdgeInsets.symmetric(horizontal: 20, vertical: 16);
    }
  }

  static double horizontalPadding(BuildContext context) {
    switch (deviceTypeOf(context)) {
      case DeviceType.wallPanel: return 48;
      case DeviceType.tablet:    return 32;
      case DeviceType.phone:     return 20;
    }
  }

  static double maxContentWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return isWallPanel(context) ? 1000 : width;
  }

  static Widget constrainWidth(BuildContext context, Widget child) {
    if (!isWallPanel(context)) return child;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth(context)),
        child: child,
      ),
    );
  }

  static double touchTargetSize(BuildContext context, double base) {
    final scaled = scale(context, base);
    return scaled < minTouchTarget ? minTouchTarget : scaled;
  }
}

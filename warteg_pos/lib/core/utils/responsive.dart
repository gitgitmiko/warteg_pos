import 'package:flutter/material.dart';

/// Breakpoint adaptif mengikuti Material 3:
/// - phone: < 600dp
/// - tablet: 600–899dp
/// - expanded: >= 900dp (tablet landscape / layar lebar)
enum ScreenLayout { phone, tablet, expanded }

class Responsive {
  Responsive._();

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;
  static double height(BuildContext context) => MediaQuery.sizeOf(context).height;

  static ScreenLayout layout(BuildContext context) {
    final w = width(context);
    if (w >= 900) return ScreenLayout.expanded;
    if (w >= 600) return ScreenLayout.tablet;
    return ScreenLayout.phone;
  }

  static bool isPhone(BuildContext context) => layout(context) == ScreenLayout.phone;
  static bool isTablet(BuildContext context) => layout(context) == ScreenLayout.tablet;
  static bool isExpanded(BuildContext context) => layout(context) == ScreenLayout.expanded;
  static bool isWide(BuildContext context) => !isPhone(context);

  static double pagePadding(BuildContext context) {
    return switch (layout(context)) {
      ScreenLayout.phone => 16,
      ScreenLayout.tablet => 20,
      ScreenLayout.expanded => 24,
    };
  }

  static double contentMaxWidth(BuildContext context) {
    return switch (layout(context)) {
      ScreenLayout.phone => double.infinity,
      ScreenLayout.tablet => 760,
      ScreenLayout.expanded => 1200,
    };
  }

  static double formMaxWidth(BuildContext context) {
    return switch (layout(context)) {
      ScreenLayout.phone => 480,
      ScreenLayout.tablet => 560,
      ScreenLayout.expanded => 640,
    };
  }

  static double productTileExtent(BuildContext context) {
    final w = width(context);
    if (w >= 1200) return 200;
    if (w >= 900) return 180;
    if (w >= 600) return 165;
    return 150;
  }

  static double cartPaneWidth(BuildContext context) {
    final w = width(context);
    if (w >= 1200) return 380;
    if (w >= 900) return 340;
    return 300;
  }

  static double categoryPaneWidth(BuildContext context) {
    return isExpanded(context) ? 200 : 0;
  }

  static int statCardColumns(BuildContext context) {
    return switch (layout(context)) {
      ScreenLayout.phone => 1,
      ScreenLayout.tablet => 2,
      ScreenLayout.expanded => 3,
    };
  }

  /// Tinggi keypad PIN proporsional terhadap layar, tetap muat tanpa scroll.
  static double pinKeypadHeight(BuildContext context) {
    final h = height(context);
    final ratio = switch (layout(context)) {
      ScreenLayout.phone => 0.40,
      ScreenLayout.tablet => 0.36,
      ScreenLayout.expanded => 0.32,
    };
    return (h * ratio).clamp(220.0, 360.0);
  }

  static double pinKeyHeight(BuildContext context, double keypadHeight) {
    return ((keypadHeight - 32) / 4).clamp(48.0, 80.0);
  }
}

extension ResponsiveContext on BuildContext {
  ScreenLayout get screenLayout => Responsive.layout(this);
  bool get isPhoneLayout => Responsive.isPhone(this);
  bool get isTabletLayout => Responsive.isTablet(this);
  bool get isExpandedLayout => Responsive.isExpanded(this);
  bool get isWideLayout => Responsive.isWide(this);
  double get pagePadding => Responsive.pagePadding(this);
}

/// Membatasi skala font sistem agar layout tidak pecah di HP dengan font besar.
class ResponsiveText extends StatelessWidget {
  const ResponsiveText({
    super.key,
    required this.child,
    this.maxScale = 1.15,
    this.minScale = 0.9,
  });

  final Widget child;
  final double maxScale;
  final double minScale;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      minScaleFactor: minScale,
      maxScaleFactor: maxScale,
      child: child,
    );
  }
}

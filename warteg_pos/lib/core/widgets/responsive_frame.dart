import 'package:flutter/material.dart';

import '../utils/responsive.dart';

/// Membungkus konten agar rapi di layar lebar (tablet/desktop) dengan lebar maksimum.
class ResponsiveFrame extends StatelessWidget {
  const ResponsiveFrame({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final mw = maxWidth ?? Responsive.contentMaxWidth(context);
    final pad = padding ?? EdgeInsets.all(context.pagePadding);
    final screenW = MediaQuery.sizeOf(context).width;

    Widget content = child;
    if (mw.isFinite && screenW > mw) {
      content = Align(
        alignment: alignment,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: mw),
          child: child,
        ),
      );
    }

    return Padding(padding: pad, child: content);
  }
}

/// Form/login terpusat dengan lebar maksimum yang menyesuaikan perangkat.
class ResponsiveFormFrame extends StatelessWidget {
  const ResponsiveFormFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ResponsiveText(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: Responsive.formMaxWidth(context)),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

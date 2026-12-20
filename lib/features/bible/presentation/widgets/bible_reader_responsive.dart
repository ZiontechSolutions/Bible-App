import 'package:flutter/material.dart';

class BibleReaderResponsive extends StatelessWidget {
  const BibleReaderResponsive({super.key, required this.child});

  final Widget child;

  static const double tabletBreakpoint = 600;
  static const double wideBreakpoint = 900;

  static bool isTablet(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= tabletBreakpoint;
  }

  static bool isWide(BuildContext context) {
    return MediaQuery.sizeOf(context).width >= wideBreakpoint;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    if (width < tabletBreakpoint) {
      return child;
    }

    final contentWidth = width >= wideBreakpoint ? 820.0 : 680.0;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: contentWidth),
        child: child,
      ),
    );
  }
}

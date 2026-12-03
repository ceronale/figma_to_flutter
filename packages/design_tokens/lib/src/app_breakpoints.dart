import 'package:flutter/material.dart';

/// Material-aligned window sizes (Flutter adaptive best practices).
abstract final class AppBreakpoints {
  static const compact = 600.0;
  static const medium = 1200.0;
  static const contentMax = 1600.0;

  static bool isCompact(double width) => width < compact;
  static bool isMedium(double width) => width >= compact && width < medium;
  static bool isExpanded(double width) => width >= medium;

  static bool ofCompact(BuildContext context) =>
      isCompact(MediaQuery.sizeOf(context).width);

  static bool ofExpanded(BuildContext context) =>
      isExpanded(MediaQuery.sizeOf(context).width);
}

abstract final class AppMotion {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 220);
  static const overlay = Duration(milliseconds: 200);

  static Curve get enter => Curves.easeOutCubic;
  static Curve get exit => Curves.easeIn;

  static bool reduce(BuildContext context) {
    final mq = MediaQuery.maybeOf(context);
    return mq?.disableAnimations ?? false;
  }
}

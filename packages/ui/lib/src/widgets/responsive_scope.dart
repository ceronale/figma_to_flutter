import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Caps content width on ultrawide and provides horizontal padding.
class ContentMaxWidth extends StatelessWidget {
  const ContentMaxWidth({super.key, required this.child, this.maxWidth});

  final Widget child;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth ?? AppBreakpoints.contentMax),
        child: child,
      ),
    );
  }
}

/// Horizontal scroll wrapper for dense tables under ~1100px.
class ScrollableTableHost extends StatelessWidget {
  const ScrollableTableHost({
    super.key,
    required this.child,
    this.minWidth = 1100,
  });

  final Widget child;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= minWidth) return child;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: minWidth, child: child),
        );
      },
    );
  }
}

/// Fade/slide body swap for shell page changes.
class PageFadeBody extends StatelessWidget {
  const PageFadeBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduce(context);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : AppMotion.normal,
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.exit,
      transitionBuilder: (child, anim) {
        if (reduce) return child;
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.02, 0),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Overlay enter animation (modal / drawer).
class OverlayMotion extends StatelessWidget {
  const OverlayMotion({
    super.key,
    required this.child,
    this.slideFromRight = false,
  });

  final Widget child;
  final bool slideFromRight;

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduce(context);
    if (reduce) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.overlay,
      curve: AppMotion.enter,
      builder: (context, t, child) {
        final dx = slideFromRight ? (1 - t) * 24 : 0.0;
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(dx, 0), child: child),
        );
      },
      child: child,
    );
  }
}

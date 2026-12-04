import 'dart:math' as math;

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

/// Horizontal scroll host for dense tables. Shows a visible scrollbar when
/// the viewport is narrower than [minWidth].
class ScrollableTableHost extends StatefulWidget {
  const ScrollableTableHost({
    super.key,
    required this.child,
    this.minWidth = 1100,
  });

  final Widget child;
  final double minWidth;

  @override
  State<ScrollableTableHost> createState() => _ScrollableTableHostState();
}

class _ScrollableTableHostState extends State<ScrollableTableHost> {
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth.isFinite ? c.maxWidth : widget.minWidth;
        final tableWidth = math.max(width, widget.minWidth);
        final needsScroll = tableWidth > width + 0.5;

        final table = SizedBox(
          width: tableWidth,
          child: widget.child,
        );

        if (!needsScroll) return table;

        return Scrollbar(
          controller: _controller,
          thumbVisibility: true,
          trackVisibility: true,
          interactive: true,
          notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
          child: SingleChildScrollView(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            primary: false,
            child: table,
          ),
        );
      },
    );
  }
}

/// Page title + trailing actions. Stacks/wraps under ~720px.
class CrmPageToolbar extends StatelessWidget {
  const CrmPageToolbar({
    super.key,
    required this.title,
    this.actions = const [],
    this.search,
  });

  final String title;
  final List<Widget> actions;

  /// Optional search; full-width when stacked.
  final Widget? search;

  static const double _stackBelow = 720;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return LayoutBuilder(
      builder: (context, c) {
        final stacked = c.maxWidth < _stackBelow;
        final titleW = Text(title, style: titleStyle);
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              titleW,
              if (actions.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: actions,
                ),
              ],
              if (search != null) ...[
                const SizedBox(height: AppSpacing.sm),
                search!,
              ],
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: titleW),
            for (final a in actions) ...[
              const SizedBox(width: AppSpacing.sm),
              a,
            ],
            if (search != null) ...[
              const SizedBox(width: AppSpacing.sm),
              search!,
            ],
          ],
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

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

/// Gutter so the modal scrollbar sits to the right of inputs, not on top.
abstract final class ModalScrollMetrics {
  static const double gutter = AppSpacing.xl;
  static const EdgeInsets padding = EdgeInsets.only(right: gutter);
}

/// Shared scrollbar chrome for overlays (modals / side panels).
class ModalScrollbar extends StatefulWidget {
  const ModalScrollbar({
    super.key,
    required this.builder,
  });

  /// Builds the scrollable using a shared [ScrollController] and content padding.
  final Widget Function(ScrollController controller, EdgeInsets padding) builder;

  @override
  State<ModalScrollbar> createState() => _ModalScrollbarState();
}

class _ModalScrollbarState extends State<ModalScrollbar> {
  late final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScrollbarTheme(
      data: ScrollbarTheme.of(context).copyWith(
        // Keep thumb near the right edge (away from fields).
        crossAxisMargin: 0,
        mainAxisMargin: AppSpacing.xs,
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(8),
        thumbVisibility: const WidgetStatePropertyAll(true),
        trackVisibility: const WidgetStatePropertyAll(true),
      ),
      child: Scrollbar(
        controller: _controller,
        interactive: true,
        child: widget.builder(_controller, ModalScrollMetrics.padding),
      ),
    );
  }
}

/// Convenience [ListView] for modal forms.
class ModalScrollView extends StatelessWidget {
  const ModalScrollView({
    super.key,
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ModalScrollbar(
      builder: (controller, padding) => ListView(
        controller: controller,
        padding: padding,
        children: children,
      ),
    );
  }
}

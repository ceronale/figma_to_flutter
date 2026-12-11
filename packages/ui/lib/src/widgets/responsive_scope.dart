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
        constraints:
            BoxConstraints(maxWidth: maxWidth ?? AppBreakpoints.contentMax),
        child: child,
      ),
    );
  }
}

/// Datos del scroll horizontal de una tabla, para que sus celdas puedan
/// quedarse fijas (ver [StickyEndCell]).
class TableScrollScope extends InheritedWidget {
  const TableScrollScope({
    super.key,
    required this.controller,
    required this.viewportWidth,
    required this.contentWidth,
    required super.child,
  });

  final ScrollController controller;
  final double viewportWidth;
  final double contentWidth;

  static TableScrollScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TableScrollScope>();

  @override
  bool updateShouldNotify(TableScrollScope old) =>
      old.controller != controller ||
      old.viewportWidth != viewportWidth ||
      old.contentWidth != contentWidth;
}

/// Controlador del scroll **vertical** de una tabla con [ScrollableTableHost.verticalScrollbar].
///
/// El contenido que scrollea en vertical (filas, horas…) debe usarlo como
/// controller de su lista para que la barra vertical, fija al borde del
/// área visible, lo controle (si no, quedaría fuera de pantalla al final de
/// una tabla ancha).
class TableVerticalScope extends InheritedWidget {
  const TableVerticalScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final ScrollController controller;

  static TableVerticalScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TableVerticalScope>();

  @override
  bool updateShouldNotify(TableVerticalScope old) =>
      old.controller != controller;
}

/// Última celda de una fila que se queda fija al borde derecho de la tabla
/// mientras el resto se desplaza horizontalmente.
///
/// Sin scroll horizontal (tabla que cabe) se comporta como un contenedor
/// normal. Pinta [backgroundColor] opaco para tapar lo que pasa por debajo y
/// una sombra a la izquierda mientras haya contenido oculto detrás.
class StickyEndCell extends StatelessWidget {
  const StickyEndCell({
    super.key,
    required this.child,
    required this.backgroundColor,
  });

  final Widget child;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final scope = TableScrollScope.maybeOf(context);
    if (scope == null) return child;

    final maxExtent = math.max(0.0, scope.contentWidth - scope.viewportWidth);
    return AnimatedBuilder(
      animation: scope.controller,
      child: child,
      builder: (context, child) {
        final offset = scope.controller.hasClients
            ? scope.controller.offset.clamp(0.0, maxExtent)
            : 0.0;
        final hidden = maxExtent - offset;
        return Transform.translate(
          offset: Offset(-hidden, 0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: backgroundColor,
              boxShadow: hidden > 0.5
                  ? [
                      BoxShadow(
                        color: AppColors.textPrimary.withValues(alpha: 0.10),
                        blurRadius: 8,
                        offset: const Offset(-3, 0),
                      ),
                    ]
                  : null,
            ),
            child: child,
          ),
        );
      },
    );
  }
}

/// Horizontal scroll host for dense tables. When the viewport is narrower than
/// [minWidth] it scrolls horizontally with an always-visible scrollbar placed
/// at the bottom of the available area (visible without scrolling the page).
class ScrollableTableHost extends StatefulWidget {
  const ScrollableTableHost({
    super.key,
    required this.child,
    this.minWidth = 1100,
    this.verticalScrollbar = false,
  });

  final Widget child;
  final double minWidth;

  /// Barra vertical siempre visible, pegada al borde derecho del área visible
  /// (no al final de la tabla ancha). El hijo debe usar [TableVerticalScope].
  final bool verticalScrollbar;

  @override
  State<ScrollableTableHost> createState() => _ScrollableTableHostState();
}

class _ScrollableTableHostState extends State<ScrollableTableHost> {
  late final ScrollController _controller;
  final _vertical = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
  }

  /// Envuelve [content] con la barra vertical fija y el controlador compartido.
  Widget _withVertical(Widget content) {
    if (!widget.verticalScrollbar) return content;
    return TableVerticalScope(
      controller: _vertical,
      child: ScrollbarTheme(
        data: ScrollbarTheme.of(context).copyWith(
          thickness: const WidgetStatePropertyAll(10),
          radius: const Radius.circular(AppRadii.sm),
          thumbColor: const WidgetStatePropertyAll(AppColors.primary),
          trackColor: const WidgetStatePropertyAll(AppColors.surfaceAlt),
          trackBorderColor: const WidgetStatePropertyAll(AppColors.border),
          crossAxisMargin: 0,
          mainAxisMargin: AppSpacing.lg,
          minThumbLength: 48,
        ),
        child: Scrollbar(
          controller: _vertical,
          thumbVisibility: true,
          trackVisibility: true,
          interactive: true,
          notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
          child: content,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _vertical.dispose();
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

        // Align: suelta la altura tight del padre para que la tabla no se estire.
        final table = Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: tableWidth, child: widget.child),
        );

        if (!needsScroll) return _withVertical(table);

        return _withVertical(ScrollbarTheme(
          data: ScrollbarTheme.of(context).copyWith(
            thickness: const WidgetStatePropertyAll(10),
            radius: const Radius.circular(AppRadii.sm),
            thumbColor: const WidgetStatePropertyAll(AppColors.primary),
            trackColor: const WidgetStatePropertyAll(AppColors.surfaceAlt),
            trackBorderColor: const WidgetStatePropertyAll(AppColors.border),
            crossAxisMargin: 0,
            minThumbLength: 48,
          ),
          child: Scrollbar(
            controller: _controller,
            thumbVisibility: true,
            trackVisibility: true,
            interactive: true,
            scrollbarOrientation: ScrollbarOrientation.bottom,
            notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
            child: SingleChildScrollView(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              primary: false,
              // Espacio para la barra, debajo de la tabla.
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: TableScrollScope(
                controller: _controller,
                viewportWidth: width,
                contentWidth: tableWidth,
                child: table,
              ),
            ),
          ),
        ));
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

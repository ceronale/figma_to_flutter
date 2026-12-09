import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../utils/app_table_sort.dart';
import 'responsive_scope.dart';

class FunnelRow {
  const FunnelRow({
    required this.action,
    required this.prospecto,
    required this.analisis,
    required this.logrado,
    this.isTotal = false,
  });

  final String action;
  final int prospecto;
  final int analisis;
  final int logrado;
  final bool isTotal;
}

abstract final class FunnelSortColumns {
  static const action = 'action';
  static const prospecto = 'prospecto';
  static const analisis = 'analisis';
  static const logrado = 'logrado';
}

class FunnelTable extends StatefulWidget {
  const FunnelTable({super.key, required this.rows});

  final List<FunnelRow> rows;

  @override
  State<FunnelTable> createState() => _FunnelTableState();
}

class _FunnelTableState extends State<FunnelTable> {
  AppSortState _sort = const AppSortState();

  List<FunnelRow> get _displayRows {
    final data = widget.rows.where((r) => !r.isTotal).toList();
    final totals = widget.rows.where((r) => r.isTotal).toList();
    final sorted = !_sort.isActive || _sort.columnId == null
        ? data
        : stableSorted(
            data,
            (a, b) => _compareFunnel(a, b, _sort.columnId!),
            descending: _sort.direction == AppSortDirection.desc,
          );
    return [...sorted, ...totals];
  }

  int _compareFunnel(FunnelRow a, FunnelRow b, String columnId) {
    return switch (columnId) {
      FunnelSortColumns.action => compareText(a.action, b.action),
      FunnelSortColumns.prospecto => a.prospecto.compareTo(b.prospecto),
      FunnelSortColumns.analisis => a.analisis.compareTo(b.analisis),
      FunnelSortColumns.logrado => a.logrado.compareTo(b.logrado),
      _ => 0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final headerStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.surface,
          fontWeight: FontWeight.w600,
        );

    Widget sortHeader(String label, String columnId, {int flex = 1}) {
      return Expanded(
        flex: flex,
        child: AppSortHeader(
          label: label,
          columnId: columnId,
          sort: _sort,
          onSort: (id) => setState(() => _sort = _sort.forColumn(id)),
          style: headerStyle,
          light: true,
          textAlign: flex == 1 ? TextAlign.center : TextAlign.start,
        ),
      );
    }

    final table = DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadii.borderSm,
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadii.borderSm,
        child: Column(
          children: [
            Container(
              color: AppColors.primaryDeep,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  sortHeader(
                    'Acción Comercial',
                    FunnelSortColumns.action,
                    flex: 3,
                  ),
                  sortHeader('Por Contactar', FunnelSortColumns.prospecto),
                  sortHeader('En Proceso', FunnelSortColumns.analisis),
                  sortHeader('Negocio logrado', FunnelSortColumns.logrado),
                ],
              ),
            ),
            for (final r in _displayRows) _FunnelDataRow(row: r),
          ],
        ),
      ),
    );

    return ScrollableTableHost(
      minWidth: 720,
      child: table,
    );
  }
}

class _FunnelDataRow extends StatefulWidget {
  const _FunnelDataRow({required this.row});

  final FunnelRow row;

  @override
  State<_FunnelDataRow> createState() => _FunnelDataRowState();
}

class _FunnelDataRowState extends State<_FunnelDataRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.row;
    final base = r.isTotal
        ? AppColors.statusProspecto
        : (_hover ? AppColors.surfaceAlt : AppColors.surface);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: base,
          border: const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(
                r.action,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: r.isTotal ? FontWeight.w700 : FontWeight.w400,
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              child: Text('${r.prospecto}', textAlign: TextAlign.center),
            ),
            Expanded(
              child: Text('${r.analisis}', textAlign: TextAlign.center),
            ),
            Expanded(
              child: Text('${r.logrado}', textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}

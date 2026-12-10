import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../utils/app_table_sort.dart';
import 'responsive_scope.dart';

/// Columna del embudo = un estatus de `dim-status`.
class FunnelColumn {
  const FunnelColumn({required this.id, required this.label});

  final int id;
  final String label;
}

class FunnelRow {
  const FunnelRow({
    required this.action,
    required this.counts,
    this.isTotal = false,
  });

  final String action;

  /// Conteo por `idStatus`.
  final Map<int, int> counts;
  final bool isTotal;

  int countFor(int idStatus) => counts[idStatus] ?? 0;
}

abstract final class FunnelSortColumns {
  static const action = 'action';

  static String status(int idStatus) => 'status_$idStatus';
}

class FunnelTable extends StatefulWidget {
  const FunnelTable({super.key, required this.rows, required this.columns});

  final List<FunnelRow> rows;

  /// Estatus de la base de datos (una columna por cada uno).
  final List<FunnelColumn> columns;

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
    if (columnId == FunnelSortColumns.action) {
      return compareText(a.action, b.action);
    }
    for (final c in widget.columns) {
      if (FunnelSortColumns.status(c.id) == columnId) {
        return a.countFor(c.id).compareTo(b.countFor(c.id));
      }
    }
    return 0;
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
                  for (final c in widget.columns)
                    sortHeader(c.label, FunnelSortColumns.status(c.id)),
                ],
              ),
            ),
            for (final r in _displayRows)
              _FunnelDataRow(row: r, columns: widget.columns),
          ],
        ),
      ),
    );

    return ScrollableTableHost(
      minWidth: 360.0 + 120.0 * widget.columns.length,
      child: table,
    );
  }
}

class _FunnelDataRow extends StatefulWidget {
  const _FunnelDataRow({required this.row, required this.columns});

  final FunnelRow row;
  final List<FunnelColumn> columns;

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
            for (final c in widget.columns)
              Expanded(
                child: Text(
                  '${r.countFor(c.id)}',
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

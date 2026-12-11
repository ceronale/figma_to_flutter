import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/opportunity.dart';
import '../utils/app_table_sort.dart';
import 'crm_page_frame.dart';
import 'opportunity_row.dart';
import 'responsive_scope.dart';

export 'opportunity_row.dart' show OpportunityTableVariant;

/// IDs de columna ordenable (compartidos con VMs).
abstract final class OpportunitySortColumns {
  static const campaign = 'campaign';
  static const client = 'client';
  static const product = 'product';
  static const status = 'status';
  static const statusEsp = 'statusEsp';
  static const sector = 'sector';
  static const group = 'group';
  static const lastManagement = 'lastManagement';
  static const amount = 'amount';
}

int compareOpportunityColumn(Opportunity a, Opportunity b, String columnId) {
  return switch (columnId) {
    OpportunitySortColumns.campaign =>
      compareDateLabel(a.campaignDate, b.campaignDate),
    OpportunitySortColumns.client => compareText(
        '${a.clientName} ${a.clientId}',
        '${b.clientName} ${b.clientId}',
      ),
    OpportunitySortColumns.product => compareText(a.product, b.product),
    OpportunitySortColumns.status =>
      compareText(a.status.label, b.status.label),
    OpportunitySortColumns.statusEsp =>
      compareText(a.statusEspLabel, b.statusEspLabel),
    OpportunitySortColumns.sector => compareText(a.sector, b.sector),
    OpportunitySortColumns.group =>
      compareText(a.economicGroup, b.economicGroup),
    OpportunitySortColumns.lastManagement =>
      compareDateLabel(a.lastManagementDate, b.lastManagementDate),
    OpportunitySortColumns.amount =>
      compareAmount(a.amountAchieved, b.amountAchieved),
    _ => 0,
  };
}

List<Opportunity> sortOpportunities(
  List<Opportunity> source,
  AppSortState sort,
) {
  if (!sort.isActive || sort.columnId == null) return List.of(source);
  return stableSorted(
    source,
    (a, b) => compareOpportunityColumn(a, b, sort.columnId!),
    descending: sort.direction == AppSortDirection.desc,
  );
}

class OpportunityTable extends StatelessWidget {
  const OpportunityTable({
    super.key,
    required this.rows,
    this.variant = OpportunityTableVariant.activos,
    this.showRowMenus = false,
    this.alertClientId,
    this.onViewDetail,
    this.onEditManagement,
    this.emptyTitle = 'Sin oportunidades',
    this.emptySubtitle = 'Ajusta filtros o la búsqueda para ver resultados.',
    this.sort = const AppSortState(),
    this.onSortChanged,
  });

  final List<Opportunity> rows;
  final OpportunityTableVariant variant;
  final bool showRowMenus;
  final String? alertClientId;
  final ValueChanged<Opportunity>? onViewDetail;
  final ValueChanged<Opportunity>? onEditManagement;
  final String emptyTitle;
  final String emptySubtitle;
  final AppSortState sort;
  final ValueChanged<AppSortState>? onSortChanged;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return CrmEmptyState(
        title: emptyTitle,
        subtitle: emptySubtitle,
        icon: Icons.table_rows_outlined,
      );
    }

    final logrados = variant == OpportunityTableVariant.logrados;
    final headerStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
        );

    void handleSort(String columnId) {
      onSortChanged?.call(sort.forColumn(columnId));
    }

    Widget headerCell(
      String label,
      String? columnId, {
      int flex = 2,
      bool lastColumn = false,
    }) {
      return Expanded(
        flex: flex,
        child: Padding(
          padding: EdgeInsets.only(
            top: AppSpacing.md,
            bottom: AppSpacing.md,
            right: lastColumn ? AppSpacing.xl : 0,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: columnId == null || onSortChanged == null
                ? Text(
                    label,
                    style: headerStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                : AppSortHeader(
                    label: label,
                    columnId: columnId,
                    sort: sort,
                    onSort: handleSort,
                    style: headerStyle,
                  ),
          ),
        ),
      );
    }

    final rowWidgets = [
      for (final o in rows)
        OpportunityRow(
          opportunity: o,
          variant: variant,
          showMenu: showRowMenus,
          showAlert: alertClientId != null && o.clientId == alertClientId,
          onViewDetail: onViewDetail == null ? null : () => onViewDetail!(o),
          onEditManagement:
              onEditManagement == null ? null : () => onEditManagement!(o),
        ),
    ];

    // Con altura acotada (páginas), las filas scrollean dentro de la tabla y el
    // scroll horizontal queda siempre a la vista, al pie del área.
    Widget buildTable(BuildContext context, bool bounded) => DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.border),
            borderRadius: AppRadii.borderSm,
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
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  color: AppColors.surfaceAlt,
                  // El padding derecho vive en la última celda (la que queda fija).
                  padding: const EdgeInsets.only(left: AppSpacing.xl),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!logrados)
                          headerCell(
                            'Campaña',
                            OpportunitySortColumns.campaign,
                          ),
                        headerCell(
                          'Cliente',
                          OpportunitySortColumns.client,
                          flex: 3,
                        ),
                        headerCell(
                          'Producto',
                          OpportunitySortColumns.product,
                          flex: 3,
                        ),
                        headerCell(
                          'Estatus',
                          OpportunitySortColumns.status,
                          flex: 3,
                        ),
                        headerCell(
                          'Estatus esp',
                          OpportunitySortColumns.statusEsp,
                          flex: 3,
                        ),
                        headerCell('Sector', OpportunitySortColumns.sector),
                        headerCell(
                          'Grupo económico',
                          OpportunitySortColumns.group,
                        ),
                        headerCell(
                          'Última gestión',
                          OpportunitySortColumns.lastManagement,
                        ),
                        if (logrados)
                          headerCell(
                            'Monto',
                            OpportunitySortColumns.amount,
                            lastColumn: true,
                          )
                        else
                          Expanded(
                            flex: 2,
                            child: StickyEndCell(
                              backgroundColor: AppColors.surfaceAlt,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.sm,
                                  AppSpacing.md,
                                  AppSpacing.xl,
                                  AppSpacing.md,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text('Acción', style: headerStyle),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (bounded)
                  Flexible(
                    // La barra vertical la pinta el host (fija al borde visible).
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context)
                          .copyWith(scrollbars: false),
                      child: ListView(
                        controller:
                            TableVerticalScope.maybeOf(context)?.controller,
                        shrinkWrap: true,
                        primary: false,
                        padding: EdgeInsets.zero,
                        children: rowWidgets,
                      ),
                    ),
                  )
                else
                  ...rowWidgets,
              ],
            ),
          ),
        );

    return ScrollableTableHost(
      minWidth: logrados ? 1160 : 1360,
      verticalScrollbar: true,
      child: LayoutBuilder(
        builder: (context, c) => buildTable(context, c.hasBoundedHeight),
      ),
    );
  }
}

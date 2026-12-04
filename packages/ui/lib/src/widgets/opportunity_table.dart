import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/opportunity.dart';
import 'crm_page_frame.dart';
import 'opportunity_row.dart';
import 'responsive_scope.dart';

export 'opportunity_row.dart' show OpportunityTableVariant;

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
  });

  final List<Opportunity> rows;
  final OpportunityTableVariant variant;
  final bool showRowMenus;
  final String? alertClientId;
  final ValueChanged<Opportunity>? onViewDetail;
  final ValueChanged<Opportunity>? onEditManagement;
  final String emptyTitle;
  final String emptySubtitle;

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

    Widget headerCell(String label, {int flex = 2, bool sort = false}) {
      return Expanded(
        flex: flex,
        child: sort
            ? Row(
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style: headerStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(
                    Icons.unfold_more,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                ],
              )
            : Text(
                label,
                style: headerStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
      );
    }

    final table = DecoratedBox(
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
          children: [
            Container(
              color: AppColors.surfaceAlt,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  if (!logrados) headerCell('Campaña', sort: true),
                  headerCell('Cliente', flex: 3),
                  headerCell('Producto', flex: 3),
                  headerCell('Estatus', flex: 3),
                  headerCell('Sector'),
                  headerCell('Grupo económico'),
                  headerCell('Última gestión'),
                  headerCell(logrados ? 'Monto' : 'Acción'),
                ],
              ),
            ),
            ...rows.map(
              (o) => OpportunityRow(
                opportunity: o,
                variant: variant,
                showMenu: showRowMenus,
                showAlert:
                    alertClientId != null && o.clientId == alertClientId,
                onViewDetail:
                    onViewDetail == null ? null : () => onViewDetail!(o),
                onEditManagement: onEditManagement == null
                    ? null
                    : () => onEditManagement!(o),
              ),
            ),
          ],
        ),
      ),
    );

    return ScrollableTableHost(
      minWidth: logrados ? 1000 : 1200,
      child: table,
    );
  }
}

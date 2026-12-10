import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/opportunity.dart';
import 'app_icon_action.dart';
import 'status_chip.dart';

enum OpportunityTableVariant {
  /// Negocios activos: campaña + acciones.
  activos,
  /// Negocios logrados: monto, sin campaña ni acciones.
  logrados,
}

class OpportunityRow extends StatefulWidget {
  const OpportunityRow({
    super.key,
    required this.opportunity,
    this.variant = OpportunityTableVariant.activos,
    this.showMenu = false,
    this.showAlert = false,
    this.onViewDetail,
    this.onEditManagement,
  });

  final Opportunity opportunity;
  final OpportunityTableVariant variant;
  final bool showMenu;
  final bool showAlert;
  final VoidCallback? onViewDetail;
  final VoidCallback? onEditManagement;

  @override
  State<OpportunityRow> createState() => _OpportunityRowState();
}

/// Estatus específico: texto secundario (el chip de color es solo del estatus).
class _StatusEspCell extends StatelessWidget {
  const _StatusEspCell({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (label.isEmpty) {
      return Semantics(
        label: 'Sin estatus esp',
        excludeSemantics: true,
        child: Text(
          '—',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
      );
    }
    return Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 400),
      child: Text(
        label,
        style: textTheme.bodyMedium,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _OpportunityRowState extends State<OpportunityRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final o = widget.opportunity;
    final logrados = widget.variant == OpportunityTableVariant.logrados;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: AppMotion.fast,
        decoration: BoxDecoration(
          border: const Border(bottom: BorderSide(color: AppColors.border)),
          color: _hover
              ? AppColors.statusProspecto.withValues(alpha: 0.35)
              : AppColors.surface,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (!logrados)
              Expanded(
                flex: 2,
                child: Text(
                  o.campaignDate,
                  style: textTheme.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  if (o.expandable && !logrados)
                    const Padding(
                      padding: EdgeInsets.only(right: AppSpacing.xs),
                      child: Icon(
                        Icons.keyboard_double_arrow_right,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          o.clientName,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          o.clientId,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                o.product,
                style: textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(flex: 3, child: StatusChip(status: o.status)),
            Expanded(flex: 3, child: _StatusEspCell(label: o.statusEspLabel)),
            Expanded(
              flex: 2,
              child: Text(
                o.sector,
                style: textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                o.economicGroup,
                style: textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                o.lastManagementDate,
                style: textTheme.bodyMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (logrados)
              Expanded(
                flex: 2,
                child: Text(
                  o.amountAchieved.isEmpty ? '—' : o.amountAchieved,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            else
              Expanded(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.showAlert)
                        const Padding(
                          padding: EdgeInsets.only(right: AppSpacing.xs),
                          child: Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.accent,
                            size: 18,
                          ),
                        ),
                      AppIconAction(
                        tooltip: 'Editar gestión',
                        icon: Icons.edit_outlined,
                        onPressed: widget.onEditManagement,
                      ),
                      AppIconAction(
                        tooltip: 'Ver detalle',
                        icon: Icons.search,
                        color: AppColors.primary,
                        onPressed: widget.onViewDetail,
                      ),
                      if (widget.showMenu)
                        AppIconAction(
                          tooltip: 'Más opciones',
                          icon: Icons.more_vert,
                          onPressed: () {},
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

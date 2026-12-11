import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/opportunity.dart';
import '../utils/app_input.dart';
import 'app_icon_action.dart';
import 'responsive_scope.dart';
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

/// Estatus específico: mismo color de la familia del estatus, más suave que el
/// chip principal (punto + texto) para que se lea como subestado.
class _StatusEspCell extends StatelessWidget {
  const _StatusEspCell({required this.label, required this.status});

  final String label;
  final OpportunityStatus status;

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
    final base = StatusChip.statusToneColor(context.tokens, status);
    final hsl = HSLColor.fromColor(base);
    final strong = hsl
        .withLightness((hsl.lightness - 0.3).clamp(0.0, 1.0))
        .withSaturation((hsl.saturation + 0.1).clamp(0.0, 1.0))
        .toColor();
    return Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 400),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 220),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: Color.alphaBlend(base.withValues(alpha: 0.55), AppColors.surface),
          borderRadius: AppRadii.borderMd,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: strong, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpportunityRowState extends State<OpportunityRow> {
  bool _hover = false;

  static final _hoverColor = Color.alphaBlend(
    AppColors.statusProspecto.withValues(alpha: 0.35),
    AppColors.surface,
  );

  /// Celda con altura completa de la fila y contenido centrado.
  Widget _cell(int flex, Widget child) => Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Align(alignment: Alignment.centerLeft, child: child),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final o = widget.opportunity;
    final logrados = widget.variant == OpportunityTableVariant.logrados;
    final rowColor = _hover ? _hoverColor : AppColors.surface;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: AppMotion.fast,
        decoration: BoxDecoration(
          border: const Border(bottom: BorderSide(color: AppColors.border)),
          color: rowColor,
        ),
        // El padding derecho vive en la última celda (la que queda fija).
        padding: const EdgeInsets.only(left: AppSpacing.xl),
        // IntrinsicHeight: las celdas (y la fija) ocupan toda la altura de la fila.
        child: IntrinsicHeight(
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!logrados)
              _cell(
                2,
                Text(
                  o.campaignDate,
                  style: textTheme.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            _cell(
              3,
              Row(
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
                      mainAxisSize: MainAxisSize.min,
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
            _cell(
              3,
              Text(
                o.product,
                style: textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            _cell(3, StatusChip(status: o.status)),
            _cell(3, _StatusEspCell(label: o.statusEspLabel, status: o.status)),
            _cell(
              2,
              Text(
                o.sector,
                style: textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            _cell(
              2,
              Text(
                o.economicGroup,
                style: textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            _cell(
              2,
              Text(
                o.lastManagementDate,
                style: textTheme.bodyMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (logrados)
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.md,
                    bottom: AppSpacing.md,
                    right: AppSpacing.xl,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      o.amountAchieved.isEmpty
                          ? '—'
                          : AppInput.formatMoney(o.amountAchieved),
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              )
            else
              Expanded(
                flex: 2,
                // Acciones siempre a la vista, aunque la tabla se desplace.
                child: StickyEndCell(
                  backgroundColor: rowColor,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.xl,
                      AppSpacing.md,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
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
                  ),
                ),
              ),
          ],
        ),
        ),
      ),
    );
  }
}

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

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

class FunnelTable extends StatelessWidget {
  const FunnelTable({super.key, required this.rows});

  final List<FunnelRow> rows;

  @override
  Widget build(BuildContext context) {
    final headerStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppColors.surface,
          fontWeight: FontWeight.w600,
        );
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
                  Expanded(
                    flex: 3,
                    child: Text(
                      'Acción Comercial',
                      style: headerStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Por Contactar',
                      style: headerStyle,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'En Proceso',
                      style: headerStyle,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Negocio logrado',
                      style: headerStyle,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            for (final r in rows) _FunnelDataRow(row: r),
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

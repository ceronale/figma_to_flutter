import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/client_bank_product.dart';
import '../models/negocios_activos_ui_state.dart';
import '../models/opportunity.dart';
import '../utils/app_input.dart';
import 'app_close_button.dart';
import 'app_overlay_focus.dart';
import 'app_secondary_button.dart';
import 'app_section_tabs.dart';
import 'crm_page_frame.dart';
import 'modal_scroll_view.dart';
import 'responsive_scope.dart';
import 'status_chip.dart';

/// Right drawer — información / posición (cuentas) / productos (acciones, solo lectura).
class ClientDetailDrawer extends StatelessWidget {
  const ClientDetailDrawer({
    super.key,
    required this.opportunity,
    required this.clientOpportunities,
    required this.tab,
    this.emptyPosicion = false,
    this.onClose,
    this.onTabChanged,
  });

  final Opportunity opportunity;
  /// Acciones comerciales del mismo cliente (tab Productos, solo vista).
  final List<Opportunity> clientOpportunities;
  final ClientDetailTab tab;
  final bool emptyPosicion;
  final VoidCallback? onClose;
  final ValueChanged<ClientDetailTab>? onTabChanged;

  String _tabLabel(ClientDetailTab t) => switch (t) {
        ClientDetailTab.informacion => 'Información',
        ClientDetailTab.posicion => 'Posición',
        ClientDetailTab.productos => 'Productos',
      };

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => onClose?.call(),
      },
      child: AppOverlayFocus(
        child: OverlayMotion(
          slideFromRight: true,
          child: Material(
            elevation: 8,
            color: AppColors.surface,
            child: SizedBox(
              width: 420,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Detalle del cliente',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${opportunity.clientName} (${opportunity.clientId})',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        AppCloseButton(onPressed: onClose),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppSectionTabs(
                      labels: [
                        for (final t in ClientDetailTab.values) _tabLabel(t),
                      ],
                      selectedIndex: ClientDetailTab.values.indexOf(tab),
                      onSelected: onTabChanged == null
                          ? null
                          : (i) => onTabChanged!(ClientDetailTab.values[i]),
                    ),
                    const Divider(height: AppSpacing.xxl),
                    Expanded(child: _tabBody(context)),
                    const SizedBox(height: AppSpacing.xl),
                    AppSecondaryButton(
                      label: 'Cerrar',
                      onPressed: onClose,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabBody(BuildContext context) {
    return switch (tab) {
      ClientDetailTab.informacion => _informacion(context),
      ClientDetailTab.posicion => emptyPosicion
          ? const CrmEmptyState(
              title: 'Sin posición',
              subtitle: 'Este cliente no tiene cuentas asociadas.',
              icon: Icons.account_balance_outlined,
            )
          : _posicionCuentas(context),
      ClientDetailTab.productos => _productosAcciones(context),
    };
  }

  Widget _informacion(BuildContext context) {
    final o = opportunity;
    return ModalScrollView(
      children: [
        _InfoSection(
          title: 'Contacto',
          children: [
            _InfoRow(label: 'Contacto empresa', value: o.companyContact),
            _InfoRow(label: 'Tipo de contacto', value: o.contactType),
            _InfoRow(label: 'Categoría del contacto', value: o.contactCategory),
            _InfoRow(label: 'Detalle de categoría', value: o.categoryDetail),
            _InfoRow(label: 'Tipo de relación', value: o.relationshipType),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _InfoSection(
          title: 'Clasificación',
          children: [
            _InfoRow(label: 'Sector', value: o.sector),
            _InfoRow(label: 'Grupo económico', value: o.economicGroup),
          ],
        ),
      ],
    );
  }

  /// Posición = cuentas bancarias del cliente.
  Widget _posicionCuentas(BuildContext context) {
    final accounts = opportunity.bankProducts;
    if (accounts.isEmpty) {
      return const CrmEmptyState(
        title: 'Sin posición',
        subtitle: 'Este cliente no tiene cuentas asociadas.',
        icon: Icons.account_balance_outlined,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${accounts.length} cuentas',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: ModalScrollbar(
            builder: (controller, padding) => ListView.separated(
              controller: controller,
              padding: padding,
              itemCount: accounts.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, i) =>
                  _BankAccountTile(product: accounts[i]),
            ),
          ),
        ),
      ],
    );
  }

  /// Productos = acciones comerciales (solo lectura).
  Widget _productosAcciones(BuildContext context) {
    final rows = clientOpportunities;
    if (rows.isEmpty) {
      return const CrmEmptyState(
        title: 'Sin productos',
        subtitle: 'No hay acciones comerciales asociadas.',
        icon: Icons.inventory_2_outlined,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${rows.length} acciones comerciales',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: ModalScrollbar(
            builder: (controller, padding) => ListView.separated(
              controller: controller,
              padding: padding,
              itemCount: rows.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, i) =>
                  _CommercialProductTile(row: rows[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: AppRadii.borderMd,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.primaryDeep,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          value.isEmpty ? '—' : value,
          style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _BankAccountTile extends StatelessWidget {
  const _BankAccountTile({required this.product});

  final ClientBankProduct product;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final saldoBs = product.saldoBs.isNotEmpty
        ? product.saldoBs
        : (product.currency == 'VES' ? product.balance : '');
    final saldoUsd = product.saldoUsd.isNotEmpty
        ? product.saldoUsd
        : (product.currency == 'USD' ? product.balance : '');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadii.borderMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.statusProspecto,
                borderRadius: AppRadii.borderSm,
              ),
              child: const Icon(
                Icons.account_balance_outlined,
                size: 18,
                color: AppColors.primaryDeep,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: textTheme.titleSmall),
                  if (product.accountNumber.trim().isNotEmpty &&
                      product.accountNumber.trim() !=
                          product.name.trim()) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      product.accountNumber,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  _PosicionMetric(
                    label: 'Saldo en Bs',
                    value: saldoBs.isEmpty ? '—' : saldoBs,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _PosicionMetric(
                    label: 'Saldo en USD',
                    value: saldoUsd.isEmpty ? '—' : saldoUsd,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _PosicionMetric(
                    label: 'Fecha de actualización',
                    value: product.updatedAt.isEmpty ? '—' : product.updatedAt,
                  ),
                ],
              ),
            ),
            Text(
              product.status,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.primaryDeep,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosicionMetric extends StatelessWidget {
  const _PosicionMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 148,
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _CommercialProductTile extends StatelessWidget {
  const _CommercialProductTile({required this.row});

  final Opportunity row;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadii.borderMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(row.product, style: textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            StatusChip(status: row.status, dense: true),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Última gestión: ${row.lastManagementDate}',
              style: textTheme.bodySmall,
            ),
            if (row.amountAchieved.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Monto logrado: ${AppInput.formatMoney(row.amountAchieved)}',
                style: textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

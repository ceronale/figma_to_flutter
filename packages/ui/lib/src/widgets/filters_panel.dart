import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/opportunity.dart';
import 'app_close_button.dart';
import 'app_filter_bar.dart';
import 'app_filter_select.dart';
import 'app_overlay_focus.dart';
import 'app_primary_button.dart';
import 'app_secondary_button.dart';
import 'app_text_button.dart';
import 'responsive_scope.dart';

class OpportunityFilters {
  const OpportunityFilters({
    this.economicGroup,
    this.product,
    this.status,
  });

  /// Sentinel in the grupo filter for rows with blank / missing group.
  static const unassignedEconomicGroup = 'Sin grupo asignado';

  final String? economicGroup;
  final String? product;
  final OpportunityStatus? status;

  bool get isEmpty =>
      economicGroup == null && product == null && status == null;

  int get activeCount =>
      (economicGroup != null ? 1 : 0) +
      (product != null ? 1 : 0) +
      (status != null ? 1 : 0);

  /// True when [value] should match the current grupo filter selection.
  static bool matchesEconomicGroup(String? filter, String value) {
    if (filter == null) return true;
    if (filter == unassignedEconomicGroup) {
      return isUnassignedEconomicGroup(value);
    }
    return value.trim() == filter.trim();
  }

  static bool isUnassignedEconomicGroup(String value) {
    final g = value.trim();
    return g.isEmpty ||
        g == unassignedEconomicGroup ||
        g.toLowerCase() == 'sin grupo';
  }

  /// Dropdown options with [unassignedEconomicGroup] first; blanks removed.
  static List<String> economicGroupOptions(Iterable<String> raw) {
    final named = raw
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && !isUnassignedEconomicGroup(e))
        .toSet()
        .toList()
      ..sort();
    return [unassignedEconomicGroup, ...named];
  }

  OpportunityFilters copyWith({
    String? economicGroup,
    String? product,
    OpportunityStatus? status,
    bool clearGroup = false,
    bool clearProduct = false,
    bool clearStatus = false,
  }) {
    return OpportunityFilters(
      economicGroup: clearGroup ? null : (economicGroup ?? this.economicGroup),
      product: clearProduct ? null : (product ?? this.product),
      status: clearStatus ? null : (status ?? this.status),
    );
  }
}

/// Modal mínimo “Criterios de búsqueda” — mismos campos que Agendar masivo.
class FiltersPanel extends StatefulWidget {
  const FiltersPanel({
    super.key,
    required this.groupOptions,
    required this.productOptions,
    this.initial,
    this.onClose,
    this.onSearch,
    this.showStatusFilter = true,
    this.statusOptions,
    this.productLabel = 'Acción comercial',
  });

  final List<String> groupOptions;
  final List<String> productOptions;
  final OpportunityFilters? initial;
  final VoidCallback? onClose;
  final ValueChanged<OpportunityFilters>? onSearch;
  final bool showStatusFilter;
  final List<OpportunityStatus>? statusOptions;
  final String productLabel;

  @override
  State<FiltersPanel> createState() => _FiltersPanelState();
}

class _FiltersPanelState extends State<FiltersPanel> {
  late String? _group = widget.initial?.economicGroup;
  late String? _product = widget.initial?.product;
  late OpportunityStatus? _status = widget.initial?.status;
  bool _loading = false;

  int get _activeCount =>
      (_group != null ? 1 : 0) +
      (_product != null ? 1 : 0) +
      (widget.showStatusFilter && _status != null ? 1 : 0);

  bool get _hasChanges {
    final initial = widget.initial;
    final initialStatus =
        widget.showStatusFilter ? initial?.status : null;
    return _group != initial?.economicGroup ||
        _product != initial?.product ||
        (widget.showStatusFilter ? _status : null) != initialStatus;
  }

  Future<void> _search() async {
    if (!_hasChanges) return;
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    setState(() => _loading = false);
    widget.onSearch?.call(
      OpportunityFilters(
        economicGroup: _group,
        product: _product,
        status: widget.showStatusFilter ? _status : null,
      ),
    );
  }

  void _clear() {
    setState(() {
      _group = null;
      _product = null;
      _status = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (!_loading) widget.onClose?.call();
        },
      },
      child: AppOverlayFocus(
        child: Material(
          color: AppColors.textPrimary.withValues(alpha: 0.45),
          child: Center(
            child: OverlayMotion(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
                  margin: const EdgeInsets.all(AppSpacing.xl),
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadii.borderMd,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Criterios de búsqueda',
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AppTextButton(
                            label: 'Borrar',
                            icon: Icons.auto_fix_off,
                            onPressed: _loading || _activeCount == 0
                                ? null
                                : _clear,
                          ),
                          AppCloseButton(
                            onPressed: _loading ? null : widget.onClose,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppFilterBar(
                        layout: AppFilterBarLayout.form,
                        activeCount: _activeCount,
                        enabled: !_loading,
                        children: [
                          AppFilterSelect<String>(
                            label: 'Grupo económico',
                            value: _group,
                            enabled: !_loading,
                            items: [
                              for (final g in OpportunityFilters
                                  .economicGroupOptions(widget.groupOptions))
                                DropdownMenuItem(value: g, child: Text(g)),
                            ],
                            onChanged: _loading
                                ? null
                                : (v) => setState(() => _group = v),
                          ),
                          AppFilterSelect<String>(
                            label: widget.productLabel,
                            value: _product,
                            enabled: !_loading,
                            items: [
                              for (final p in widget.productOptions)
                                DropdownMenuItem(value: p, child: Text(p)),
                            ],
                            onChanged: _loading
                                ? null
                                : (v) => setState(() => _product = v),
                          ),
                          if (widget.showStatusFilter)
                            AppFilterSelect<OpportunityStatus>(
                              label: 'Estatus',
                              value: _status,
                              enabled: !_loading,
                              items: [
                                for (final s
                                    in widget.statusOptions ??
                                        OpportunityStatusLabel.apiStatuses)
                                  DropdownMenuItem(
                                    value: s,
                                    child: Text(s.label),
                                  ),
                              ],
                              onChanged: _loading
                                  ? null
                                  : (v) => setState(() => _status = v),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AppSecondaryButton(
                            label: 'Cancelar',
                            onPressed: _loading ? null : widget.onClose,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          AppPrimaryButton(
                            label: 'Buscar',
                            icon: Icons.search,
                            loading: _loading,
                            onPressed:
                                _loading || !_hasChanges ? null : _search,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

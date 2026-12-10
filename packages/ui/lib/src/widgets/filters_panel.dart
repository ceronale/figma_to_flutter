import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/opportunity.dart';
import '../models/opportunity_filters.dart';
import 'app_close_button.dart';
import 'app_filter_select.dart';
import 'app_overlay_focus.dart';
import 'app_primary_button.dart';
import 'app_searchable_select.dart';
import 'app_secondary_button.dart';
import 'app_text_button.dart';
import 'modal_scroll_view.dart';
import 'responsive_scope.dart';

/// Modal “Criterios de búsqueda” de Negocios activos / logrados.
///
/// Solo ofrece opciones que existen en las filas cargadas
/// ([OpportunityFilterOptions.fromRows]) y oculta los campos sin opciones.
class FiltersPanel extends StatefulWidget {
  const FiltersPanel({
    super.key,
    required this.options,
    this.initial,
    this.onClose,
    this.onSearch,
    this.showStatusFilter = true,
    this.productLabel = 'Acción comercial',
  });

  final OpportunityFilterOptions options;
  final OpportunityFilters? initial;
  final VoidCallback? onClose;
  final ValueChanged<OpportunityFilters>? onSearch;

  /// Estatus y Estatus esp (Negocios logrados: todos comparten estatus).
  final bool showStatusFilter;
  final String productLabel;

  /// Con más opciones que esto, el select pasa a ser buscable.
  static const searchableThreshold = 8;

  @override
  State<FiltersPanel> createState() => _FiltersPanelState();
}

class _FiltersPanelState extends State<FiltersPanel> {
  late String? _group = widget.initial?.economicGroup;
  late String? _product = widget.initial?.product;
  late OpportunityStatus? _status = widget.initial?.status;
  late int? _statusEsp = widget.initial?.idStatusEsp;
  late String? _sector = widget.initial?.sector;
  late String? _contactType = widget.initial?.contactType;
  late LastManagementPeriod? _period = widget.initial?.lastManagement;
  bool _loading = false;

  OpportunityFilters get _current => OpportunityFilters(
        economicGroup: _group,
        product: _product,
        status: widget.showStatusFilter ? _status : null,
        idStatusEsp: widget.showStatusFilter ? _statusEsp : null,
        sector: _sector,
        contactType: _contactType,
        lastManagement: _period,
      );

  OpportunityFilters get _initial {
    final i = widget.initial ?? const OpportunityFilters();
    return widget.showStatusFilter
        ? i
        : i.copyWith(clearStatus: true, clearStatusEsp: true);
  }

  int get _activeCount => _current.activeCount;
  bool get _hasChanges => _current != _initial;

  /// Esp ofrecidos: los del estatus elegido, o todos si no hay estatus.
  List<StatusEspChoice> get _espOptions => [
        for (final e in widget.options.statusEsp)
          if (_status == null || e.idStatus == _status!.id) e,
      ];

  Future<void> _search() async {
    if (!_hasChanges) return;
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    setState(() => _loading = false);
    widget.onSearch?.call(_current);
  }

  void _clear() {
    setState(() {
      _group = null;
      _product = null;
      _status = null;
      _statusEsp = null;
      _sector = null;
      _contactType = null;
      _period = null;
    });
  }

  /// Select de texto: buscable cuando la lista es larga.
  Widget _textSelect({
    required String label,
    required List<String> options,
    required String? value,
    required ValueChanged<String?> onChanged,
  }) {
    if (options.length > FiltersPanel.searchableThreshold) {
      return AppSearchableSelect<String>(
        label: '$label (Opcional)',
        hint: 'Todos',
        searchHint: 'Buscar…',
        enabled: !_loading,
        value: value,
        options: [
          for (final o in options) AppSearchableOption(value: o, label: o),
        ],
        onChanged: _loading ? null : onChanged,
      );
    }
    return AppFilterSelect<String>(
      label: label,
      value: value,
      enabled: !_loading,
      items: [
        for (final o in options) DropdownMenuItem(value: o, child: Text(o)),
      ],
      onChanged: _loading ? null : onChanged,
    );
  }

  List<Widget> _fields() {
    final o = widget.options;
    final esp = _espOptions;
    return [
      if (o.groups.isNotEmpty || _group != null)
        _textSelect(
          label: 'Grupo económico',
          options: o.groups,
          value: _group,
          onChanged: (v) => setState(() => _group = v),
        ),
      if (o.products.isNotEmpty || _product != null)
        _textSelect(
          label: widget.productLabel,
          options: o.products,
          value: _product,
          onChanged: (v) => setState(() => _product = v),
        ),
      if (widget.showStatusFilter && o.statuses.isNotEmpty)
        AppFilterSelect<OpportunityStatus>(
          label: 'Estatus',
          value: _status,
          enabled: !_loading,
          items: [
            for (final s in o.statuses)
              DropdownMenuItem(value: s, child: Text(s.label)),
          ],
          onChanged: _loading
              ? null
              : (v) => setState(() {
                    _status = v;
                    // El esp elegido ya no aplica si cambia de estatus.
                    if (_statusEsp != null &&
                        !_espOptions.any((e) => e.id == _statusEsp)) {
                      _statusEsp = null;
                    }
                  }),
        ),
      if (widget.showStatusFilter && esp.isNotEmpty)
        AppFilterSelect<int>(
          label: 'Estatus esp',
          value: esp.any((e) => e.id == _statusEsp) ? _statusEsp : null,
          enabled: !_loading,
          items: [
            for (final e in esp)
              DropdownMenuItem(value: e.id, child: Text(e.label)),
          ],
          onChanged: _loading ? null : (v) => setState(() => _statusEsp = v),
        ),
      if (o.sectors.isNotEmpty || _sector != null)
        _textSelect(
          label: 'Sector',
          options: o.sectors,
          value: _sector,
          onChanged: (v) => setState(() => _sector = v),
        ),
      if (o.contactTypes.isNotEmpty || _contactType != null)
        _textSelect(
          label: 'Tipo de contacto',
          options: o.contactTypes,
          value: _contactType,
          onChanged: (v) => setState(() => _contactType = v),
        ),
      AppFilterSelect<LastManagementPeriod>(
        label: 'Última gestión',
        value: _period,
        enabled: !_loading,
        items: [
          for (final p in LastManagementPeriod.values)
            DropdownMenuItem(value: p, child: Text(p.label)),
        ],
        onChanged: _loading ? null : (v) => setState(() => _period = v),
      ),
    ];
  }

  /// Rejilla de [columns] columnas (1 en pantallas angostas).
  Widget _grid(List<Widget> fields, int columns) {
    final rows = <Widget>[];
    for (var i = 0; i < fields.length; i += columns) {
      final slice = fields.skip(i).take(columns).toList();
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) const SizedBox(width: AppSpacing.md),
                Expanded(child: c < slice.length ? slice[c] : const SizedBox()),
              ],
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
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
                constraints:
                    const BoxConstraints(maxWidth: 640, maxHeight: 680),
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
                      Flexible(
                        child: LayoutBuilder(
                          builder: (context, c) {
                            final columns = c.maxWidth >= 480 ? 2 : 1;
                            return ModalScrollbar(
                              builder: (controller, padding) => ListView(
                                shrinkWrap: true,
                                controller: controller,
                                padding: padding,
                                children: [_grid(_fields(), columns)],
                              ),
                            );
                          },
                        ),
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
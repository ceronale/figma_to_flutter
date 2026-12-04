import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/agenda_models.dart';
import '../utils/search_normalize.dart';
import 'app_filter_bar.dart';
import 'app_filter_select.dart';
import 'app_month_calendar.dart';
import 'app_primary_button.dart';
import 'app_search_field.dart';
import 'app_section_tabs.dart';
import 'app_select_field.dart';
import 'app_text_button.dart';
import 'app_text_field.dart';

/// Workspace de agendado masivo (opción dentro de Agenda).
class AgendaMassSchedule extends StatefulWidget {
  const AgendaMassSchedule({
    super.key,
    required this.prospects,
    required this.events,
    required this.today,
    required this.onSave,
  });

  final List<AgendaProspect> prospects;
  final List<AgendaEvent> events;
  final DateTime today;
  final void Function(
    DateTime day,
    List<AgendaMassSlot> slots,
    List<AgendaProspect> updatedProspects,
  ) onSave;

  @override
  State<AgendaMassSchedule> createState() => _AgendaMassScheduleState();
}

class _AgendaMassScheduleState extends State<AgendaMassSchedule> {
  late List<AgendaProspect> _prospects = List.of(widget.prospects);
  final _selectedIds = <String>{};
  final _slots = <String, AgendaMassSlot>{};
  final _noteCtrls = <String, TextEditingController>{};

  late DateTime _month =
      DateTime(widget.today.year, widget.today.month);
  late DateTime _selectedDay = AgendaDate.dateOnly(widget.today);

  int _tab = 1; // Sin Agendar por defecto
  String _query = '';
  String? _groupFilter;
  String? _productFilter;
  AgendaProspectStatus? _statusFilter;
  final _searchCtrl = TextEditingController();
  final _clientScrollCtrl = ScrollController();
  final _slotsScrollCtrl = ScrollController();

  @override
  void didUpdateWidget(covariant AgendaMassSchedule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.prospects != widget.prospects) {
      _prospects = List.of(widget.prospects);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _clientScrollCtrl.dispose();
    _slotsScrollCtrl.dispose();
    for (final c in _noteCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _groups =>
      _prospects.map((p) => p.economicGroup).where((e) => e.isNotEmpty).toSet().toList()
        ..sort();

  List<String> get _products =>
      _prospects.map((p) => p.product).where((e) => e.isNotEmpty).toSet().toList()
        ..sort();

  List<AgendaProspect> get _filtered {
    return _prospects.where((p) {
      if (_tab == 1 && p.status != AgendaProspectStatus.sinAgendar) {
        return false;
      }
      if (_tab == 2 && p.status != AgendaProspectStatus.agendado) {
        return false;
      }
      if (_groupFilter != null && p.economicGroup != _groupFilter) return false;
      if (_productFilter != null && p.product != _productFilter) return false;
      if (_statusFilter != null && p.status != _statusFilter) return false;
      if (_query.trim().isEmpty) return true;
      return matchesClientSearch(_query, name: p.name, id: p.rif) ||
          foldSearch(p.contact).contains(foldSearch(_query));
    }).toList();
  }

  Set<DateTime> get _markedDays {
    final days = <DateTime>{};
    for (final e in widget.events) {
      days.add(AgendaDate.dateOnly(e.start));
    }
    return days;
  }

  int get _sinAgendar =>
      _prospects.where((p) => p.status == AgendaProspectStatus.sinAgendar).length;
  int get _agendados =>
      _prospects.where((p) => p.status == AgendaProspectStatus.agendado).length;

  void _toggle(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        _slots.remove(id);
        _noteCtrls.remove(id)?.dispose();
      } else {
        _selectedIds.add(id);
        final hour = 9 + (_selectedIds.length - 1);
        _slots[id] = AgendaMassSlot(
          prospectId: id,
          hour: hour.clamp(8, 16),
        );
        _noteCtrls[id] = TextEditingController();
      }
    });
  }

  void _resetSelection() {
    _selectedIds.clear();
    _slots.clear();
    for (final c in _noteCtrls.values) {
      c.dispose();
    }
    _noteCtrls.clear();
  }

  void _clearSelection() {
    setState(_resetSelection);
  }

  void _save() {
    if (_selectedIds.isEmpty) return;
    final slots = [
      for (final id in _selectedIds)
        (_slots[id] ?? AgendaMassSlot(prospectId: id, hour: 9)).copyWith(
          notes: _noteCtrls[id]?.text.trim() ?? '',
        ),
    ];
    final updated = [
      for (final p in _prospects)
        _selectedIds.contains(p.id)
            ? p.copyWith(status: AgendaProspectStatus.agendado)
            : p,
    ];
    widget.onSave(_selectedDay, slots, updated);
    setState(() {
      _prospects = updated;
      _resetSelection();
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filtered = _filtered;
    final selectedProspects =
        _prospects.where((p) => _selectedIds.contains(p.id)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _filtersBar(context),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final stacked = c.maxWidth < 1100;
              final list = _clientList(context, filtered);
              final workspace = _workspace(context, selectedProspects);
              if (stacked) {
                return ListView(
                  children: [
                    SizedBox(height: 420, child: list),
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(height: 520, child: workspace),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 420, child: list),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(child: workspace),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _footer(context, textTheme),
      ],
    );
  }

  int get _filterActiveCount =>
      (_groupFilter != null ? 1 : 0) +
      (_productFilter != null ? 1 : 0) +
      (_statusFilter != null ? 1 : 0);

  Widget _filtersBar(BuildContext context) {
    return AppFilterBar(
      layout: AppFilterBarLayout.toolbar,
      activeCount: _filterActiveCount,
      fieldWidth: 200,
      onClear: () => setState(() {
        _groupFilter = null;
        _productFilter = null;
        _statusFilter = null;
        _query = '';
        _searchCtrl.clear();
      }),
      children: [
        AppFilterSelect<String>(
          label: 'Grupo económico',
          value: _groupFilter,
          items: [
            for (final g in _groups)
              DropdownMenuItem(value: g, child: Text(g)),
          ],
          onChanged: (v) => setState(() => _groupFilter = v),
        ),
        AppFilterSelect<String>(
          label: 'Acción comercial',
          value: _productFilter,
          items: [
            for (final p in _products)
              DropdownMenuItem(value: p, child: Text(p)),
          ],
          onChanged: (v) => setState(() => _productFilter = v),
        ),
        AppFilterSelect<AgendaProspectStatus>(
          label: 'Estatus',
          value: _statusFilter,
          items: [
            for (final s in AgendaProspectStatus.values)
              DropdownMenuItem(value: s, child: Text(s.label)),
          ],
          onChanged: (v) => setState(() => _statusFilter = v),
        ),
      ],
    );
  }

  Widget _clientList(BuildContext context, List<AgendaProspect> rows) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.borderMd,
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Mis clientes para agendar (${_prospects.length})',
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.primaryDeep,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppSearchField(
              hint: 'Nombre, RIF o contacto',
              controller: _searchCtrl,
              width: null,
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: AppSpacing.md),
            AppSectionTabs(
              labels: [
                'Todos (${_prospects.length})',
                'Sin Agendar ($_sinAgendar)',
                'Agendados ($_agendados)',
              ],
              selectedIndex: _tab,
              onSelected: (i) => setState(() => _tab = i),
            ),
            const Divider(height: AppSpacing.xl),
            Expanded(
              child: rows.isEmpty
                  ? Center(
                      child: Text(
                        'Sin clientes en este filtro',
                        style: textTheme.bodySmall,
                      ),
                    )
                  : ScrollbarTheme(
                      data: ScrollbarTheme.of(context).copyWith(
                        thumbVisibility: const WidgetStatePropertyAll(true),
                        trackVisibility: const WidgetStatePropertyAll(true),
                        thickness: const WidgetStatePropertyAll(10),
                        radius: const Radius.circular(8),
                        crossAxisMargin: 2,
                        mainAxisMargin: 4,
                      ),
                      child: Scrollbar(
                        controller: _clientScrollCtrl,
                        interactive: true,
                        child: ListView.separated(
                          controller: _clientScrollCtrl,
                          padding: const EdgeInsets.only(right: 14),
                          itemCount: rows.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final p = rows[i];
                            final checked = _selectedIds.contains(p.id);
                            return CheckboxListTile(
                              value: checked,
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity:
                                  ListTileControlAffinity.leading,
                              onChanged: p.status ==
                                          AgendaProspectStatus.agendado &&
                                      !checked
                                  ? null
                                  : (_) => _toggle(p.id),
                              title: Text(
                                p.name,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${p.rif} · Última gestión ${p.lastManagementDate}',
                                style: textTheme.bodySmall,
                              ),
                              secondary: _StatusPill(status: p.status),
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _workspace(
    BuildContext context,
    List<AgendaProspect> selected,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.borderMd,
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Clientes seleccionados (${selected.length})',
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.primaryDeep,
                    ),
                  ),
                ),
                if (selected.isNotEmpty)
                  AppTextButton(
                    label: 'Limpiar selección',
                    onPressed: _clearSelection,
                  ),
              ],
            ),
            if (selected.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text(
                  'Selecciona clientes a la izquierda para agendar visitas.',
                  style: textTheme.bodySmall,
                ),
              )
            else
              _selectionSummary(context, selected),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Agendar visitas',
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.primaryDeep,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: LayoutBuilder(
                builder: (context, c) {
                  final cal = AppMonthCalendar(
                    month: _month,
                    selectedDay: _selectedDay,
                    today: widget.today,
                    markedDays: _markedDays,
                    onPrevMonth: () => setState(() {
                      _month = DateTime(_month.year, _month.month - 1);
                    }),
                    onNextMonth: () => setState(() {
                      _month = DateTime(_month.year, _month.month + 1);
                    }),
                    onSelectDay: (d) => setState(() {
                      _selectedDay = d;
                      _month = DateTime(d.year, d.month);
                    }),
                  );
                  final dayPanel = _daySlots(context, selected);
                  if (c.maxWidth < 640) {
                    return ListView(
                      children: [
                        SizedBox(height: 320, child: cal),
                        const SizedBox(height: AppSpacing.lg),
                        SizedBox(height: 360, child: dayPanel),
                      ],
                    );
                  }
                  // Layout original: mes | horarios, estirados al alto disponible.
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(width: 300, child: cal),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(child: dayPanel),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Resumen fijo + lista en popover (no empuja ni aplastá el calendario).
  Widget _selectionSummary(
    BuildContext context,
    List<AgendaProspect> selected,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final preview = selected.take(2).map((p) => p.name).join(', ');
    final more = selected.length - 2;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: AppRadii.borderMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            const Icon(Icons.group_outlined, size: 18, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                more > 0
                    ? '$preview y $more más'
                    : preview,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            MenuAnchor(
              alignmentOffset: const Offset(0, 4),
              style: MenuStyle(
                backgroundColor:
                    const WidgetStatePropertyAll(AppColors.surface),
                elevation: const WidgetStatePropertyAll(6),
                shape: WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: AppRadii.borderMd,
                    side: const BorderSide(color: AppColors.border),
                  ),
                ),
                padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                maximumSize: const WidgetStatePropertyAll(Size(360, 280)),
              ),
              menuChildren: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: Text(
                    'Selección (${selected.length})',
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.primaryDeep,
                    ),
                  ),
                ),
                const Divider(height: 1),
                SizedBox(
                  width: 320,
                  height: 220,
                  child: ListView(
                    primary: false,
                    padding: EdgeInsets.zero,
                    children: [
                      for (final p in selected)
                        ListTile(
                          dense: true,
                          title: Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: p.rif.isEmpty
                              ? null
                              : Text(p.rif, maxLines: 1),
                          trailing: IconButton(
                            tooltip: 'Quitar',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => _toggle(p.id),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              builder: (context, controller, _) {
                return AppTextButton(
                  label: controller.isOpen ? 'Ocultar lista' : 'Ver lista',
                  onPressed: () {
                    if (controller.isOpen) {
                      controller.close();
                    } else {
                      controller.open();
                    }
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _daySlots(BuildContext context, List<AgendaProspect> selected) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AgendaDate.longDate(_selectedDay),
          style: textTheme.titleSmall,
        ),
        const SizedBox(height: AppSpacing.md),
        if (selected.isEmpty)
          Text(
            'Elige al menos un cliente.',
            style: textTheme.bodySmall,
          )
        else
          Expanded(
            child: Scrollbar(
              controller: _slotsScrollCtrl,
              thumbVisibility: true,
              child: ListView.separated(
                controller: _slotsScrollCtrl,
                padding: const EdgeInsets.only(right: 10, bottom: AppSpacing.md),
                itemCount: selected.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, i) {
                  final p = selected[i];
                  final slot = _slots[p.id] ??
                      AgendaMassSlot(prospectId: p.id, hour: 9);
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: AppRadii.borderMd,
                      color: AppColors.surfaceAlt,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            p.name,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppSelectField<int>(
                            label: 'Hora',
                            value: slot.hour,
                            items: [
                              for (final h in AgendaDate.hours)
                                DropdownMenuItem(
                                  value: h,
                                  child: Text(AgendaDate.hourLabel(h)),
                                ),
                            ],
                            onChanged: (h) {
                              if (h == null) return;
                              setState(() {
                                _slots[p.id] = slot.copyWith(hour: h);
                              });
                            },
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppTextField(
                            label: 'Notas (opcional)',
                            hint: 'Agregar notas…',
                            controller: _noteCtrls[p.id],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _footer(BuildContext context, TextTheme textTheme) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadii.borderMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: AppSpacing.xl,
                runSpacing: AppSpacing.sm,
                children: [
                  _kpi(textTheme, '${_prospects.length}', 'Clientes'),
                  _kpi(textTheme, '$_agendados', 'Visitas agendadas'),
                  _kpi(textTheme, '$_sinAgendar', 'Pendientes'),
                ],
              ),
            ),
            AppPrimaryButton(
              label: 'Guardar agenda',
              icon: Icons.save_outlined,
              onPressed: _selectedIds.isEmpty ? null : _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpi(TextTheme textTheme, String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            color: AppColors.primaryDeep,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(label, style: textTheme.bodySmall),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final AgendaProspectStatus status;

  @override
  Widget build(BuildContext context) {
    final agendado = status == AgendaProspectStatus.agendado;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: agendado ? AppColors.statusLogrado : AppColors.statusProspecto,
        borderRadius: AppRadii.borderMd,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
      ),
    );
  }
}

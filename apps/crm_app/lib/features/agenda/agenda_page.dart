import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../data/crm_api_scope.dart';
import '../../data/repositories/agenda_app_repository.dart';
import '../../data/repositories/catalog_app_repository.dart';

/// Agenda: calendario semanal + agendado masivo (API visitas-mensuales).
class AgendaPage extends StatefulWidget {
  const AgendaPage({
    super.key,
    this.initialState = AgendaUiState.agendaDefault,
    this.initialMode = AgendaViewMode.semana,
    this.now,
    this.initialEvents,
    this.initialProspects,
  });

  final AgendaUiState initialState;
  final AgendaViewMode initialMode;

  /// Inyectable para tests.
  final DateTime? now;

  /// Eventos/prospectos inyectados (solo tests). Producción → API.
  final List<AgendaEvent>? initialEvents;
  final List<AgendaProspect>? initialProspects;

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  late final DateTime _today =
      AgendaDate.dateOnly(widget.now ?? DateTime.now());
  late DateTime _weekStart = AgendaDate.weekStart(_today);
  late DateTime _selectedDay = _today;
  List<AgendaEvent> _events = const [];
  List<AgendaProspect> _prospects = const [];
  late AgendaUiState _state = widget.initialState;
  late AgendaViewMode _mode = widget.initialMode;
  int _draftHour = 9;
  AgendaEvent? _editing;
  int _idSeq = 100;
  bool _loading = true;
  String? _error;
  bool _started = false;

  bool get _useInjected =>
      widget.initialEvents != null || widget.initialProspects != null;

  List<AgendaEvent> get _dayEvents {
    final day = [
      for (final e in _events)
        if (e.isSameDay(_selectedDay)) e,
    ]..sort((a, b) => a.start.compareTo(b.start));
    return day;
  }

  AgendaAppRepository? _repoOrNull() {
    final container = CrmApiScope.maybeOf(context);
    if (container == null) return null;
    return AgendaAppRepository(container);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    if (_useInjected) {
      final events = widget.initialEvents ?? const <AgendaEvent>[];
      final prospects = widget.initialProspects ?? const <AgendaProspect>[];
      if (!mounted) return;
      setState(() {
        _events = List.of(events);
        _prospects = List.of(prospects);
        // Siempre arrancar / quedarse en el día seleccionado (hoy al abrir).
        // No saltar a la primera cita de otro día.
        _loading = false;
      });
      return;
    }

    final repo = _repoOrNull();
    if (repo == null) {
      if (!mounted) return;
      setState(() {
        _error = 'Sin conexión API';
        _events = const [];
        _prospects = const [];
        _loading = false;
      });
      return;
    }

    final result = await repo.listEvents(around: _today);
    if (!mounted) return;

    List<AgendaProspect> prospects = const [];
    final container = CrmApiScope.maybeOf(context);
    if (container != null) {
      final grupos = await CatalogAppRepository(container).grupos();
      grupos.when(
        ok: (items) {
          prospects = [
            for (final g in items)
              AgendaProspect(
                id: g.id,
                name: g.label,
                rif: g.id,
                lastManagementDate: '',
                status: AgendaProspectStatus.sinAgendar,
                economicGroup: g.id,
              ),
          ];
        },
        err: (_) {},
      );
    }

    result.when(
      ok: (events) {
        setState(() {
          _events = events;
          _prospects = prospects;
          // Mantener día actual / seleccionado: las citas del panel son
          // solo las de `_selectedDay` vía `_dayEvents`.
          _loading = false;
        });
      },
      err: (e) {
        setState(() {
          _error = e.toString();
          _events = const [];
          _prospects = prospects;
          _loading = false;
        });
      },
    );
  }

  List<AppSearchableOption<String>> get _clientOptions {
    final byName = <String, AppSearchableOption<String>>{};
    for (final p in _prospects) {
      byName[p.name] = AppSearchableOption(
        value: p.economicGroup.isNotEmpty ? p.economicGroup : p.name,
        label: p.name,
        subtitle: p.rif,
      );
    }
    for (final e in _events) {
      byName.putIfAbsent(
        e.clientName,
        () => AppSearchableOption(
          value: e.codGrupo?.isNotEmpty == true ? e.codGrupo! : e.clientName,
          label: e.clientName,
        ),
      );
    }
    final list = byName.values.toList()
      ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    return list;
  }

  void _openReserve({DateTime? day, int? hour}) {
    setState(() {
      if (day != null) _selectedDay = AgendaDate.dateOnly(day);
      _draftHour = hour ?? 9;
      _editing = null;
      _state = AgendaUiState.agendaReserve;
    });
  }

  void _openEdit(AgendaEvent event) {
    setState(() {
      _selectedDay = AgendaDate.dateOnly(event.start);
      _weekStart = AgendaDate.weekStart(_selectedDay);
      _draftHour = event.start.hour;
      _editing = event;
      _state = AgendaUiState.agendaReserve;
      _mode = AgendaViewMode.semana;
    });
  }

  void _closeReserve() => setState(() {
        _state = AgendaUiState.agendaDefault;
        _editing = null;
      });

  bool _hasSlotConflict(DateTime start, {String? excludeId}) {
    final day = AgendaDate.dateOnly(start);
    return _events.any(
      (e) =>
          e.id != excludeId &&
          e.isSameDay(day) &&
          e.startsAtHour(start.hour),
    );
  }

  Future<void> _addEvent(AgendaEventDraft draft) async {
    if (_hasSlotConflict(draft.start)) {
      setState(() {
        _error =
            'Ya existe una cita a las ${AgendaDate.hourLabel(draft.start.hour)}. Elige otra hora.';
      });
      return;
    }

    if (_useInjected) {
      setState(() {
        _events = [
          ..._events,
          AgendaEvent(
            id: 'n${_idSeq++}',
            start: draft.start,
            end: draft.end,
            clientName: draft.clientName,
            topic: draft.topic,
            notes: draft.notes,
            codGrupo: draft.clientName.trim(),
          ),
        ];
        _selectedDay = AgendaDate.dateOnly(draft.start);
        _weekStart = AgendaDate.weekStart(_selectedDay);
        _state = AgendaUiState.agendaDefault;
        _editing = null;
        _error = null;
      });
      return;
    }

    setState(() => _loading = true);
    final repo = _repoOrNull();
    if (repo == null) {
      setState(() {
        _error = 'Sin conexión API';
        _loading = false;
      });
      return;
    }
    final result = await repo.createEvent(draft);
    if (!mounted) return;
    result.when(
      ok: (event) {
        setState(() {
          _events = [..._events, event];
          _selectedDay = AgendaDate.dateOnly(event.start);
          _weekStart = AgendaDate.weekStart(_selectedDay);
          _state = AgendaUiState.agendaDefault;
          _editing = null;
          _loading = false;
        });
      },
      err: (e) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      },
    );
  }

  Future<void> _saveEvent(AgendaEventDraft draft) async {
    final editing = _editing;
    if (editing == null) {
      await _addEvent(draft);
      return;
    }

    if (_hasSlotConflict(draft.start, excludeId: editing.id)) {
      setState(() {
        _error =
            'Ya existe una cita a las ${AgendaDate.hourLabel(draft.start.hour)}. Elige otra hora.';
      });
      return;
    }

    if (_useInjected) {
      setState(() {
        _events = [
          for (final e in _events)
            if (e.id == editing.id)
              e.copyWith(
                start: draft.start,
                end: draft.end,
                clientName: draft.clientName,
                topic: draft.topic,
                notes: draft.notes,
                codGrupo: draft.clientName.trim(),
              )
            else
              e,
        ];
        _selectedDay = AgendaDate.dateOnly(draft.start);
        _weekStart = AgendaDate.weekStart(_selectedDay);
        _state = AgendaUiState.agendaDefault;
        _editing = null;
      });
      return;
    }

    setState(() => _loading = true);
    final repo = _repoOrNull();
    if (repo == null) {
      setState(() {
        _error = 'Sin conexión API';
        _loading = false;
      });
      return;
    }
    final result = await repo.updateEvent(editing, draft);
    if (!mounted) return;
    result.when(
      ok: (updated) {
        setState(() {
          _events = [
            for (final e in _events)
              if (e.id == editing.id) updated else e,
          ];
          _selectedDay = AgendaDate.dateOnly(updated.start);
          _weekStart = AgendaDate.weekStart(_selectedDay);
          _state = AgendaUiState.agendaDefault;
          _editing = null;
          _loading = false;
          _error = null;
        });
      },
      err: (e) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      },
    );
  }

  Future<void> _moveEvent(AgendaEvent event, DateTime day, int hour) async {
    final duration = event.end.difference(event.start);
    final start =
        DateTime(day.year, day.month, day.day, hour, event.start.minute);
    final end = start.add(duration);
    final clash = _events.any(
      (e) => e.id != event.id && e.isSameDay(day) && e.startsAtHour(hour),
    );
    if (clash) {
      setState(() {
        _error =
            'Ya existe una cita a las ${AgendaDate.hourLabel(hour)}. No se puede mover aquí.';
      });
      return;
    }

    final previous = [..._events];
    final optimistic = event.copyWith(start: start, end: end);
    setState(() {
      _events = [
        for (final e in _events)
          if (e.id == event.id) optimistic else e,
      ];
      _selectedDay = AgendaDate.dateOnly(day);
    });

    if (_useInjected) return;

    final repo = _repoOrNull();
    if (repo == null) {
      setState(() {
        _events = previous;
        _error = 'Sin conexión API';
      });
      return;
    }
    final result = await repo.moveEvent(event, start, end);
    if (!mounted) return;
    result.when(
      ok: (updated) {
        setState(() {
          _events = [
            for (final e in _events)
              if (e.id == event.id) updated else e,
          ];
          _error = null;
        });
      },
      err: (e) {
        setState(() {
          _events = previous;
          _error = e.toString();
        });
      },
    );
  }

  Future<void> _saveMass(
    DateTime day,
    List<AgendaMassSlot> slots,
    List<AgendaProspect> updated,
  ) async {
    if (_useInjected) {
      final byId = {for (final p in updated) p.id: p};
      final created = <AgendaEvent>[
        for (final s in slots)
          AgendaEvent(
            id: 'n${_idSeq++}',
            start: DateTime(day.year, day.month, day.day, s.hour),
            end: DateTime(day.year, day.month, day.day, s.hour)
                .add(const Duration(hours: 1)),
            clientName: byId[s.prospectId]?.name ?? s.prospectId,
            topic: 'Visita comercial',
            notes: s.notes,
            codGrupo: byId[s.prospectId]?.economicGroup,
          ),
      ];
      setState(() {
        _events = [..._events, ...created];
        _prospects = updated;
        _selectedDay = AgendaDate.dateOnly(day);
        _weekStart = AgendaDate.weekStart(_selectedDay);
        _mode = AgendaViewMode.semana;
        _state = AgendaUiState.agendaDefault;
        _editing = null;
      });
      return;
    }

    setState(() => _loading = true);
    final repo = _repoOrNull();
    if (repo == null) {
      setState(() {
        _error = 'Sin conexión API';
        _loading = false;
      });
      return;
    }
    final result = await repo.createMass(day, slots, updated);
    if (!mounted) return;
    if (result.isError) {
      setState(() {
        _error = result.errorOrNull.toString();
        _loading = false;
      });
      return;
    }

    await _reload();
    if (!mounted) return;
    setState(() {
      _prospects = updated;
      _selectedDay = AgendaDate.dateOnly(day);
      _weekStart = AgendaDate.weekStart(_selectedDay);
      _mode = AgendaViewMode.semana;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reserve = _state == AgendaUiState.agendaReserve;

    return Stack(
      children: [
        CrmPageFrame(
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CrmPageTitle(),
              const SizedBox(height: AppSpacing.md),
              CrmPageToolbar(
                title: 'Agenda',
                actions: [
                  AppSectionTabs(
                    labels: const ['Calendario', 'Agendar masivo'],
                    selectedIndex: _mode == AgendaViewMode.semana ? 0 : 1,
                    onSelected: (i) => setState(() {
                      _mode = i == 0
                          ? AgendaViewMode.semana
                          : AgendaViewMode.masiva;
                      _state = AgendaUiState.agendaDefault;
                      _editing = null;
                    }),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _error!,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
          child: _loading
              ? const CrmLoading(message: 'Cargando agenda…')
              : _mode == AgendaViewMode.masiva
                  ? AgendaMassSchedule(
                      prospects: _prospects,
                      events: _events,
                      today: _today,
                      onSave: _saveMass,
                    )
                  : _weekBody(context),
        ),
        if (reserve && _mode == AgendaViewMode.semana)
          Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            child: AgendaReservePanel(
              key: ValueKey(_editing?.id ?? 'new-$_draftHour-$_selectedDay'),
              initialDay: _selectedDay,
              initialHour: _draftHour,
              editingEvent: _editing,
              clients: _clientOptions,
              existingEvents: _events,
              onClose: _closeReserve,
              onConfirm: _saveEvent,
            ),
          ),
      ],
    );
  }

  Widget _weekBody(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final day = AgendaDayCard(
          date: _selectedDay,
          events: _dayEvents,
          onEventTap: _openEdit,
        );
        final week = AgendaWeekGrid(
          weekStart: _weekStart,
          selectedDay: _selectedDay,
          events: _events,
          today: _today,
          onPrevWeek: () => setState(() {
            _weekStart = _weekStart.subtract(const Duration(days: 7));
            _selectedDay = _weekStart;
          }),
          onNextWeek: () => setState(() {
            _weekStart = _weekStart.add(const Duration(days: 7));
            _selectedDay = _weekStart;
          }),
          onSelectDay: (d) => setState(() => _selectedDay = d),
          // CTA fijo arriba (fuera del scroll); el grid solo deja icono.
          onSchedule: null,
          onSlotTap: (d, h) => _openReserve(day: d, hour: h),
          onEventMoved: _moveEvent,
          onEventTap: _openEdit,
        );

        final weekScrollable = ScrollableTableHost(
          minWidth: 720,
          child: week,
        );
        final calendarBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: AppPrimaryButton(
                label: 'Agendar cita',
                icon: Icons.event_available,
                onPressed: () => _openReserve(day: _selectedDay, hour: 9),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(child: weekScrollable),
          ],
        );
        if (AppBreakpoints.isCompact(c.maxWidth) || c.maxWidth < 1000) {
          return ListView(
            children: [
              SizedBox(height: 260, child: day),
              const SizedBox(height: AppSpacing.md),
              SizedBox(height: 680, child: calendarBlock),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            day,
            const SizedBox(width: AppSpacing.md),
            Expanded(child: calendarBlock),
          ],
        );
      },
    );
  }
}

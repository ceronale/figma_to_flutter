import 'package:flutter/foundation.dart';
import 'package:ui/ui.dart';

import '../../data/repositories/agenda_app_repository.dart';

/// Estado y comandos de la Agenda (calendario semanal + agendado masivo).
class AgendaViewModel extends ChangeNotifier {
  AgendaViewModel({
    required AgendaDataSource agenda,
    DateTime? now,
    AgendaUiState initialState = AgendaUiState.agendaDefault,
    AgendaViewMode initialMode = AgendaViewMode.semana,
  })  : _agenda = agenda,
        today = AgendaDate.dateOnly(now ?? DateTime.now()),
        _state = initialState,
        _mode = initialMode {
    _weekStart = AgendaDate.weekStart(today);
    _selectedDay = today;
  }

  final AgendaDataSource _agenda;

  /// "Hoy" (reloj inyectable en tests).
  final DateTime today;

  late DateTime _weekStart;
  late DateTime _selectedDay;
  List<AgendaEvent> _events = const [];
  List<AgendaProspect> _prospects = const [];
  AgendaUiState _state;
  AgendaViewMode _mode;
  int _draftHour = 9;
  AgendaEvent? _editing;
  bool _loading = true;
  String? _error;

  DateTime get weekStart => _weekStart;
  DateTime get selectedDay => _selectedDay;
  List<AgendaEvent> get events => _events;
  List<AgendaProspect> get prospects => _prospects;
  AgendaUiState get state => _state;
  AgendaViewMode get mode => _mode;
  int get draftHour => _draftHour;
  AgendaEvent? get editing => _editing;
  bool get loading => _loading;
  String? get error => _error;

  bool get reserveOpen =>
      _state == AgendaUiState.agendaReserve && _mode == AgendaViewMode.semana;

  /// Citas del día seleccionado, ordenadas por hora.
  List<AgendaEvent> get dayEvents => [
        for (final e in _events)
          if (e.isSameDay(_selectedDay)) e,
      ]..sort((a, b) => a.start.compareTo(b.start));

  /// Clientes elegibles al reservar: prospectos + clientes de citas existentes.
  List<AppSearchableOption<String>> get clientOptions {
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
    return byName.values.toList()
      ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
  }

  Future<void> reload() async {
    _loading = true;
    _error = null;
    notifyListeners();

    final result = await _agenda.listEvents(around: today);
    final prospects = await _agenda.listProspects();

    _prospects = prospects.valueOrNull ?? const [];
    // Se mantiene el día seleccionado: el panel "Citas del día" solo lista
    // las de [selectedDay] (ver [dayEvents]).
    result.when(
      ok: (events) => _events = events,
      err: (e) {
        _error = e.toString();
        _events = const [];
      },
    );
    _loading = false;
    notifyListeners();
  }

  void setMode(AgendaViewMode mode) {
    _mode = mode;
    _state = AgendaUiState.agendaDefault;
    _editing = null;
    notifyListeners();
  }

  void selectDay(DateTime day) {
    _selectedDay = day;
    notifyListeners();
  }

  void previousWeek() {
    _weekStart = _weekStart.subtract(const Duration(days: 7));
    _selectedDay = _weekStart;
    notifyListeners();
  }

  void nextWeek() {
    _weekStart = _weekStart.add(const Duration(days: 7));
    _selectedDay = _weekStart;
    notifyListeners();
  }

  void openReserve({DateTime? day, int? hour}) {
    if (day != null) _selectedDay = AgendaDate.dateOnly(day);
    _draftHour = hour ?? 9;
    _editing = null;
    _state = AgendaUiState.agendaReserve;
    notifyListeners();
  }

  void openEdit(AgendaEvent event) {
    _selectedDay = AgendaDate.dateOnly(event.start);
    _weekStart = AgendaDate.weekStart(_selectedDay);
    _draftHour = event.start.hour;
    _editing = event;
    _state = AgendaUiState.agendaReserve;
    _mode = AgendaViewMode.semana;
    notifyListeners();
  }

  void closeReserve() {
    _state = AgendaUiState.agendaDefault;
    _editing = null;
    notifyListeners();
  }

  bool _hasSlotConflict(DateTime start, {String? excludeId}) {
    final day = AgendaDate.dateOnly(start);
    return _events.any(
      (e) =>
          e.id != excludeId &&
          e.isSameDay(day) &&
          e.startsAtHour(start.hour),
    );
  }

  void _showDay(DateTime day) {
    _selectedDay = AgendaDate.dateOnly(day);
    _weekStart = AgendaDate.weekStart(_selectedDay);
  }

  /// Crea la cita, o actualiza la que se está editando.
  Future<void> saveEvent(AgendaEventDraft draft) async {
    final editing = _editing;
    if (_hasSlotConflict(draft.start, excludeId: editing?.id)) {
      _error =
          'Ya existe una cita a las ${AgendaDate.hourLabel(draft.start.hour)}. Elige otra hora.';
      notifyListeners();
      return;
    }

    _loading = true;
    notifyListeners();

    final result = editing == null
        ? await _agenda.createEvent(draft)
        : await _agenda.updateEvent(editing, draft);
    result.when(
      ok: (saved) {
        _events = editing == null
            ? [..._events, saved]
            : [
                for (final e in _events)
                  if (e.id == editing.id) saved else e,
              ];
        _showDay(saved.start);
        _state = AgendaUiState.agendaDefault;
        _editing = null;
        _error = null;
      },
      err: (e) => _error = e.toString(),
    );
    _loading = false;
    notifyListeners();
  }

  /// Mueve una cita a otro día/hora (arrastrar). Optimista: si la API
  /// falla, se restaura la lista anterior.
  Future<void> moveEvent(AgendaEvent event, DateTime day, int hour) async {
    final duration = event.end.difference(event.start);
    final start =
        DateTime(day.year, day.month, day.day, hour, event.start.minute);
    final end = start.add(duration);
    final clash = _events.any(
      (e) => e.id != event.id && e.isSameDay(day) && e.startsAtHour(hour),
    );
    if (clash) {
      _error =
          'Ya existe una cita a las ${AgendaDate.hourLabel(hour)}. No se puede mover aquí.';
      notifyListeners();
      return;
    }

    final previous = [..._events];
    final optimistic = event.copyWith(start: start, end: end);
    _events = [
      for (final e in _events)
        if (e.id == event.id) optimistic else e,
    ];
    _selectedDay = AgendaDate.dateOnly(day);
    notifyListeners();

    final result = await _agenda.moveEvent(event, start, end);
    result.when(
      ok: (updated) {
        _events = [
          for (final e in _events)
            if (e.id == event.id) updated else e,
        ];
        _error = null;
      },
      err: (e) {
        _events = previous;
        _error = e.toString();
      },
    );
    notifyListeners();
  }

  /// Agendado masivo: crea las citas y vuelve al calendario semanal.
  Future<void> saveMass(
    DateTime day,
    List<AgendaMassSlot> slots,
    List<AgendaProspect> updated,
  ) async {
    _loading = true;
    notifyListeners();

    final result = await _agenda.createMass(day, slots, updated);
    if (result.isError) {
      _error = result.errorOrNull.toString();
      _loading = false;
      notifyListeners();
      return;
    }

    await reload();
    _prospects = updated;
    _showDay(day);
    _mode = AgendaViewMode.semana;
    _loading = false;
    notifyListeners();
  }
}

import 'package:flutter/foundation.dart';
import 'package:ui/ui.dart';

import '../../core/dispose_safe_notifier.dart';
import '../../core/feedback/api_error_presenter.dart';
import '../../core/feedback/feedback_messages.dart';
import '../../core/feedback/feedback_sink.dart';
import '../../data/repositories/agenda_app_repository.dart';

/// Estado y comandos de la Agenda (calendario semanal + agendado masivo).
class AgendaViewModel extends ChangeNotifier with DisposeSafeNotifier {
  AgendaViewModel({
    required AgendaDataSource agenda,
    DateTime? now,
    AgendaUiState initialState = AgendaUiState.agendaDefault,
    AgendaViewMode initialMode = AgendaViewMode.semana,
    FeedbackSink feedback = const SilentFeedbackSink(),
  })  : _agenda = agenda,
        _feedback = feedback,
        _fixedNow = now,
        today = AgendaDate.dateOnly(now ?? DateTime.now()),
        _state = initialState,
        _mode = initialMode {
    _weekStart = AgendaDate.weekStart(today);
    _selectedDay = today;
  }

  final AgendaDataSource _agenda;
  final FeedbackSink _feedback;

  final DateTime? _fixedNow;

  /// "Hoy" (reloj inyectable en tests).
  final DateTime today;

  /// Ahora mismo (reloj inyectable en tests).
  DateTime get now => _fixedNow ?? DateTime.now();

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
  String? _errorTitle;

  /// Guardado / movimiento en curso: ignora un segundo clic o arrastre.
  bool _saving = false;

  /// Última recarga pedida (descarta respuestas viejas).
  int _reloadSeq = 0;

  DateTime get weekStart => _weekStart;
  DateTime get selectedDay => _selectedDay;
  List<AgendaEvent> get events => _events;
  List<AgendaProspect> get prospects => _prospects;
  AgendaUiState get state => _state;
  AgendaViewMode get mode => _mode;
  int get draftHour => _draftHour;
  AgendaEvent? get editing => _editing;
  bool get loading => _loading;
  /// Falla al cargar el calendario (alerta con reintento). Los fallos de
  /// acciones (guardar, mover…) salen como toast, no aquí.
  String? get error => _error;
  String? get errorTitle => _errorTitle;

  void dismissError() {
    if (_error == null) return;
    _error = null;
    _errorTitle = null;
    notifyListeners();
  }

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
    _errorTitle = null;
    notifyListeners();

    final seq = ++_reloadSeq;
    final result = await _agenda.listEvents(around: today);
    final prospects = await _agenda.listProspects();
    if (seq != _reloadSeq) return; // llegó otra recarga más nueva

    _prospects = prospects.valueOrNull ?? const [];
    // Se mantiene el día seleccionado: el panel "Citas del día" solo lista
    // las de [selectedDay] (ver [dayEvents]).
    result.when(
      ok: (events) => _events = events,
      err: (e) {
        final m = ApiErrorPresenter.present(e);
        _errorTitle = 'No se pudo cargar la agenda';
        _error = m.message;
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

  /// Primera hora libre y no pasada de [day] (9 si no hay ninguna).
  int _firstFreeHour(DateTime day) {
    for (final h in AgendaDate.hours) {
      final start = DateTime(day.year, day.month, day.day, h);
      if (!AgendaDate.isPast(start, now) && !_hasSlotConflict(start)) return h;
    }
    return 9;
  }

  void openReserve({DateTime? day, int? hour}) {
    // Nunca se abre en un día pasado ni en fin de semana: salta al siguiente.
    final target = AgendaDate.nextBookableDay(day ?? _selectedDay, now);
    _selectedDay = target;
    _draftHour = (day == null || hour == null || target != AgendaDate.dateOnly(day))
        ? _firstFreeHour(target)
        : hour;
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
    if (_saving) return;
    _saving = true;
    try {
      await _saveEvent(draft);
    } finally {
      _saving = false;
    }
  }

  Future<void> _saveEvent(AgendaEventDraft draft) async {
    final editing = _editing;
    final moved = editing == null || !editing.start.isAtSameMomentAs(draft.start);
    if (moved && !AgendaDate.isBusinessDay(draft.start)) {
      _feedback.warning(
        'No se puede agendar sábados ni domingos.',
        title: 'Horario no válido',
      );
      return;
    }
    if (moved && AgendaDate.isPast(draft.start, now)) {
      _feedback.warning(
        'No se puede agendar en una fecha u hora que ya pasó.',
        title: 'Horario no válido',
      );
      return;
    }
    if (_hasSlotConflict(draft.start, excludeId: editing?.id)) {
      _feedback.warning(
        'Ya existe una cita a las ${AgendaDate.hourLabel(draft.start.hour)}. Elige otra hora.',
        title: 'Horario ocupado',
      );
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
        _feedback.success(
          '${saved.clientName} · ${AgendaDate.hourLabel(saved.start.hour)}',
          title: editing == null
              ? FeedbackMessages.eventCreatedTitle
              : FeedbackMessages.eventUpdatedTitle,
        );
      },
      err: (e) => _feedback.failure(
        e,
        fallback: editing == null
            ? 'No se pudo agendar la cita.'
            : 'No se pudo actualizar la cita.',
        onRetry: () => saveEvent(draft),
      ),
    );
    _loading = false;
    notifyListeners();
  }

  /// Mueve una cita a otro día/hora (arrastrar). Optimista: si la API
  /// falla, se restaura la lista anterior.
  Future<void> moveEvent(AgendaEvent event, DateTime day, int hour) async {
    if (_saving) return;
    _saving = true;
    try {
      await _moveEvent(event, day, hour);
    } finally {
      _saving = false;
    }
  }

  Future<void> _moveEvent(AgendaEvent event, DateTime day, int hour) async {
    final duration = event.end.difference(event.start);
    final start =
        DateTime(day.year, day.month, day.day, hour, event.start.minute);
    if (!AgendaDate.isBusinessDay(start)) {
      _feedback.warning(
        'No se puede mover una cita a sábado o domingo.',
        title: 'Horario no válido',
      );
      return;
    }
    if (AgendaDate.isPast(start, now)) {
      _feedback.warning(
        'No se puede mover una cita a una fecha u hora que ya pasó.',
        title: 'Horario no válido',
      );
      return;
    }
    final end = start.add(duration);
    final clash = _events.any(
      (e) => e.id != event.id && e.isSameDay(day) && e.startsAtHour(hour),
    );
    if (clash) {
      _feedback.warning(
        'Ya existe una cita a las ${AgendaDate.hourLabel(hour)}. No se puede mover aquí.',
        title: 'Horario ocupado',
      );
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
        _feedback.success(
          '${updated.clientName} · ${AgendaDate.hourLabel(updated.start.hour)}',
          title: FeedbackMessages.eventMovedTitle,
        );
      },
      err: (e) {
        _events = previous;
        _feedback.failure(
          e,
          fallback: 'No se pudo mover la cita. Volvió a su horario anterior.',
          onRetry: () => moveEvent(event, day, hour),
        );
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
    if (_saving) return;
    _saving = true;
    try {
      await _saveMass(day, slots, updated);
    } finally {
      _saving = false;
    }
  }

  /// Clave con la que el repositorio etiqueta la cita de un prospecto.
  static String _groupKey(AgendaProspect p) =>
      p.economicGroup.isNotEmpty ? p.economicGroup : p.rif;

  bool _massSlotDone(DateTime day, AgendaMassSlot s, AgendaProspect? p) {
    if (p == null) return false;
    final key = _groupKey(p);
    return _events.any(
      (e) =>
          e.isSameDay(day) &&
          e.startsAtHour(s.hour) &&
          (e.codGrupo?.isNotEmpty == true ? e.codGrupo! : e.clientName) == key,
    );
  }

  Future<void> _saveMass(
    DateTime day,
    List<AgendaMassSlot> slots,
    List<AgendaProspect> updated,
  ) async {
    // Antes de crear nada: nada de pasado, de horas repetidas en el lote ni de
    // horas ya ocupadas. Así el guardado no queda a medias por algo evitable.
    final problem = _massProblem(day, slots);
    if (problem != null) {
      _feedback.warning(problem, title: 'Horario no válido');
      return;
    }

    _loading = true;
    notifyListeners();

    final result = await _agenda.createMass(day, slots, updated);
    if (result.isError) {
      // Pudo crear algunas antes de fallar: se recarga y el reintento solo
      // envía las que faltan (si no, se duplicarían las ya creadas).
      await reload();
      final byId = {for (final p in updated) p.id: p};
      final remaining = [
        for (final s in slots)
          if (!_massSlotDone(day, s, byId[s.prospectId])) s,
      ];
      final done = slots.length - remaining.length;
      if (done > 0) {
        _feedback.warning(
          'Se agendaron $done de ${slots.length}. Reintenta para completar el resto.',
          title: 'Agendado parcial',
        );
      }
      _feedback.failure(
        result.errorOrNull,
        fallback: 'No se pudo completar el agendado masivo.',
        onRetry:
            remaining.isEmpty ? null : () => saveMass(day, remaining, updated),
      );
      _loading = false;
      notifyListeners();
      return;
    }

    await reload();
    _prospects = updated;
    _showDay(day);
    _mode = AgendaViewMode.semana;
    _loading = false;
    _feedback.success(
      FeedbackMessages.massCreated(slots.length),
      title: FeedbackMessages.massCreatedTitle,
    );
    notifyListeners();
  }

  String? _massProblem(DateTime day, List<AgendaMassSlot> slots) {
    if (!AgendaDate.isBusinessDay(day)) {
      return 'No se puede agendar sábados ni domingos.';
    }
    final hours = <int>{};
    for (final s in slots) {
      final start = DateTime(day.year, day.month, day.day, s.hour);
      if (AgendaDate.isPast(start, now)) {
        return 'No se puede agendar en una fecha u hora que ya pasó.';
      }
      if (!hours.add(s.hour)) {
        return 'Hay dos prospectos a las ${AgendaDate.hourLabel(s.hour)}. Asigna horas distintas.';
      }
      if (_hasSlotConflict(start)) {
        return 'Ya existe una cita a las ${AgendaDate.hourLabel(s.hour)}. Elige otra hora.';
      }
    }
    return null;
  }
}
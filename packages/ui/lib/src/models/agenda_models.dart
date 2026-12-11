enum AgendaUiState { agendaDefault, agendaReserve }

/// Modo dentro de la misma pantalla Agenda.
enum AgendaViewMode { semana, masiva }

/// Prospecto / cliente del pool para agendado masivo.
enum AgendaProspectStatus { sinAgendar, agendado }

extension AgendaProspectStatusLabel on AgendaProspectStatus {
  String get label => switch (this) {
        AgendaProspectStatus.sinAgendar => 'Sin Agendar',
        AgendaProspectStatus.agendado => 'Agendado',
      };
}

class AgendaProspect {
  const AgendaProspect({
    required this.id,
    required this.name,
    required this.rif,
    required this.lastManagementDate,
    required this.status,
    this.economicGroup = '',
    this.product = '',
    this.contact = '',
  });

  final String id;
  final String name;
  final String rif;
  final String lastManagementDate;
  final AgendaProspectStatus status;
  final String economicGroup;
  final String product;
  final String contact;

  AgendaProspect copyWith({AgendaProspectStatus? status}) {
    return AgendaProspect(
      id: id,
      name: name,
      rif: rif,
      lastManagementDate: lastManagementDate,
      status: status ?? this.status,
      economicGroup: economicGroup,
      product: product,
      contact: contact,
    );
  }
}

/// Borrador por cliente en el día (antes de Guardar Agenda).
class AgendaMassSlot {
  const AgendaMassSlot({
    required this.prospectId,
    required this.hour,
    this.topic = '',
  });

  final String prospectId;
  final int hour;

  /// Motivo de la visita (vacío = el predeterminado del repositorio).
  final String topic;

  AgendaMassSlot copyWith({int? hour, String? topic}) {
    return AgendaMassSlot(
      prospectId: prospectId,
      hour: hour ?? this.hour,
      topic: topic ?? this.topic,
    );
  }
}

/// Cita con fecha/hora real (calendario funcional).
class AgendaEvent {
  const AgendaEvent({
    required this.id,
    required this.start,
    required this.end,
    required this.clientName,
    required this.topic,
    this.notes = '',
    this.room,
    this.visitaId,
    this.codGrupo,
  });

  final String id;
  final DateTime start;
  final DateTime end;
  final String clientName;
  final String topic;
  final String notes;
  final String? room;

  /// idVisita en API (`visitas-mensuales`); null en seeds mock.
  final int? visitaId;

  /// Código de grupo económico persistido en API.
  final String? codGrupo;

  /// idVisita resuelto (campo o prefijo `v` del [id]).
  int? get resolvedVisitaId {
    if (visitaId != null) return visitaId;
    if (id.startsWith('v')) return int.tryParse(id.substring(1));
    return null;
  }

  String get startLabel =>
      '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}';

  String get endLabel =>
      '${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}';

  bool isSameDay(DateTime day) => AgendaDate.isSameDay(start, day);

  bool startsAtHour(int hour) => start.hour == hour;

  AgendaEvent copyWith({
    String? id,
    DateTime? start,
    DateTime? end,
    String? clientName,
    String? topic,
    String? notes,
    String? room,
    int? visitaId,
    String? codGrupo,
  }) {
    return AgendaEvent(
      id: id ?? this.id,
      start: start ?? this.start,
      end: end ?? this.end,
      clientName: clientName ?? this.clientName,
      topic: topic ?? this.topic,
      notes: notes ?? this.notes,
      room: room ?? this.room,
      visitaId: visitaId ?? this.visitaId,
      codGrupo: codGrupo ?? this.codGrupo,
    );
  }
}

/// Visita que se agenda al marcar una gestión como "Agendado por visitar".
/// El cliente, el grupo y el tema los resuelve la capa de datos.
class VisitSchedule {
  const VisitSchedule({required this.start});

  /// Fecha y hora de inicio (la visita dura una hora).
  final DateTime start;
}

/// Borrador del panel de reserva (antes de asignar id).
class AgendaEventDraft {
  const AgendaEventDraft({
    required this.start,
    required this.end,
    required this.clientName,
    required this.topic,
    this.notes = '',
  });

  final DateTime start;
  final DateTime end;
  final String clientName;
  final String topic;
  final String notes;
}

abstract final class AgendaDate {
  /// Horario laboral de la agenda (única fuente): primera y última hora
  /// reservable.
  static const firstHour = 8;
  static const lastHour = 16;
  static final hours = <int>[for (var h = firstHour; h <= lastHour; h++) h];

  static const _weekdaysShort = [
    'Lun',
    'Mar',
    'Mié',
    'Jue',
    'Vie',
    'Sáb',
    'Dom',
  ];

  static const _weekdaysLong = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  static const _months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Lunes a viernes (no se agenda sábados ni domingos).
  static bool isBusinessDay(DateTime d) =>
      d.weekday != DateTime.saturday && d.weekday != DateTime.sunday;

  /// Día en el que se puede agendar: laborable y no anterior a hoy.
  static bool isBookableDay(DateTime d, DateTime now) =>
      isBusinessDay(d) && !dateOnly(d).isBefore(dateOnly(now));

  /// Primer día agendable desde [from] (hoy o después, lunes a viernes).
  static DateTime nextBookableDay(DateTime from, DateTime now) {
    var d = dateOnly(from);
    final today = dateOnly(now);
    if (d.isBefore(today)) d = today;
    while (!isBusinessDay(d)) {
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return d;
  }

  /// [start] ya pasó respecto a [now] (un horario que ya empezó no se agenda).
  static bool isPast(DateTime start, DateTime now) => start.isBefore(now);

  /// Lunes 00:00 de la semana que contiene [d].
  static DateTime weekStart(DateTime d) {
    final day = dateOnly(d);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  static List<DateTime> weekDays(DateTime weekStartMonday) => [
        for (var i = 0; i < 7; i++) weekStartMonday.add(Duration(days: i)),
      ];

  static String hourLabel(int hour) =>
      '${hour.toString().padLeft(2, '0')}:00';

  static String dayHeader(DateTime d) =>
      '${_weekdaysShort[d.weekday - 1]} ${d.day}';

  static String longDate(DateTime d) =>
      '${_weekdaysLong[d.weekday - 1]} ${d.day} de ${_months[d.month - 1]} de ${d.year}';

  static String monthYear(DateTime weekStartMonday) {
    final mid = weekStartMonday.add(const Duration(days: 3));
    return monthTitle(mid);
  }

  static String monthTitle(DateTime anyDayInMonth) {
    final name = _months[anyDayInMonth.month - 1];
    final capped = '${name[0].toUpperCase()}${name.substring(1)}';
    return '$capped ${anyDayInMonth.year}';
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Celdas del mes (incluye días del mes anterior/siguiente para rellenar).
  static List<DateTime?> monthGrid(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = first.weekday - DateTime.monday; // 0..6
    final cells = <DateTime?>[
      for (var i = 0; i < leading; i++) null,
      for (var d = 1; d <= daysInMonth; d++) DateTime(month.year, month.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }
}

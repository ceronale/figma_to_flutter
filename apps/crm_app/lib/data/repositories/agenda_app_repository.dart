import 'package:crm_api/crm_api.dart';
import 'package:ui/ui.dart';

import '../data_defaults.dart';

/// Contrato de datos de la Agenda (citas + clientes agendables).
abstract interface class AgendaDataSource {
  Future<Result<List<AgendaEvent>>> listEvents({DateTime? around});

  /// Clientes/grupos agendables (dim-grupos-economicos).
  Future<Result<List<AgendaProspect>>> listProspects();

  Future<Result<AgendaEvent>> createEvent(AgendaEventDraft draft);

  Future<Result<AgendaEvent>> updateEvent(
    AgendaEvent existing,
    AgendaEventDraft draft,
  );

  /// Mueve una cita (drag) persistiendo la nueva fecha/hora.
  Future<Result<AgendaEvent>> moveEvent(
    AgendaEvent existing,
    DateTime start,
    DateTime end,
  );

  Future<Result<bool>> createMass(
    DateTime day,
    List<AgendaMassSlot> slots,
    List<AgendaProspect> prospects,
  );
}

/// Agenda: visitas-mensuales <-> [AgendaEvent] (codGrupo como etiqueta).
class AgendaAppRepository implements AgendaDataSource {
  AgendaAppRepository(this.container);

  final CrmApiContainer container;

  @override
  Future<Result<List<AgendaEvent>>> listEvents({DateTime? around}) async {
    final remote = await container.agendaRepository.listAllVisitas();
    if (remote.isError) return Err(remote.errorOrNull!);

    final grupoNom = await _grupoLabels();

    return Ok([
      for (final v in remote.valueOrNull!)
        if (v.fchHhVisita != null) _eventFromVisita(v, grupoNom: grupoNom),
    ]);
  }

  @override
  Future<Result<List<AgendaProspect>>> listProspects() async {
    final grupos = await container.catalogRepository.getGruposEconomicos();
    return grupos.when(
      ok: (items) => Ok([
        for (final g in items)
          AgendaProspect(
            id: g.id,
            name: g.label,
            rif: g.id,
            lastManagementDate: '',
            status: AgendaProspectStatus.sinAgendar,
            economicGroup: g.id,
          ),
      ]),
      err: Err.new,
    );
  }
  @override
  Future<Result<AgendaEvent>> createEvent(AgendaEventDraft draft) async {
    if (draft.clientName.trim().isEmpty) return const Err(_missingClient);
    // idVisita es global en la API. El listado solo trae las del oficial
    // actual, así que un contador tipo "max(mías)+1" (p.ej. 200) choca con
    // ids de otros oficiales → 409 y la cita nunca se guarda.
    final existing = await container.agendaRepository.listAllVisitas();
    final knownIds = <int>{};
    existing.when(
      ok: (items) {
        for (final v in items) {
          final id = v.idVisita;
          if (id != null) knownIds.add(id);
        }
      },
      err: (_) {},
    );

    final codGrupo = _codGrupoFromDraft(draft);
    final grupoNom = await _grupoLabels();
    final payloadBase = <String, dynamic>{
      'codGrupo': codGrupo,
      'indicAgenda': true,
      'idTipoContacto': DataDefaults.visitaIdTipoContacto,
      'fchHhVisita': _isoLocal(draft.start),
      'indicVisita': false,
      'fchActActualiz': DateTime.now().toIso8601String().split('T').first,
    };

    Object? lastError;
    for (var attempt = 0; attempt < 6; attempt++) {
      final idVisita = _allocateVisitaId(knownIds, attempt);
      knownIds.add(idVisita);
      final created = await container.agendaRepository.createVisita({
        ...payloadBase,
        'idVisita': idVisita,
      });
      if (created.isOk) {
        return Ok(
          _eventFromVisita(
            created.valueOrNull!,
            fallback: draft,
            grupoNom: grupoNom,
          ),
        );
      }
      lastError = created.errorOrNull;
      if (!_isVisitaIdConflict(lastError)) {
        return Err(lastError!);
      }
    }

    return Err(
      lastError ??
          const BusinessFailure(
            'No se pudo crear la visita (conflicto de idVisita)',
            code: 409,
          ),
    );
  }

  /// IDs time-based para no chocar con filas ajenas que el GET no lista.
  int _allocateVisitaId(Set<int> knownIds, int attempt) {
    var id = DateTime.now().microsecondsSinceEpoch & 0x7fffffff;
    id = (id + attempt * 9973) & 0x7fffffff;
    if (id < 10_000) id += 10_000;
    while (knownIds.contains(id)) {
      id = (id + 1) & 0x7fffffff;
      if (id < 10_000) id += 10_000;
    }
    return id;
  }

  bool _isVisitaIdConflict(Object? error) {
    if (error is! ApiException) return false;
    if (error.statusCode == 409) return true;
    return error.fieldErrors.any(
      (f) => (f.field ?? '').toLowerCase().contains('idvisita'),
    );
  }

  /// Actualiza fecha/hora/grupo vía PATCH visitas-mensuales/{id}.
  @override
  Future<Result<AgendaEvent>> updateEvent(
    AgendaEvent existing,
    AgendaEventDraft draft,
  ) async {
    if (draft.clientName.trim().isEmpty) return const Err(_missingClient);
    final id = existing.resolvedVisitaId;
    if (id == null) {
      return const Err(
        BusinessFailure(
          'La cita no tiene idVisita para actualizar',
          code: 422,
        ),
      );
    }

    final codGrupo = _codGrupoFromDraft(draft);
    final patched = await container.agendaRepository.patchVisita(id, {
      'fchHhVisita': _isoLocal(draft.start),
      'codGrupo': codGrupo,
      'indicAgenda': true,
    });
    final grupoNom = await _grupoLabels();

    return patched.when(
      ok: (v) => Ok(
        _eventFromVisita(
          v,
          fallback: draft,
          grupoNom: grupoNom,
          preserve: existing,
        ),
      ),
      err: Err.new,
    );
  }

  @override
  Future<Result<AgendaEvent>> moveEvent(
    AgendaEvent existing,
    DateTime start,
    DateTime end,
  ) {
    return updateEvent(
      existing,
      AgendaEventDraft(
        start: start,
        end: end,
        clientName: existing.codGrupo?.isNotEmpty == true
            ? existing.codGrupo!
            : existing.clientName,
        topic: existing.topic,
        notes: existing.notes,
      ),
    );
  }

  @override
  Future<Result<bool>> createMass(
    DateTime day,
    List<AgendaMassSlot> slots,
    List<AgendaProspect> prospects,
  ) async {
    final byId = {for (final p in prospects) p.id: p};
    for (final s in slots) {
      final p = byId[s.prospectId];
      final start = DateTime(day.year, day.month, day.day, s.hour);
      final draft = AgendaEventDraft(
        start: start,
        end: start.add(const Duration(hours: 1)),
        clientName: p?.economicGroup.isNotEmpty == true
            ? p!.economicGroup
            : (p?.rif ?? s.prospectId),
        topic: s.topic.trim().isNotEmpty
            ? s.topic.trim()
            : DataDefaults.visitaMasivaTopic,
      );
      final r = await createEvent(draft);
      if (r.isError) return Err(r.errorOrNull!);
    }
    return const Ok(true);
  }

  Future<Map<String, String>> _grupoLabels() async {
    final grupoNom = <String, String>{};
    final grupos = await container.catalogRepository.getGruposEconomicos();
    grupos.when(
      ok: (items) {
        for (final g in items) {
          if (g.id.isNotEmpty) grupoNom[g.id] = g.label;
        }
      },
      err: (_) {},
    );
    return grupoNom;
  }

  static const _missingClient =
      BusinessFailure('Selecciona un cliente para la cita', code: 422);

  String _codGrupoFromDraft(AgendaEventDraft draft) {
    final raw = draft.clientName.trim();
    return raw.length > 32 ? raw.substring(0, 32) : raw;
  }

  String _isoLocal(DateTime d) => d.toIso8601String().split('.').first;

  /// Parsea `fchHhVisita` como hora local (sin desplazar por UTC).
  DateTime? _parseVisitaLocal(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final s = raw.trim();
    final m = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})(?::(\d{2}))?',
    ).firstMatch(s);
    if (m != null) {
      return DateTime(
        int.parse(m[1]!),
        int.parse(m[2]!),
        int.parse(m[3]!),
        int.parse(m[4]!),
        int.parse(m[5]!),
        int.parse(m[6] ?? '0'),
      );
    }
    return DateTime.tryParse(s);
  }

  AgendaEvent _eventFromVisita(
    VisitaMensualDto v, {
    AgendaEventDraft? fallback,
    Map<String, String> grupoNom = const {},
    AgendaEvent? preserve,
  }) {
    final start = _parseVisitaLocal(v.fchHhVisita) ??
        fallback?.start ??
        preserve?.start ??
        DateTime.now();
    final end = fallback?.end ??
        preserve?.end ??
        start.add(const Duration(hours: 1));
    final cod = v.codGrupo ?? preserve?.codGrupo ?? '';
    final label = grupoNom[cod] ??
        fallback?.clientName ??
        preserve?.clientName ??
        (cod.isEmpty ? 'Grupo' : cod);
    final idVisita = v.idVisita ?? preserve?.visitaId;
    return AgendaEvent(
      id: idVisita != null
          ? 'v$idVisita'
          : (preserve?.id ?? 'v${start.millisecondsSinceEpoch}'),
      start: start,
      end: end,
      clientName: label,
      topic: fallback?.topic ??
          preserve?.topic ??
          ((v.indicVisita == true) ? 'Visita realizada' : 'Visita agendada'),
      notes: fallback?.notes ?? preserve?.notes ?? '',
      visitaId: idVisita,
      codGrupo: cod.isEmpty ? preserve?.codGrupo : cod,
    );
  }
}

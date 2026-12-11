import 'package:crm_api/crm_api.dart';
import 'package:crm_app/core/feedback/api_error_presenter.dart';
import 'package:crm_app/core/feedback/feedback_sink.dart';
import 'package:crm_app/data/app_dependencies.dart';
import 'package:crm_app/data/app_scope.dart';
import 'package:crm_app/data/repositories/agenda_app_repository.dart';
import 'package:crm_app/data/repositories/catalog_app_repository.dart';
import 'package:crm_app/data/repositories/oportunidades_app_repository.dart';
import 'package:crm_app/data/repositories/resumen_app_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:ui/ui.dart';

import 'status_samples.dart';

/// Gestiones en memoria (sin API). Reemplaza al repositorio real en tests.
class FakeOportunidades implements OportunidadesDataSource {
  FakeOportunidades([List<Opportunity> rows = const []]) : rows = [...rows];

  List<Opportunity> rows;

  /// Cuántas de las próximas cargas (`listActivos`/`listLogrados`) fallan.
  int failNextLoads = 0;

  /// Si no es null, la próxima escritura (crear/guardar) falla con este error.
  ApiException? failNextWrite;

  /// Si es true, el próximo detalle de cliente falla.
  bool failNextEnrich = false;

  /// Si no es null, indCliente responde un cliente con este codGrupo.
  String? clienteCodGrupo;

  /// Última gestión guardada (para verificar lo que envía la vista).
  Opportunity? lastSaved;

  /// Si es true, indCliente falla (red).
  bool failFind = false;

  /// Retraso artificial de cada carga y de cada escritura (carreras).
  Duration loadDelay = Duration.zero;
  Duration writeDelay = Duration.zero;

  /// Contadores para verificar que no hay envíos duplicados.
  int loadCalls = 0;
  int addCalls = 0;
  int saveCalls = 0;

  Err<T>? _writeFailure<T>() {
    final error = failNextWrite;
    if (error == null) return null;
    failNextWrite = null;
    return Err<T>(error);
  }

  Future<Result<List<Opportunity>>> _loadAsync(
    bool Function(Opportunity) keep,
  ) async {
    loadCalls++;
    if (loadDelay > Duration.zero) await Future<void>.delayed(loadDelay);
    return _load(keep);
  }

  Result<List<Opportunity>> _load(bool Function(Opportunity) keep) {
    if (failNextLoads > 0) {
      failNextLoads--;
      return const Err(NetworkFailure('Sin conexión'));
    }
    return Ok([
      for (final o in rows)
        if (keep(o)) o,
    ]);
  }

  @override
  Future<Result<List<Opportunity>>> listActivos() =>
      _loadAsync((o) => o.status.isActive);

  @override
  Future<Result<List<Opportunity>>> listLogrados() =>
      _loadAsync((o) => o.status.isWon);

  int _indexOf(Opportunity o) {
    final identity = rows.indexOf(o);
    if (identity >= 0) return identity;
    if (o.idReg != null) {
      final byReg = rows.indexWhere((r) => r.idReg == o.idReg);
      if (byReg >= 0) return byReg;
    }
    return rows.indexWhere(
      (r) => r.clientId == o.clientId && r.product == o.product,
    );
  }

  @override
  Future<Result<RegistroProspectoResult>> addProspecto(
    RegistroProspectoRequest request,
  ) async {
    addCalls++;
    if (writeDelay > Duration.zero) await Future<void>.delayed(writeDelay);
    final failure = _writeFailure<RegistroProspectoResult>();
    if (failure != null) return failure;
    rows = [
      Opportunity(
        campaignDate: '',
        clientName: request.nomClte ?? '',
        clientId: request.idClte,
        product: 'Acción ${request.idAccionComerc}',
        status: TestStatus.captacion,
        sector: '',
        economicGroup: '',
        lastManagementDate: '',
        companyContact: request.nomContacto ?? '',
        comments: request.coment ?? '',
      ),
      ...rows,
    ];
    return Ok(
      RegistroProspectoResult(
        clienteExistia: false,
        idReg: rows.length,
        idClte: request.idClte,
        nomClte: request.nomClte ?? '',
        idStatus: TestStatus.captacion.id,
      ),
    );
  }

  @override
  Future<Result<ClienteResumenDto?>> findCliente(String idClte) async {
    if (failFind) return const Err(NetworkFailure('Sin conexión'));
    final cod = clienteCodGrupo;
    if (cod == null) return const Ok(null);
    return Ok(ClienteResumenDto(idClte: idClte, nomClte: 'Cliente', codGrupo: cod));
  }

  @override
  Future<Result<Opportunity>> updateGestion(
    Opportunity updated, {
    Opportunity? before,
  }) async {
    saveCalls++;
    if (writeDelay > Duration.zero) await Future<void>.delayed(writeDelay);
    final failure = _writeFailure<Opportunity>();
    if (failure != null) return failure;
    final at = _indexOf(before ?? updated);
    if (at >= 0) rows = [...rows]..[at] = updated;
    lastSaved = updated;
    return Ok(updated);
  }

  @override
  Future<Result<bool>> updateGestionesBulk(
    List<Opportunity> bulk, {
    List<Opportunity>? beforeRows,
  }) async {
    final failure = _writeFailure<bool>();
    if (failure != null) return failure;
    final byKey = {for (final o in bulk) '${o.clientId}|${o.product}': o};
    rows = [for (final o in rows) byKey['${o.clientId}|${o.product}'] ?? o];
    return const Ok(true);
  }

  @override
  Future<Result<Opportunity>> enrichClientDetail(Opportunity base) async {
    if (failNextEnrich) {
      failNextEnrich = false;
      return const Err(NetworkFailure('sin red'));
    }
    return Ok(base);
  }
}

/// Catálogos dim-* fijos para tests.
class FakeCatalog implements CatalogDataSource {
  const FakeCatalog({
    this.accionLabels = const [],
    this.grupoLabels = const [],
    this.tipoContactoLabels = const [],
    this.statuses = TestStatus.all,
    this.failAcciones = false,
  });

  /// Simula la caída del catálogo de acciones (el resto responde).
  final bool failAcciones;

  final List<String> accionLabels;
  final List<String> grupoLabels;
  final List<String> tipoContactoLabels;
  final List<OpportunityStatus> statuses;

  static Result<List<DimItemDto>> _dims(List<String> labels) => Ok([
        for (var i = 0; i < labels.length; i++)
          DimItemDto(id: '${i + 1}', label: labels[i]),
      ]);

  @override
  Future<Result<List<DimItemDto>>> acciones() async => failAcciones
      ? const Err(NetworkFailure('sin red'))
      : _dims(accionLabels);

  @override
  Future<Result<List<DimItemDto>>> grupos() async => _dims(grupoLabels);

  @override
  Future<Result<List<DimItemDto>>> tiposContacto() async =>
      _dims(tipoContactoLabels);

  @override
  Future<Result<List<DimItemDto>>> status() async => Ok([
        for (final s in statuses) DimItemDto(id: '${s.id}', label: s.label),
      ]);

  @override
  Future<Result<List<DimItemDto>>> statusEspecificos() async => const Ok([]);

  @override
  Future<Result<List<StatusAccionTernaDto>>> statusAccionComercial() async =>
      const Ok([]);
}

/// Resumen fijo para tests.
class FakeResumen implements ResumenDataSource {
  FakeResumen(this.snapshot);

  final ResumenSnapshot snapshot;

  @override
  Future<Result<ResumenSnapshot>> load({String? periodo}) async =>
      Ok(snapshot);
}

/// Agenda en memoria (sin API).
class FakeAgenda implements AgendaDataSource {
  FakeAgenda({
    List<AgendaEvent> events = const [],
    List<AgendaProspect> prospects = const [],
  })  : events = [...events],
        prospects = [...prospects];

  List<AgendaEvent> events;
  List<AgendaProspect> prospects;
  int _seq = 100;

  /// Si no es null, la próxima operación de escritura falla con este error.
  ApiException? failNextWrite;

  /// Si es true, la próxima lectura de citas falla.
  bool failNextList = false;

  Err<T>? _writeFailure<T>() {
    final error = failNextWrite;
    if (error == null) return null;
    failNextWrite = null;
    return Err<T>(error);
  }

  @override
  Future<Result<List<AgendaEvent>>> listEvents({DateTime? around}) async {
    if (failNextList) {
      failNextList = false;
      return const Err(NetworkFailure('Sin conexión'));
    }
    return Ok([...events]);
  }

  @override
  Future<Result<List<AgendaProspect>>> listProspects() async =>
      Ok([...prospects]);

  @override
  Future<Result<AgendaEvent>> createEvent(AgendaEventDraft draft) async {
    final failure = _writeFailure<AgendaEvent>();
    if (failure != null) return failure;
    final event = AgendaEvent(
      id: 'n${_seq++}',
      start: draft.start,
      end: draft.end,
      clientName: draft.clientName,
      topic: draft.topic,
      notes: draft.notes,
      codGrupo: draft.clientName.trim(),
    );
    events = [...events, event];
    return Ok(event);
  }

  @override
  Future<Result<AgendaEvent>> updateEvent(
    AgendaEvent existing,
    AgendaEventDraft draft,
  ) async {
    final failure = _writeFailure<AgendaEvent>();
    if (failure != null) return failure;
    final updated = existing.copyWith(
      start: draft.start,
      end: draft.end,
      clientName: draft.clientName,
      topic: draft.topic,
      notes: draft.notes,
      codGrupo: draft.clientName.trim(),
    );
    events = [for (final e in events) e.id == existing.id ? updated : e];
    return Ok(updated);
  }

  @override
  Future<Result<AgendaEvent>> moveEvent(
    AgendaEvent existing,
    DateTime start,
    DateTime end,
  ) async {
    final failure = _writeFailure<AgendaEvent>();
    if (failure != null) return failure;
    final moved = existing.copyWith(start: start, end: end);
    events = [for (final e in events) e.id == existing.id ? moved : e];
    return Ok(moved);
  }

  @override
  Future<Result<bool>> createMass(
    DateTime day,
    List<AgendaMassSlot> slots,
    List<AgendaProspect> prospects,
  ) async {
    final failure = _writeFailure<bool>();
    if (failure != null) return failure;
    final byId = {for (final p in prospects) p.id: p};
    for (final s in slots) {
      final start = DateTime(day.year, day.month, day.day, s.hour);
      events = [
        ...events,
        AgendaEvent(
          id: 'n${_seq++}',
          start: start,
          end: start.add(const Duration(hours: 1)),
          clientName: byId[s.prospectId]?.name ?? s.prospectId,
          topic: s.topic.isNotEmpty ? s.topic : 'Visita comercial',
          codGrupo: byId[s.prospectId]?.economicGroup,
        ),
      ];
    }
    return const Ok(true);
  }
}

/// Registra los avisos que dispararía la app (sin pintar toasts).
class RecordingFeedbackSink implements FeedbackSink {
  final successes = <String>[];
  final warnings = <String>[];
  final errors = <String>[];
  final retries = <VoidCallback?>[];

  /// Último error mostrado (título + texto), si hubo.
  String? lastError;

  bool get isEmpty => successes.isEmpty && warnings.isEmpty && errors.isEmpty;

  @override
  void success(String message, {String? title}) =>
      successes.add(title == null ? message : '$title|$message');

  @override
  void warning(String message, {String? title}) =>
      warnings.add(title == null ? message : '$title|$message');

  @override
  void error(String message, {String? title, VoidCallback? onRetry}) {
    lastError = title == null ? message : '$title|$message';
    errors.add(lastError!);
    retries.add(onRetry);
  }

  @override
  void failure(Object? error, {String? fallback, VoidCallback? onRetry}) {
    final m = ApiErrorPresenter.present(error, fallback: fallback);
    this.error(m.message, title: m.title, onRetry: m.retryable ? onRetry : null);
  }
}

/// Dependencias de la app con datos en memoria.
AppDependencies fakeDependencies({
  FakeOportunidades? oportunidades,
  FakeAgenda? agenda,
  FakeCatalog catalog = const FakeCatalog(),
  ResumenDataSource? resumen,
  FeedbackSink? feedback,
}) {
  return AppDependencies(
    oportunidades: oportunidades ?? FakeOportunidades(),
    agenda: agenda ?? FakeAgenda(),
    resumen: resumen ??
        FakeResumen(
          const ResumenSnapshot(kpis: [], funnel: [], columns: []),
        ),
    catalog: catalog,
    session: const StaticSessionProvider(ConfigSessionProvider.demo),
    feedback: feedback ?? const SilentFeedbackSink(),
  );
}

/// Envuelve [child] con las dependencias falsas.
Widget withDependencies(AppDependencies deps, Widget child) =>
    AppScope(dependencies: deps, child: child);

import 'package:crm_api/crm_api.dart';
import 'package:flutter/foundation.dart';
import 'package:ui/ui.dart';

import '../../core/dispose_safe_notifier.dart';
import '../../core/feedback/api_error_presenter.dart';
import '../../core/feedback/feedback_messages.dart';
import '../../core/feedback/feedback_sink.dart';
import '../../data/data_defaults.dart';
import '../../data/mappers/seguimiento_mapper.dart';
import '../../data/repositories/agenda_app_repository.dart';
import '../../data/repositories/catalog_app_repository.dart';
import '../../data/repositories/oportunidades_app_repository.dart';

/// Presentation state + commands for Negocios activos (MVVM).
class NegociosActivosViewModel extends ChangeNotifier
    with DisposeSafeNotifier {
  NegociosActivosViewModel({
    required OportunidadesDataSource oportunidades,
    required CatalogDataSource catalog,
    required AgendaDataSource agenda,
    NegociosActivosUiState initialState = NegociosActivosUiState.listDefault,
    this.pageSize = 7,
    FeedbackSink feedback = const SilentFeedbackSink(),
  })  : _oportunidades = oportunidades,
        _catalog = catalog,
        _agenda = agenda,
        _feedback = feedback,
        _state = initialState;

  final OportunidadesDataSource _oportunidades;
  final CatalogDataSource _catalog;
  final AgendaDataSource _agenda;
  final FeedbackSink _feedback;
  final int pageSize;

  NegociosActivosUiState _state;
  List<Opportunity> _rows = const [];
  ClientDetailTab _tab = ClientDetailTab.informacion;
  int? _selectedIndex;
  OpportunityFilters _filters = const OpportunityFilters();
  String _searchQuery = '';
  bool _tableBusy = false;

  /// Guardado en curso (alta / gestión): ignora un segundo clic o envío.
  bool _saving = false;

  /// Número de la última recarga pedida; una respuesta de una anterior se
  /// descarta para que no pise datos más nuevos.
  int _reloadSeq = 0;
  bool _initialLoading = true;
  bool _loadError = false;
  String? _loadErrorTitle;
  String? _loadErrorMessage;
  String? _refreshError;
  bool _catalogsWarned = false;
  bool _showAddProspect = false;
  String? _prospectError;
  String? _prospectErrorTitle;
  String? _editError;
  String? _editErrorTitle;
  List<DateTime> _bookedSlots = const [];
  int _page = 1;
  AppSortState _sort = const AppSortState();
  List<DimItemDto> _accionesDim = const [];
  List<DimItemDto> _tiposContactoDim = const [];
  // Catálogos de estatus ya convertidos (se arman una sola vez al cargar).
  List<OpportunityStatus> _statusChoices = const [];
  List<StatusEspChoice> _statusEspChoices = const [];
  List<StatusTerna> _statusTernaChoices = const [];

  NegociosActivosUiState get state => _state;
  List<Opportunity> get rows => _rows;
  ClientDetailTab get tab => _tab;
  int? get selectedIndex => _selectedIndex;
  OpportunityFilters get filters => _filters;
  String get searchQuery => _searchQuery;
  bool get tableBusy => _tableBusy;
  bool get initialLoading => _initialLoading;
  bool get loadError => _loadError;

  /// Primera carga fallida (sin datos que mostrar): título + mensaje.
  String? get loadErrorTitle => _loadErrorTitle;
  String? get loadErrorMessage => _loadErrorMessage;

  /// Recarga fallida con datos ya visibles: se muestra una alerta y se
  /// conservan las filas anteriores.
  String? get refreshError => _refreshError;
  bool get showAddProspect => _showAddProspect;
  String? get prospectError => _prospectError;
  String? get prospectErrorTitle => _prospectErrorTitle;
  String? get editError => _editError;
  String? get editErrorTitle => _editErrorTitle;

  void dismissRefreshError() {
    if (_refreshError == null) return;
    _refreshError = null;
    notifyListeners();
  }

  void dismissProspectError() {
    if (_prospectError == null) return;
    _prospectError = null;
    _prospectErrorTitle = null;
    notifyListeners();
  }

  void dismissEditError() {
    if (_editError == null) return;
    _editError = null;
    _editErrorTitle = null;
    notifyListeners();
  }

  /// Inicios de citas ya agendadas (para deshabilitar horas ocupadas).
  List<DateTime> get bookedSlots => _bookedSlots;

  int get page => _page;
  AppSortState get sort => _sort;
  List<DimItemDto> get accionesDim => _accionesDim;
  List<DimItemDto> get tiposContactoDim => _tiposContactoDim;

  /// `dim-status` (selects y filtros).
  List<OpportunityStatus> get statusChoices => _statusChoices;

  /// `dim-status-especificos` (grupo de esp por estatus).
  List<StatusEspChoice> get statusEspChoices => _statusEspChoices;

  /// `dim-status-accion-comercial` completo (el panel filtra por acción).
  List<StatusTerna> get statusTernaChoices => _statusTernaChoices;

  /// Opciones de filtro: solo lo que hay en las filas activas cargadas
  /// (un catálogo completo ofrecería valores que nunca darían resultados).
  OpportunityFilterOptions get filterOptions =>
      OpportunityFilterOptions.fromRows(
        _rows.where((o) => o.status.isActive),
      );

  List<Opportunity> get filtered {
    return _rows.where((o) {
      if (!o.status.isActive) return false;
      if (!matchesClientSearch(
        _searchQuery,
        name: o.clientName,
        id: o.clientId,
      )) {
        return false;
      }
      return _filters.matches(o);
    }).toList();
  }

  List<Opportunity> get sortedFiltered => sortOpportunities(filtered, _sort);

  int get totalPages {
    final n = sortedFiltered.length;
    if (n == 0) return 1;
    return (n / pageSize).ceil();
  }

  List<Opportunity> get pageRows {
    final all = sortedFiltered;
    if (all.isEmpty) return const [];
    final page = _page.clamp(1, totalPages);
    final start = (page - 1) * pageSize;
    final end = (start + pageSize).clamp(0, all.length);
    if (start >= all.length) return const [];
    return all.sublist(start, end);
  }

  void setSort(AppSortState next) {
    _sort = next;
    _page = 1;
    notifyListeners();
  }

  Opportunity? get selected {
    if (_rows.isEmpty) return null;
    if (_selectedIndex != null &&
        _selectedIndex! >= 0 &&
        _selectedIndex! < _rows.length) {
      return _rows[_selectedIndex!];
    }
    return _rows.first;
  }

  List<Opportunity> get clientOpportunities {
    final s = selected;
    if (s == null) return const [];
    return _rows.where((r) => r.clientId == s.clientId).toList();
  }

  void setUi(NegociosActivosUiState s) {
    _state = s;
    notifyListeners();
  }

  void goPage(int page) {
    _page = page.clamp(1, totalPages);
    notifyListeners();
  }

  void onSearchChanged(String v) {
    _searchQuery = v;
    _page = 1;
    notifyListeners();
  }

  void clearFilters() {
    _filters = const OpportunityFilters();
    _page = 1;
    if (_state == NegociosActivosUiState.filtersExpanded) {
      _state = NegociosActivosUiState.listDefault;
    }
    notifyListeners();
  }

  void openEdit(Opportunity o) {
    final idx = _indexOfRow(o);
    _selectedIndex = idx >= 0 ? idx : null;
    _editError = null;
    _state = NegociosActivosUiState.editClient;
    notifyListeners();
    _loadBookedSlots();
  }

  Future<void> _loadBookedSlots() async {
    final result = await _agenda.listEvents();
    result.when(
      ok: (events) {
        _bookedSlots = [for (final e in events) e.start];
        notifyListeners();
      },
      // Sin la lista no se pueden marcar horas; el guardado revalida.
      err: (_) {},
    );
  }

  void setTab(ClientDetailTab tab) {
    _tab = tab;
    notifyListeners();
  }

  void closeAddProspect() {
    _showAddProspect = false;
    _prospectError = null;
    notifyListeners();
  }

  /// Lookup de cliente por cédula/RIF (API `GET /clientes?idClte=`).
  Future<AddProspectClientHint?> lookupProspectClient(String rawId) async {
    final id = normalizeIdClteForApi(rawId);
    if (id.isEmpty) return null;
    final result = await _oportunidades.findCliente(id);
    return result.when(
      ok: (c) {
        if (c == null) return null;
        return AddProspectClientHint(
          clientId: c.idClte ?? id,
          clientName: c.nomClte ?? '',
          exists: true,
          codGrupo: c.codGrupo,
        );
      },
      // No se pudo validar: no es lo mismo que "cliente nuevo".
      err: (_) =>
          AddProspectClientHint(clientId: id, clientName: '', failed: true),
    );
  }

  Future<void> loadCatalogs() async {
    final catalog = _catalog;
    final acciones = await catalog.acciones();
    final tipos = await catalog.tiposContacto();
    final status = await catalog.status();
    final esp = await catalog.statusEspecificos();
    final ternas = await catalog.statusAccionComercial();
    var failed = false;
    void markFailed(Object _) => failed = true;
    acciones.when(ok: (items) => _accionesDim = items, err: markFailed);
    tipos.when(ok: (items) => _tiposContactoDim = items, err: markFailed);
    status.when(
      ok: (items) => _statusChoices = [
        for (final d in items)
          if (int.tryParse(d.id) != null)
            OpportunityStatus(id: int.parse(d.id), label: d.label),
      ],
      err: markFailed,
    );
    esp.when(
      ok: (items) => _statusEspChoices = [
        for (final d in items)
          if (int.tryParse(d.id) != null && d.idStatusParent != null)
            StatusEspChoice(
              id: int.parse(d.id),
              label: d.label,
              idStatus: d.idStatusParent!,
            ),
      ],
      err: markFailed,
    );
    ternas.when(
      ok: (items) => _statusTernaChoices = [
        for (final t in items)
          StatusTerna(
            idAccionComerc: t.idAccionComerc,
            idStatus: t.idStatus,
            idStatusEsp: t.idStatusEsp,
          ),
      ],
      err: markFailed,
    );
    // Un solo aviso por falla (no en cada recarga).
    if (failed && !_catalogsWarned) {
      _catalogsWarned = true;
      _feedback.warning(
        FeedbackMessages.catalogsPartial,
        title: FeedbackMessages.catalogsPartialTitle,
      );
    } else if (!failed) {
      _catalogsWarned = false;
    }
    notifyListeners();
  }

  Future<void> reload() async {
    _loadError = false;
    _loadErrorTitle = null;
    _loadErrorMessage = null;
    _tableBusy = true;
    if (_rows.isEmpty) _initialLoading = true;
    notifyListeners();

    final seq = ++_reloadSeq;
    await loadCatalogs();

    final result = await _oportunidades.listActivos();
    if (seq != _reloadSeq) return; // llegó otra recarga más nueva
    result.when(
      ok: (rows) {
        _rows = rows;
        _tableBusy = false;
        _initialLoading = false;
        _refreshError = null;
        _page = 1;
      },
      err: (error) {
        _tableBusy = false;
        _initialLoading = false;
        final m = ApiErrorPresenter.present(error);
        if (_rows.isEmpty) {
          // Sin datos: pantalla de error con reintento.
          _loadError = true;
          _loadErrorTitle = 'No se pudo cargar las oportunidades';
          _loadErrorMessage = m.message;
        } else {
          // Con datos: se conservan y se avisa con una alerta.
          _refreshError = m.message;
        }
      },
    );
    notifyListeners();
  }

  Future<void> openDetail(Opportunity o) async {
    final idx = _indexOfRow(o);
    _selectedIndex = idx >= 0 ? idx : null;
    _tab = ClientDetailTab.informacion;
    _state = NegociosActivosUiState.detailDrawer;
    _tableBusy = true;
    notifyListeners();

    final enriched = await _oportunidades.enrichClientDetail(o);
    enriched.when(
      ok: (row) {
        final at = idx >= 0 ? idx : _indexOfRow(o);
        if (at >= 0 && at < _rows.length) {
          _rows = [
            for (var i = 0; i < _rows.length; i++)
              if (i == at) row else _rows[i],
          ];
          _selectedIndex = at;
        }
        _tableBusy = false;
        // Si el usuario ya estaba en Posición, sincronizar empty/full con datos.
        if (_tab == ClientDetailTab.posicion) {
          _state = row.bankProducts.isNotEmpty
              ? NegociosActivosUiState.detailTabPosicion
              : NegociosActivosUiState.detailTabPosicionEmpty;
        } else if (_tab == ClientDetailTab.productos) {
          _state = NegociosActivosUiState.detailTabProductos;
        } else {
          _state = NegociosActivosUiState.detailDrawer;
        }
      },
      err: (e) {
        _tableBusy = false;
        _feedback.failure(
          e,
          fallback: FeedbackMessages.detailLoadFailed,
          onRetry: () => openDetail(o),
        );
      },
    );
    notifyListeners();
  }

  int _indexOfRow(Opportunity o) {
    final byIdentity = _rows.indexOf(o);
    if (byIdentity >= 0) return byIdentity;
    if (o.idReg != null) {
      final byReg = _rows.indexWhere((r) => r.idReg == o.idReg);
      if (byReg >= 0) return byReg;
    }
    return _rows.indexWhere(
      (r) => r.clientId == o.clientId && r.product == o.product,
    );
  }

  Future<void> openAddProspect() async {
    await loadCatalogs();
    _prospectError = null;
    _prospectErrorTitle = null;
    _showAddProspect = true;
    notifyListeners();
  }

  Future<void> addProspect(AddProspectDraft draft) async {
    if (_saving) return;
    _saving = true;
    try {
      await _addProspect(draft);
    } finally {
      _saving = false;
    }
  }

  Future<void> _addProspect(AddProspectDraft draft) async {
    final accion = _accionesDim.where((d) => d.label == draft.product);
    final idAccion = accion.isEmpty ? null : int.tryParse(accion.first.id);
    if (idAccion == null) {
      _prospectError = 'La acción comercial no existe en el catálogo.';
      _prospectErrorTitle = 'No se pudo crear el prospecto';
      notifyListeners();
      return;
    }
    final tipo = _tiposContactoDim.where((d) => d.label == draft.contactType);
    final idTipo = tipo.isEmpty ? null : int.tryParse(tipo.first.id);

    _prospectError = null;
    _prospectErrorTitle = null;
    _tableBusy = true;
    notifyListeners();

    String? codGrupo;
    final existing = await _oportunidades.findCliente(draft.clientId);
    if (existing.isError) {
      // Sin saber si el cliente existe no se crea: podría duplicarse.
      _tableBusy = false;
      _showAddProspect = true;
      final m = ApiErrorPresenter.present(
        existing.errorOrNull,
        fallback: 'No se pudo validar al cliente.',
      );
      _prospectErrorTitle = m.title;
      _prospectError = m.message;
      notifyListeners();
      return;
    }
    existing.when(
      ok: (c) => codGrupo = c?.codGrupo,
      err: (_) {},
    );

    final result = await _oportunidades.addProspecto(
      prospectRequestFromDraft(
        clientId: draft.clientId,
        clientName: draft.clientName,
        idAccionComerc: idAccion,
        contactName: draft.contactName,
        comments: draft.comments,
        idTipoContacto: idTipo,
        codGrupo: codGrupo,
      ),
    );
    if (result.isError) {
      final err = result.errorOrNull;
      _tableBusy = false;
      _showAddProspect = true;
      final m = ApiErrorPresenter.present(
        err,
        fallback: 'No se pudo crear el prospecto.',
      );
      _prospectErrorTitle = m.title;
      _prospectError = m.message;
      notifyListeners();
      return;
    }
    _showAddProspect = false;
    _prospectError = null;
    _prospectErrorTitle = null;
    await reload();
    _feedback.success(
      FeedbackMessages.prospectCreated(draft.clientName),
      title: FeedbackMessages.prospectCreatedTitle,
    );
    // Gestiones / contactos a veces no devuelven aún tipo/nombre: conserva el draft.
    final id = normalizeIdClteForApi(draft.clientId);
    _rows = [
      for (final o in _rows)
        if (normalizeIdClteForApi(o.clientId) == id)
          o.copyWith(
            companyContact: o.companyContact.trim().isEmpty
                ? draft.contactName.trim()
                : o.companyContact,
            contactType: o.contactType.trim().isEmpty
                ? draft.contactType.trim()
                : o.contactType,
          )
        else
          o,
    ];
    notifyListeners();
  }

  /// Guarda la gestión. Con [visit] (esp "Agendado por visitar") además crea
  /// la visita en la Agenda, tras validar grupo y horario para no dejar la
  /// gestión a medias.
  Future<void> applyManagement(Opportunity updated,
      [VisitSchedule? visit]) async {
    if (_saving) return;
    _saving = true;
    try {
      await _applyManagement(updated, visit);
    } finally {
      _saving = false;
    }
  }

  Future<void> _applyManagement(Opportunity updated,
      [VisitSchedule? visit]) async {
    _tableBusy = true;
    _editError = null;
    _editErrorTitle = null;
    notifyListeners();
    String? codGrupo;
    if (visit != null) {
      final check = await _validateVisit(updated, visit);
      if (check.error != null) {
        _tableBusy = false;
        _editErrorTitle = check.title;
        _editError = check.error;
        _state = NegociosActivosUiState.editClient;
        notifyListeners();
        return;
      }
      codGrupo = check.codGrupo;
    }
    // La fila que se editó, no "la primera" si se perdió la selección.
    final sel = _selectedIndex;
    final before =
        (sel != null && sel >= 0 && sel < _rows.length) ? _rows[sel] : null;
    final result = await _oportunidades.updateGestion(
      updated,
      before: before,
    );
    if (result.isError) {
      final err = result.errorOrNull;
      _tableBusy = false;
      final m = ApiErrorPresenter.present(
        err,
        fallback: 'No se pudo guardar la gestión.',
      );
      _editErrorTitle = m.title;
      _editError = m.message;
      _state = NegociosActivosUiState.editClient;
      notifyListeners();
      return;
    }
    _editError = null;
    _editErrorTitle = null;
    _selectedIndex = null;
    _state = NegociosActivosUiState.listDefault;
    notifyListeners();
    await reload();
    if (visit == null || codGrupo == null) {
      _feedback.success(
        FeedbackMessages.managementSaved,
        title: FeedbackMessages.managementSavedTitle,
      );
      return;
    }
    await _createVisit(updated, visit, codGrupo);
  }

  /// Valida antes de guardar: grupo del cliente y hora libre en la Agenda.
  Future<({String? codGrupo, String? title, String? error})> _validateVisit(
    Opportunity o,
    VisitSchedule visit,
  ) async {
    final cliente = await _oportunidades.findCliente(
      normalizeIdClteForApi(o.clientId),
    );
    if (cliente.isError) {
      final m = ApiErrorPresenter.present(
        cliente.errorOrNull,
        fallback: 'No se pudo validar al cliente para agendar la visita.',
      );
      return (codGrupo: null, title: m.title, error: m.message);
    }
    final cod = (cliente.valueOrNull?.codGrupo ?? '').trim();
    if (cod.isEmpty) {
      return (
        codGrupo: null,
        title: FeedbackMessages.visitNoGroupTitle,
        error: FeedbackMessages.visitNoGroup,
      );
    }
    final events = await _agenda.listEvents();
    if (events.isError) {
      final m = ApiErrorPresenter.present(
        events.errorOrNull,
        fallback: 'No se pudo revisar la Agenda para agendar la visita.',
      );
      return (codGrupo: null, title: m.title, error: m.message);
    }
    final day = AgendaDate.dateOnly(visit.start);
    final taken = events.valueOrNull!.any(
      (e) => e.isSameDay(day) && e.startsAtHour(visit.start.hour),
    );
    if (taken) {
      return (
        codGrupo: null,
        title: FeedbackMessages.visitSlotTakenTitle,
        error: FeedbackMessages.visitSlotTaken(
          AgendaDate.hourLabel(visit.start.hour),
        ),
      );
    }
    return (codGrupo: cod, title: null, error: null);
  }

  Future<void> _createVisit(
    Opportunity o,
    VisitSchedule visit,
    String codGrupo,
  ) async {
    final result = await _agenda.createEvent(
      AgendaEventDraft(
        start: visit.start,
        end: visit.start.add(const Duration(hours: 1)),
        clientName: codGrupo,
        topic: DataDefaults.visitaMasivaTopic,
        notes: o.comments,
      ),
    );
    if (result.isError) {
      // La gestión ya quedó guardada: solo se reintenta la visita.
      _feedback.failure(
        result.errorOrNull,
        fallback: FeedbackMessages.visitFailed,
        onRetry: () => _createVisit(o, visit, codGrupo),
      );
      return;
    }
    _bookedSlots = [..._bookedSlots, visit.start];
    final when =
        '${AgendaDate.longDate(visit.start)} a las ${AgendaDate.hourLabel(visit.start.hour)}';
    _feedback.success(
      FeedbackMessages.managementSavedWithVisit(when),
      title: FeedbackMessages.managementSavedTitle,
    );
  }

  Future<void> applyBulkManagement(List<Opportunity> bulk) async {
    if (_saving) return;
    _saving = true;
    try {
      await _applyBulkManagement(bulk);
    } finally {
      _saving = false;
    }
  }

  Future<void> _applyBulkManagement(List<Opportunity> bulk) async {
    _tableBusy = true;
    _editError = null;
    _editErrorTitle = null;
    notifyListeners();
    final result = await _oportunidades.updateGestionesBulk(
      bulk,
      beforeRows: clientOpportunities,
    );
    if (result.isError) {
      final err = result.errorOrNull;
      _tableBusy = false;
      final m = ApiErrorPresenter.present(
        err,
        fallback: 'No se pudo guardar la gestión masiva.',
      );
      _editErrorTitle = m.title;
      _editError = m.message;
      _state = NegociosActivosUiState.editClient;
      notifyListeners();
      // El guardado puede haber aplicado algunas filas antes de fallar: la
      // tabla se recarga para no mostrar datos desfasados.
      await reload();
      return;
    }
    _editError = null;
    _editErrorTitle = null;
    _selectedIndex = null;
    _state = NegociosActivosUiState.listDefault;
    notifyListeners();
    await reload();
    _feedback.success(
      FeedbackMessages.bulkSaved(bulk.length),
      title: FeedbackMessages.bulkSavedTitle,
    );
  }

  Future<void> afterFilterSearch(OpportunityFilters filters) async {
    _filters = filters;
    _page = 1;
    _state = NegociosActivosUiState.listDefault;
    _tableBusy = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    _tableBusy = false;
    notifyListeners();
  }
}

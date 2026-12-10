import 'package:crm_api/crm_api.dart';
import 'package:flutter/foundation.dart';
import 'package:ui/ui.dart';

import '../../data/mappers/seguimiento_mapper.dart';
import '../../data/repositories/catalog_app_repository.dart';
import '../../data/repositories/oportunidades_app_repository.dart';

/// Presentation state + commands for Negocios activos (MVVM).
class NegociosActivosViewModel extends ChangeNotifier {
  NegociosActivosViewModel({
    required OportunidadesAppRepository oportunidades,
    CatalogAppRepository? catalog,
    List<Opportunity>? injectedRows,
    NegociosActivosUiState initialState = NegociosActivosUiState.listDefault,
    this.pageSize = 7,
    this.simulateLoadError = false,
  })  : _oportunidades = oportunidades,
        _catalog = catalog,
        _injectedRows = injectedRows,
        _state = initialState {
    if (simulateLoadError) {
      _loadError = true;
      _initialLoading = false;
    }
  }

  final OportunidadesAppRepository _oportunidades;
  final CatalogAppRepository? _catalog;

  /// Filas inyectadas solo para widget tests (sin API).
  final List<Opportunity>? _injectedRows;
  final int pageSize;
  final bool simulateLoadError;

  NegociosActivosUiState _state;
  List<Opportunity> _rows = const [];
  ClientDetailTab _tab = ClientDetailTab.informacion;
  int? _selectedIndex;
  OpportunityFilters _filters = const OpportunityFilters();
  String _searchQuery = '';
  bool _tableBusy = false;
  bool _initialLoading = true;
  bool _loadError = false;
  String? _loadErrorMessage;
  bool _showAddProspect = false;
  String? _prospectError;
  String? _editError;
  int _page = 1;
  AppSortState _sort = const AppSortState();
  List<DimItemDto> _accionesDim = const [];
  List<DimItemDto> _tiposContactoDim = const [];
  List<DimItemDto> _gruposDim = const [];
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
  String? get loadErrorMessage => _loadErrorMessage;
  bool get showAddProspect => _showAddProspect;
  String? get prospectError => _prospectError;
  String? get editError => _editError;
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

  /// Filtro Grupo económico: `dim-grupos-economicos` (si no cargó, los de las filas).
  List<String> get groupOptions => OpportunityFilters.economicGroupOptions(
        _gruposDim.isNotEmpty
            ? _gruposDim.map((e) => e.label)
            : _rows.map((e) => e.economicGroup),
      );

  /// Filtro Acción comercial: `dim-acciones-comerciales` (si no cargó, las de las filas).
  List<String> get productOptions => (_accionesDim.isNotEmpty
          ? _accionesDim.map((e) => e.label)
          : _rows.map((e) => e.product))
      .toSet()
      .toList()
    ..sort();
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
      if (!OpportunityFilters.matchesEconomicGroup(
        _filters.economicGroup,
        o.economicGroup,
      )) {
        return false;
      }
      if (_filters.product != null && o.product != _filters.product) {
        return false;
      }
      if (_filters.status != null && o.status != _filters.status) {
        return false;
      }
      return true;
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
    if (_injectedRows != null) return null;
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
      err: (_) => null,
    );
  }

  Future<void> loadCatalogs() async {
    final catalog = _catalog;
    if (catalog == null) return;
    final acciones = await catalog.acciones();
    final tipos = await catalog.tiposContacto();
    final grupos = await catalog.grupos();
    final status = await catalog.status();
    final esp = await catalog.statusEspecificos();
    final ternas = await catalog.statusAccionComercial();
    acciones.when(ok: (items) => _accionesDim = items, err: (_) {});
    tipos.when(ok: (items) => _tiposContactoDim = items, err: (_) {});
    grupos.when(ok: (items) => _gruposDim = items, err: (_) {});
    status.when(
      ok: (items) => _statusChoices = [
        for (final d in items)
          if (int.tryParse(d.id) != null)
            OpportunityStatus(id: int.parse(d.id), label: d.label),
      ],
      err: (_) {},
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
      err: (_) {},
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
      err: (_) {},
    );
    notifyListeners();
  }

  Future<void> reload() async {
    _loadError = false;
    _loadErrorMessage = null;
    _tableBusy = true;
    if (_rows.isEmpty) _initialLoading = true;
    notifyListeners();

    // Widget tests: filas inyectadas, sin API.
    final injected = _injectedRows;
    if (injected != null) {
      _rows = List<Opportunity>.of(injected);
      _tableBusy = false;
      _initialLoading = false;
      _page = 1;
      notifyListeners();
      return;
    }

    await loadCatalogs();

    final result = await _oportunidades.listActivos();
    result.when(
      ok: (rows) {
        _rows = rows;
        _tableBusy = false;
        _initialLoading = false;
        _page = 1;
      },
      err: (error) {
        _tableBusy = false;
        _initialLoading = false;
        _loadError = true;
        _loadErrorMessage = error.toString();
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

    if (_injectedRows != null) {
      _tableBusy = false;
      _state = NegociosActivosUiState.detailDrawer;
      notifyListeners();
      return;
    }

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
        _loadErrorMessage = e.toString();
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
    _showAddProspect = true;
    notifyListeners();
  }

  Future<void> addProspect(AddProspectDraft draft) async {
    if (_injectedRows != null) {
      final now = DateTime.now();
      final date =
          '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
      _rows = [
        Opportunity(
          campaignDate: date,
          clientName: draft.clientName,
          clientId: normalizeIdClteForApi(draft.clientId),
          product: draft.product,
          status: statusChoices.isNotEmpty
              ? statusChoices.first
              : const OpportunityStatus(id: 0, label: ''),
          sector: 'Prospecto',
          economicGroup: '',
          lastManagementDate: date,
          comments: draft.comments,
          companyContact: draft.contactName,
          contactType: draft.contactType,
        ),
        ..._rows,
      ];
      _page = 1;
      _showAddProspect = false;
      _prospectError = null;
      notifyListeners();
      return;
    }

    final accion = _accionesDim.where((d) => d.label == draft.product);
    final idAccion = accion.isEmpty ? null : int.tryParse(accion.first.id);
    if (idAccion == null) {
      _prospectError = 'La acción comercial no existe en el catálogo.';
      notifyListeners();
      return;
    }
    final tipo = _tiposContactoDim.where((d) => d.label == draft.contactType);
    final idTipo = tipo.isEmpty ? null : int.tryParse(tipo.first.id);

    _prospectError = null;
    _tableBusy = true;
    notifyListeners();

    String? codGrupo;
    final existing = await _oportunidades.findCliente(draft.clientId);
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
      _prospectError = err is ApiException
          ? err.userMessage
          : (err?.toString() ?? 'No se pudo crear el prospecto');
      notifyListeners();
      return;
    }
    _showAddProspect = false;
    _prospectError = null;
    await reload();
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

  Future<void> applyManagement(Opportunity updated) async {
    if (_injectedRows != null) {
      final idx = _selectedIndex;
      if (idx != null && idx >= 0 && idx < _rows.length) {
        _rows = [
          for (var i = 0; i < _rows.length; i++)
            if (i == idx) updated else _rows[i],
        ];
      }
      _selectedIndex = null;
      _state = NegociosActivosUiState.listDefault;
      notifyListeners();
      return;
    }

    _tableBusy = true;
    _editError = null;
    notifyListeners();
    final before = selected;
    final result = await _oportunidades.updateGestion(
      updated,
      before: before,
    );
    if (result.isError) {
      final err = result.errorOrNull;
      _tableBusy = false;
      _editError = err is ApiException
          ? err.userMessage
          : (err?.toString() ?? 'No se pudo guardar la gestión');
      _state = NegociosActivosUiState.editClient;
      notifyListeners();
      return;
    }
    _editError = null;
    _selectedIndex = null;
    _state = NegociosActivosUiState.listDefault;
    notifyListeners();
    await reload();
  }

  Future<void> applyBulkManagement(List<Opportunity> bulk) async {
    if (_injectedRows != null) {
      final byKey = {
        for (final o in bulk) '${o.clientId}|${o.product}': o,
      };
      _rows = [
        for (final o in _rows) byKey['${o.clientId}|${o.product}'] ?? o,
      ];
      _selectedIndex = null;
      _state = NegociosActivosUiState.listDefault;
      notifyListeners();
      return;
    }

    _tableBusy = true;
    _editError = null;
    notifyListeners();
    final result = await _oportunidades.updateGestionesBulk(
      bulk,
      beforeRows: clientOpportunities,
    );
    if (result.isError) {
      final err = result.errorOrNull;
      _tableBusy = false;
      _editError = err is ApiException
          ? err.userMessage
          : (err?.toString() ?? 'No se pudo guardar la gestión masiva');
      _state = NegociosActivosUiState.editClient;
      notifyListeners();
      return;
    }
    _editError = null;
    _selectedIndex = null;
    _state = NegociosActivosUiState.listDefault;
    notifyListeners();
    await reload();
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

  /// Factory used by the View (and tests).
  static NegociosActivosViewModel create({
    required CrmApiContainer? container,
    List<Opportunity>? opportunities,
    NegociosActivosUiState initialState = NegociosActivosUiState.listDefault,
    int pageSize = 7,
    bool simulateLoadError = false,
  }) {
    final c = container ?? CrmApiContainer(const ApiConfig());
    return NegociosActivosViewModel(
      oportunidades: OportunidadesAppRepository(container: c),
      // Siempre cargar dims (estatus esp / ternas) para Editar gestión.
      catalog: CatalogAppRepository(c),
      injectedRows: opportunities,
      initialState: initialState,
      pageSize: pageSize,
      simulateLoadError: simulateLoadError,
    );
  }
}

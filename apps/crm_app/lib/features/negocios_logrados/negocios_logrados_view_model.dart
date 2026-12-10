import 'package:flutter/foundation.dart';
import 'package:ui/ui.dart';

import '../../data/repositories/catalog_app_repository.dart';
import '../../data/repositories/oportunidades_app_repository.dart';

/// Estado y comandos de Negocios logrados (MVVM, solo lectura).
class NegociosLogradosViewModel extends ChangeNotifier {
  NegociosLogradosViewModel({
    required OportunidadesDataSource oportunidades,
    required CatalogDataSource catalog,
    this.pageSize = 7,
  })  : _oportunidades = oportunidades,
        _catalog = catalog;

  final OportunidadesDataSource _oportunidades;
  final CatalogDataSource _catalog;
  final int pageSize;

  List<Opportunity> _rows = const [];
  List<String> _groupCatalog = const [];
  List<String> _productCatalog = const [];
  OpportunityFilters _filters = const OpportunityFilters();
  String _searchQuery = '';
  bool _filtersOpen = false;
  bool _tableBusy = false;
  bool _initialLoading = true;
  bool _loadError = false;
  String? _loadErrorMessage;
  int _page = 1;
  AppSortState _sort = const AppSortState();

  List<Opportunity> get rows => _rows;
  OpportunityFilters get filters => _filters;
  String get searchQuery => _searchQuery;
  bool get filtersOpen => _filtersOpen;
  bool get tableBusy => _tableBusy;
  bool get initialLoading => _initialLoading;
  bool get loadError => _loadError;
  String? get loadErrorMessage => _loadErrorMessage;
  int get page => _page;
  AppSortState get sort => _sort;

  /// Filtros desde `dim-grupos-economicos` / `dim-acciones-comerciales`
  /// (si no cargaron, los valores de las filas).
  List<String> get groupOptions => OpportunityFilters.economicGroupOptions(
        _groupCatalog.isNotEmpty
            ? _groupCatalog
            : _rows.map((e) => e.economicGroup),
      );

  List<String> get productOptions => (_productCatalog.isNotEmpty
          ? _productCatalog
          : _rows.map((e) => e.product))
      .toSet()
      .toList()
    ..sort();

  List<Opportunity> get filtered {
    return _rows.where((o) {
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

  Future<void> reload() async {
    _loadError = false;
    _loadErrorMessage = null;
    _tableBusy = true;
    if (_rows.isEmpty) _initialLoading = true;
    notifyListeners();

    final result = await _oportunidades.listLogrados();
    final grupos = await _catalog.grupos();
    final acciones = await _catalog.acciones();

    _groupCatalog = [for (final d in grupos.valueOrNull ?? []) d.label];
    _productCatalog = [for (final d in acciones.valueOrNull ?? []) d.label];
    result.when(
      ok: (rows) {
        _rows = rows;
        _tableBusy = false;
        _initialLoading = false;
        _page = 1;
      },
      err: (e) {
        _tableBusy = false;
        _initialLoading = false;
        _loadError = true;
        _loadErrorMessage = e.toString();
      },
    );
    notifyListeners();
  }

  void onSearchChanged(String value) {
    _searchQuery = value;
    _page = 1;
    notifyListeners();
  }

  void setSort(AppSortState next) {
    _sort = next;
    _page = 1;
    notifyListeners();
  }

  void goPage(int page) {
    _page = page.clamp(1, totalPages);
    notifyListeners();
  }

  void toggleFilters() {
    _filtersOpen = !_filtersOpen;
    notifyListeners();
  }

  void closeFilters() {
    _filtersOpen = false;
    notifyListeners();
  }

  void clearFilters() {
    _filters = const OpportunityFilters();
    _page = 1;
    _filtersOpen = false;
    notifyListeners();
  }

  Future<void> afterFilterSearch(OpportunityFilters filters) async {
    _filters = filters;
    _page = 1;
    _filtersOpen = false;
    _tableBusy = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _tableBusy = false;
    notifyListeners();
  }
}

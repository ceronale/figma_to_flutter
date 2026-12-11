import 'package:flutter/foundation.dart';
import 'package:ui/ui.dart';

import '../../core/dispose_safe_notifier.dart';
import '../../core/feedback/api_error_presenter.dart';
import '../../data/repositories/oportunidades_app_repository.dart';

/// Estado y comandos de Negocios logrados (MVVM, solo lectura).
class NegociosLogradosViewModel extends ChangeNotifier
    with DisposeSafeNotifier {
  NegociosLogradosViewModel({
    required OportunidadesDataSource oportunidades,
    this.pageSize = 7,
  }) : _oportunidades = oportunidades;

  final OportunidadesDataSource _oportunidades;
  final int pageSize;

  List<Opportunity> _rows = const [];
  OpportunityFilters _filters = const OpportunityFilters();
  String _searchQuery = '';
  bool _filtersOpen = false;
  bool _tableBusy = false;
  bool _initialLoading = true;
  bool _loadError = false;
  String? _loadErrorTitle;
  String? _loadErrorMessage;
  String? _refreshError;
  int _page = 1;
  AppSortState _sort = const AppSortState();

  List<Opportunity> get rows => _rows;
  OpportunityFilters get filters => _filters;
  String get searchQuery => _searchQuery;
  bool get filtersOpen => _filtersOpen;
  bool get tableBusy => _tableBusy;
  bool get initialLoading => _initialLoading;
  bool get loadError => _loadError;
  String? get loadErrorTitle => _loadErrorTitle;
  String? get loadErrorMessage => _loadErrorMessage;

  /// Recarga fallida con datos ya visibles (se conservan las filas).
  String? get refreshError => _refreshError;
  int get page => _page;
  AppSortState get sort => _sort;

  /// Opciones de filtro: solo lo que hay en las filas cargadas.
  OpportunityFilterOptions get filterOptions =>
      OpportunityFilterOptions.fromRows(_rows);

  List<Opportunity> get filtered {
    return _rows.where((o) {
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

  /// Última recarga pedida (descarta respuestas viejas).
  int _reloadSeq = 0;

  Future<void> reload() async {
    _loadError = false;
    _loadErrorTitle = null;
    _loadErrorMessage = null;
    _tableBusy = true;
    if (_rows.isEmpty) _initialLoading = true;
    notifyListeners();

    final seq = ++_reloadSeq;
    final result = await _oportunidades.listLogrados();
    if (seq != _reloadSeq) return; // llegó otra recarga más nueva

    result.when(
      ok: (rows) {
        _rows = rows;
        _tableBusy = false;
        _initialLoading = false;
        _refreshError = null;
        _page = 1;
      },
      err: (e) {
        _tableBusy = false;
        _initialLoading = false;
        final m = ApiErrorPresenter.present(e);
        if (_rows.isEmpty) {
          _loadError = true;
          _loadErrorTitle = 'No se pudo cargar los negocios logrados';
          _loadErrorMessage = m.message;
        } else {
          _refreshError = m.message;
        }
      },
    );
    notifyListeners();
  }

  void dismissRefreshError() {
    if (_refreshError == null) return;
    _refreshError = null;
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

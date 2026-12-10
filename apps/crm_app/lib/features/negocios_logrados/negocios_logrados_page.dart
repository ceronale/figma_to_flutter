import 'package:crm_api/crm_api.dart';
import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../data/crm_api_scope.dart';
import '../../data/repositories/oportunidades_app_repository.dart';

/// Solo negocios logrados (ver `StatusRules`). Lectura.
class NegociosLogradosPage extends StatefulWidget {
  const NegociosLogradosPage({
    super.key,
    this.pageSize = 7,
    this.opportunities,
  });

  final int pageSize;

  /// Filas inyectadas (solo tests). En producción queda null → API.
  final List<Opportunity>? opportunities;

  @override
  State<NegociosLogradosPage> createState() => _NegociosLogradosPageState();
}

class _NegociosLogradosPageState extends State<NegociosLogradosPage> {
  List<Opportunity> _rows = const [];
  List<String> _groupCatalog = const [];
  List<String> _productCatalog = const [];
  OpportunityFilters _filters = const OpportunityFilters();
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  bool _filtersOpen = false;
  bool _tableBusy = false;
  bool _initialLoading = true;
  bool _loadError = false;
  String? _loadErrorMessage;
  int _page = 1;
  AppSortState _sort = const AppSortState();
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reload();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  OportunidadesAppRepository? _repoOrNull() {
    final container = CrmApiScope.maybeOf(context);
    if (container == null) return null;
    return OportunidadesAppRepository(container: container);
  }

  Future<void> _reload() async {
    setState(() {
      _loadError = false;
      _loadErrorMessage = null;
      _tableBusy = true;
      if (_rows.isEmpty) _initialLoading = true;
    });

    final injected = widget.opportunities;
    if (injected != null) {
      if (!mounted) return;
      setState(() {
        _rows = [
          for (final o in injected)
            if (o.status.isWon) o,
        ];
        _tableBusy = false;
        _initialLoading = false;
        _page = 1;
      });
      return;
    }

    final repo = _repoOrNull();
    if (repo == null) {
      if (!mounted) return;
      setState(() {
        _tableBusy = false;
        _initialLoading = false;
        _loadError = true;
        _loadErrorMessage = 'Sin conexión API';
      });
      return;
    }

    final result = await repo.listLogrados();
    final catalog = repo.container.catalogRepository;
    final grupos = await catalog.getGruposEconomicos();
    final acciones = await catalog.getAcciones();
    if (!mounted) return;
    _groupCatalog = [
      for (final d in grupos.valueOrNull ?? <DimItemDto>[]) d.label
    ];
    _productCatalog = [
      for (final d in acciones.valueOrNull ?? <DimItemDto>[]) d.label
    ];
    result.when(
      ok: (rows) => setState(() {
        _rows = rows;
        _tableBusy = false;
        _initialLoading = false;
        _page = 1;
      }),
      err: (e) => setState(() {
        _tableBusy = false;
        _initialLoading = false;
        _loadError = true;
        _loadErrorMessage = e.toString();
      }),
    );
  }

  /// Filtros desde `dim-grupos-economicos` / `dim-acciones-comerciales`
  /// (si no cargaron, los valores de las filas).
  List<String> get _groupOptions => OpportunityFilters.economicGroupOptions(
        _groupCatalog.isNotEmpty
            ? _groupCatalog
            : _rows.map((e) => e.economicGroup),
      );

  List<String> get _productOptions => (_productCatalog.isNotEmpty
          ? _productCatalog
          : _rows.map((e) => e.product))
      .toSet()
      .toList()
    ..sort();
  List<Opportunity> get _filtered {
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

  List<Opportunity> get _sortedFiltered => sortOpportunities(_filtered, _sort);

  int get _totalPages {
    final n = _sortedFiltered.length;
    if (n == 0) return 1;
    return (n / widget.pageSize).ceil();
  }

  List<Opportunity> get _pageRows {
    final all = _sortedFiltered;
    if (all.isEmpty) return const [];
    final page = _page.clamp(1, _totalPages);
    final start = (page - 1) * widget.pageSize;
    final end = (start + widget.pageSize).clamp(0, all.length);
    if (start >= all.length) return const [];
    return all.sublist(start, end);
  }

  void _onSearchChanged(String v) {
    setState(() {
      _searchQuery = v;
      _page = 1;
    });
  }

  Future<void> _afterFilterSearch(OpportunityFilters filters) async {
    setState(() {
      _filters = filters;
      _page = 1;
      _filtersOpen = false;
      _tableBusy = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    setState(() => _tableBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final filteredCount = _sortedFiltered.length;
    final totalPages = _totalPages;
    final page = _page.clamp(1, totalPages);

    return Stack(
      children: [
        CrmPageFrame(
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CrmPageTitle(),
              const SizedBox(height: AppSpacing.md),
              CrmPageToolbar(
                title: 'Negocios logrados',
                actions: [
                  AppFilterButton(
                    active: _filtersOpen || !_filters.isEmpty,
                    activeCount: _filters.activeCount,
                    onPressed: () =>
                        setState(() => _filtersOpen = !_filtersOpen),
                  ),
                  if (!_filters.isEmpty)
                    AppFilterClearButton(
                      onPressed: () => setState(() {
                        _filters = const OpportunityFilters();
                        _page = 1;
                        _filtersOpen = false;
                      }),
                    ),
                ],
                search: AppSearchField(
                  hint: 'Nombre, apellido o cédula/RIF',
                  controller: _searchCtrl,
                  width: AppBreakpoints.ofCompact(context) ? null : 280,
                  onChanged: _onSearchChanged,
                ),
              ),
            ],
          ),
          child: CrmBusyOverlay(
            busy: _tableBusy && !_initialLoading,
            message: 'Actualizando…',
            child: _initialLoading
                ? const CrmLoading(message: 'Cargando negocios logrados…')
                : _loadError
                    ? CrmErrorState(
                        subtitle: _loadErrorMessage ??
                            'Revisa tu conexión e inténtalo de nuevo.',
                        onRetry: _reload,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              child: OpportunityTable(
                                variant: OpportunityTableVariant.logrados,
                                rows: _pageRows,
                                sort: _sort,
                                onSortChanged: (s) => setState(() {
                                  _sort = s;
                                  _page = 1;
                                }),
                                emptyTitle: _searchQuery.trim().isEmpty &&
                                        _filters.isEmpty
                                    ? 'Sin negocios logrados'
                                    : 'Sin resultados',
                                emptySubtitle: _searchQuery.trim().isEmpty &&
                                        _filters.isEmpty
                                    ? 'Aquí aparecerán los negocios finiquitados.'
                                    : 'Prueba otra búsqueda o limpia los filtros.',
                              ),
                            ),
                          ),
                          AppPagination(
                            page: page,
                            totalPages: totalPages,
                            totalItems: filteredCount,
                            pageSize: widget.pageSize,
                            onPrevious: () => setState(
                              () => _page = (page - 1).clamp(1, totalPages),
                            ),
                            onNext: () => setState(
                              () => _page = (page + 1).clamp(1, totalPages),
                            ),
                          ),
                        ],
                      ),
          ),
        ),
        if (_filtersOpen)
          Positioned.fill(
            child: FiltersPanel(
              groupOptions: _groupOptions,
              productOptions: _productOptions,
              initial: _filters,
              showStatusFilter: false,
              onClose: () => setState(() => _filtersOpen = false),
              onSearch: _afterFilterSearch,
            ),
          ),
      ],
    );
  }
}

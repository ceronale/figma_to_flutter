import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../data/app_scope.dart';
import 'negocios_logrados_view_model.dart';

/// Solo negocios logrados (ver `StatusRules`). Lectura.
///
/// View (MVVM): la lógica vive en [NegociosLogradosViewModel].
class NegociosLogradosPage extends StatefulWidget {
  const NegociosLogradosPage({
    super.key,
    this.pageSize = 7,
  });

  final int pageSize;

  @override
  State<NegociosLogradosPage> createState() => _NegociosLogradosPageState();
}

class _NegociosLogradosPageState extends State<NegociosLogradosPage> {
  NegociosLogradosViewModel? _vm;
  final _searchCtrl = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_vm != null) return;
    final deps = AppScope.of(context);
    _vm = NegociosLogradosViewModel(
      oportunidades: deps.oportunidades,
      pageSize: widget.pageSize,
    )
      ..addListener(_onVm)
      ..reload();
  }

  void _onVm() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _vm?.removeListener(_onVm);
    _vm?.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm!;
    final filteredCount = vm.sortedFiltered.length;
    final totalPages = vm.totalPages;
    final page = vm.page.clamp(1, totalPages);
    final noCriteria = vm.searchQuery.trim().isEmpty && vm.filters.isEmpty;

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
                    active: vm.filtersOpen || !vm.filters.isEmpty,
                    activeCount: vm.filters.activeCount,
                    onPressed: vm.toggleFilters,
                  ),
                  if (!vm.filters.isEmpty)
                    AppFilterClearButton(onPressed: vm.clearFilters),
                ],
                search: AppSearchField(
                  hint: 'Nombre, apellido o cédula/RIF',
                  controller: _searchCtrl,
                  width: AppBreakpoints.ofCompact(context) ? null : 280,
                  onChanged: vm.onSearchChanged,
                ),
              ),
            ],
          ),
          child: CrmBusyOverlay(
            busy: vm.tableBusy && !vm.initialLoading,
            message: 'Actualizando…',
            child: vm.initialLoading
                ? const CrmLoading(message: 'Cargando negocios logrados…')
                : vm.loadError
                    ? CrmErrorState(
                        title: vm.loadErrorTitle ?? 'No se pudo cargar',
                        subtitle: vm.loadErrorMessage ??
                            'Revisa tu conexión e inténtalo de nuevo.',
                        onRetry: vm.reload,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (vm.refreshError != null)
                            CrmRefreshAlert(
                              message: vm.refreshError!,
                              onRetry: vm.reload,
                              onDismiss: vm.dismissRefreshError,
                            ),
                          Expanded(
                            child: SizedBox.expand(
                              child: OpportunityTable(
                                variant: OpportunityTableVariant.logrados,
                                rows: vm.pageRows,
                                sort: vm.sort,
                                onSortChanged: vm.setSort,
                                emptyTitle: noCriteria
                                    ? 'Sin negocios logrados'
                                    : 'Sin resultados',
                                emptySubtitle: noCriteria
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
                            onPrevious: () => vm.goPage(page - 1),
                            onNext: () => vm.goPage(page + 1),
                          ),
                        ],
                      ),
          ),
        ),
        if (vm.filtersOpen)
          Positioned.fill(
            child: FiltersPanel(
              options: vm.filterOptions,
              initial: vm.filters,
              showStatusFilter: false,
              onClose: vm.closeFilters,
              onSearch: vm.afterFilterSearch,
            ),
          ),
      ],
    );
  }
}

import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../data/app_scope.dart';
import 'negocios_activos_view_model.dart';

/// Negocios activos — View (MVVM). Lógica en [NegociosActivosViewModel].
class NegociosActivosPage extends StatefulWidget {
  const NegociosActivosPage({
    super.key,
    this.initialState = NegociosActivosUiState.listDefault,
    this.pageSize = 7,
    this.embedded = false,
  });

  final NegociosActivosUiState initialState;
  final int pageSize;
  final bool embedded;

  @override
  State<NegociosActivosPage> createState() => _NegociosActivosPageState();
}

class _NegociosActivosPageState extends State<NegociosActivosPage> {
  NegociosActivosViewModel? _vm;
  final _searchCtrl = TextEditingController();
  bool _started = false;

  NegociosActivosViewModel get vm => _vm!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final deps = AppScope.of(context);
    _vm = NegociosActivosViewModel(
      oportunidades: deps.oportunidades,
      catalog: deps.catalog,
      agenda: deps.agenda,
      feedback: deps.feedback,
      initialState: widget.initialState,
      pageSize: widget.pageSize,
    );
    _vm!.addListener(_onVm);
    _vm!.reload();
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

  ClientDetailTab _tabForState(NegociosActivosViewModel vm) {
    return switch (vm.state) {
      NegociosActivosUiState.detailTabPosicion ||
      NegociosActivosUiState.detailTabPosicionEmpty =>
        ClientDetailTab.posicion,
      NegociosActivosUiState.detailTabProductos => ClientDetailTab.productos,
      _ => vm.tab,
    };
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm;
    if (vm == null) {
      return const CrmLoading(message: 'Cargando oportunidades…');
    }

    final filtersOpen = vm.state == NegociosActivosUiState.filtersExpanded;
    final showBanner = vm.state == NegociosActivosUiState.bannerRecommend;
    final showMenus = vm.state == NegociosActivosUiState.rowMenuOpen;
    final alertId =
        vm.state == NegociosActivosUiState.alertOnRow && vm.rows.isNotEmpty
            ? vm.rows.first.clientId
            : null;
    final showEdit = vm.state == NegociosActivosUiState.editClient;
    final showDetail = vm.state == NegociosActivosUiState.detailDrawer ||
        vm.state == NegociosActivosUiState.detailTabPosicion ||
        vm.state == NegociosActivosUiState.detailTabPosicionEmpty ||
        vm.state == NegociosActivosUiState.detailTabProductos;
    final selected = vm.selected;
    // Derivar del dato real (no del UiState): si el tab se abre antes del
    // enrich, detailTabPosicionEmpty se quedaba pegado aunque luego hubiera cuentas.
    final emptyPos = selected == null || selected.bankProducts.isEmpty;
    final clientOpportunities = vm.clientOpportunities;
    final filteredCount = vm.filtered.length;
    final totalPages = vm.totalPages;
    final page = vm.page.clamp(1, totalPages);

    final body = Stack(
      children: [
        CrmPageFrame(
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CrmPageTitle(),
              const SizedBox(height: AppSpacing.md),
              CrmPageToolbar(
                title: 'Negocios activos',
                actions: [
                  AppPrimaryButton(
                    label: 'Añadir Prospecto',
                    icon: Icons.person_add_alt_1,
                    onPressed: vm.openAddProspect,
                  ),
                  AppFilterButton(
                    active: filtersOpen || !vm.filters.isEmpty,
                    activeCount: vm.filters.activeCount,
                    onPressed: () => vm.setUi(
                      filtersOpen
                          ? NegociosActivosUiState.listDefault
                          : NegociosActivosUiState.filtersExpanded,
                    ),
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
              if (showBanner) ...[
                const SizedBox(height: AppSpacing.xl),
                const CrmBanner(),
              ],
            ],
          ),
          child: CrmBusyOverlay(
            busy: vm.tableBusy && !vm.initialLoading,
            message: 'Actualizando oportunidades…',
            child: vm.initialLoading
                ? const CrmLoading(message: 'Cargando oportunidades…')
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
                                rows: vm.pageRows,
                                showRowMenus: showMenus,
                                alertClientId: alertId,
                                onViewDetail: vm.openDetail,
                                onEditManagement: vm.openEdit,
                                sort: vm.sort,
                                onSortChanged: vm.setSort,
                                emptyTitle: vm.searchQuery.trim().isEmpty &&
                                        vm.filters.isEmpty
                                    ? 'Sin oportunidades'
                                    : 'Sin resultados',
                                emptySubtitle: vm.searchQuery.trim().isEmpty &&
                                        vm.filters.isEmpty
                                    ? 'Aún no hay negocios activos para mostrar.'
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
        if (vm.showAddProspect)
          Positioned.fill(
            child: AddProspectModal(
              productOptions: [for (final a in vm.accionesDim) a.label],
              contactTypeOptions: [
                for (final t in vm.tiposContactoDim) t.label
              ],
              submitError: vm.prospectError,
              submitErrorTitle: vm.prospectErrorTitle,
              onDismissError: vm.dismissProspectError,
              onLookupClient: vm.lookupProspectClient,
              onClose: vm.closeAddProspect,
              onSubmit: vm.addProspect,
            ),
          ),
        if (filtersOpen)
          Positioned.fill(
            child: FiltersPanel(
              options: vm.filterOptions,
              initial: vm.filters,
              onClose: () => vm.setUi(NegociosActivosUiState.listDefault),
              onSearch: vm.afterFilterSearch,
            ),
          ),
        if (showEdit && selected != null)
          Positioned.fill(
            child: EditManagementPanel(
              opportunity: selected,
              clientOpportunities: clientOpportunities,
              statusOptions: vm.statusChoices,
              statusEspOptions: vm.statusEspChoices,
              statusTernas: vm.statusTernaChoices,
              visitBookedSlots: vm.bookedSlots,
              submitError: vm.editError,
              submitErrorTitle: vm.editErrorTitle,
              onDismissError: vm.dismissEditError,
              onClose: () => vm.setUi(NegociosActivosUiState.listDefault),
              onSaveIndividual: vm.applyManagement,
              onSaveBulk: vm.applyBulkManagement,
            ),
          ),
        if (showDetail && selected != null)
          Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            child: ClientDetailDrawer(
              opportunity: selected,
              clientOpportunities: clientOpportunities,
              tab: _tabForState(vm),
              emptyPosicion: emptyPos,
              onClose: () => vm.setUi(NegociosActivosUiState.listDefault),
              onTabChanged: (t) {
                vm.setTab(t);
                final hasPos = selected.bankProducts.isNotEmpty;
                vm.setUi(switch (t) {
                  ClientDetailTab.informacion =>
                    NegociosActivosUiState.detailDrawer,
                  ClientDetailTab.posicion => hasPos
                      ? NegociosActivosUiState.detailTabPosicion
                      : NegociosActivosUiState.detailTabPosicionEmpty,
                  ClientDetailTab.productos =>
                    NegociosActivosUiState.detailTabProductos,
                });
              },
            ),
          ),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(body: body);
  }
}

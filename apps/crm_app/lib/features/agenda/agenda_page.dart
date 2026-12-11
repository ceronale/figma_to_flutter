import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../data/app_scope.dart';
import 'agenda_view_model.dart';

/// Agenda: calendario semanal + agendado masivo (API visitas-mensuales).
///
/// View (MVVM): la lógica vive en [AgendaViewModel].
class AgendaPage extends StatefulWidget {
  const AgendaPage({
    super.key,
    this.initialState = AgendaUiState.agendaDefault,
    this.initialMode = AgendaViewMode.semana,
    this.now,
  });

  final AgendaUiState initialState;
  final AgendaViewMode initialMode;

  /// Reloj inyectable (tests).
  final DateTime? now;

  @override
  State<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends State<AgendaPage> {
  AgendaViewModel? _vm;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_vm != null) return;
    _vm = AgendaViewModel(
      agenda: AppScope.of(context).agenda,
      feedback: AppScope.of(context).feedback,
      now: widget.now,
      initialState: widget.initialState,
      initialMode: widget.initialMode,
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm!;

    return Stack(
      children: [
        CrmPageFrame(
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CrmPageTitle(),
              const SizedBox(height: AppSpacing.md),
              CrmPageToolbar(
                title: 'Agenda',
                actions: [
                  AppSectionTabs(
                    labels: const ['Calendario', 'Agendar masivo'],
                    selectedIndex: vm.mode == AgendaViewMode.semana ? 0 : 1,
                    onSelected: (i) => vm.setMode(
                      i == 0 ? AgendaViewMode.semana : AgendaViewMode.masiva,
                    ),
                  ),
                ],
              ),
              if (vm.error != null) ...[
                const SizedBox(height: AppSpacing.md),
                AppAlert(
                  severity: AppFeedbackSeverity.error,
                  title: vm.errorTitle,
                  message: vm.error!,
                  actionLabel: 'Reintentar',
                  onAction: vm.reload,
                  onDismiss: vm.dismissError,
                ),
              ],
            ],
          ),
          child: vm.loading
              ? const CrmLoading(message: 'Cargando agenda…')
              : vm.mode == AgendaViewMode.masiva
                  ? AgendaMassSchedule(
                      prospects: vm.prospects,
                      events: vm.events,
                      today: vm.today,
                      now: vm.now,
                      onSave: vm.saveMass,
                    )
                  : _weekBody(vm),
        ),
        if (vm.reserveOpen)
          Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            child: AgendaReservePanel(
              key: ValueKey(
                vm.editing?.id ?? 'new-${vm.draftHour}-${vm.selectedDay}',
              ),
              initialDay: vm.selectedDay,
              initialHour: vm.draftHour,
              editingEvent: vm.editing,
              clients: vm.clientOptions,
              existingEvents: vm.events,
              onClose: vm.closeReserve,
              onConfirm: vm.saveEvent,
              now: vm.now,
            ),
          ),
      ],
    );
  }

  Widget _weekBody(AgendaViewModel vm) {
    return LayoutBuilder(
      builder: (context, c) {
        final day = AgendaDayCard(
          date: vm.selectedDay,
          events: vm.dayEvents,
          onEventTap: vm.openEdit,
        );
        final week = AgendaWeekGrid(
          weekStart: vm.weekStart,
          selectedDay: vm.selectedDay,
          events: vm.events,
          today: vm.today,
          onPrevWeek: vm.previousWeek,
          onNextWeek: vm.nextWeek,
          onSelectDay: vm.selectDay,
          onSchedule: () => vm.openReserve(day: vm.selectedDay),
          onSlotTap: (d, h) => vm.openReserve(day: d, hour: h),
          slotEnabled: (d, h) => !AgendaDate.isPast(
                DateTime(d.year, d.month, d.day, h),
                vm.now,
              ) &&
              AgendaDate.isBusinessDay(d),
          onEventMoved: vm.moveEvent,
          onEventTap: vm.openEdit,
        );

        final weekScrollable = ScrollableTableHost(
          minWidth: 720,
          verticalScrollbar: true,
          child: week,
        );
        if (AppBreakpoints.isCompact(c.maxWidth) || c.maxWidth < 1000) {
          return ListView(
            children: [
              SizedBox(height: 260, child: day),
              const SizedBox(height: AppSpacing.md),
              SizedBox(height: 680, child: weekScrollable),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            day,
            const SizedBox(width: AppSpacing.md),
            Expanded(child: weekScrollable),
          ],
        );
      },
    );
  }
}

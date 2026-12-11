import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/agenda_models.dart';
import 'app_primary_button.dart';
import 'responsive_scope.dart';

class AgendaWeekGrid extends StatelessWidget {
  const AgendaWeekGrid({
    super.key,
    required this.weekStart,
    required this.selectedDay,
    required this.events,
    required this.today,
    this.onPrevWeek,
    this.onNextWeek,
    this.onSelectDay,
    this.onSchedule,
    this.onSlotTap,
    this.slotEnabled,
    this.onEventMoved,
    this.onEventTap,
  });

  final DateTime weekStart;
  final DateTime selectedDay;
  final List<AgendaEvent> events;
  final DateTime today;
  final VoidCallback? onPrevWeek;
  final VoidCallback? onNextWeek;
  final ValueChanged<DateTime>? onSelectDay;
  final VoidCallback? onSchedule;
  final void Function(DateTime day, int hour)? onSlotTap;

  /// Si devuelve false, la celda no admite citas nuevas ni mover citas (pasado, fin de semana).
  final bool Function(DateTime day, int hour)? slotEnabled;
  final void Function(AgendaEvent event, DateTime day, int hour)? onEventMoved;
  final ValueChanged<AgendaEvent>? onEventTap;

  List<DateTime> get _days => AgendaDate.weekDays(weekStart);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: AppRadii.borderMd,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          borderRadius: AppRadii.borderMd,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Semana anterior',
                  onPressed: onPrevWeek,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  AgendaDate.monthYear(weekStart),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primaryDeep,
                      ),
                ),
                IconButton(
                  tooltip: 'Semana siguiente',
                  onPressed: onNextWeek,
                  icon: const Icon(Icons.chevron_right),
                ),
                const Spacer(),
                AppPrimaryButton(
                  label: 'Agendar cita',
                  icon: Icons.event_available,
                  onPressed: onSchedule,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const SizedBox(width: 56),
                for (final day in _days)
                  Expanded(
                    child: InkWell(
                      onTap:
                          onSelectDay == null ? null : () => onSelectDay!(day),
                      borderRadius: AppRadii.borderSm,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: Column(
                          children: [
                            Text(
                              AgendaDate.dayHeader(day),
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color:
                                        AgendaDate.isSameDay(day, selectedDay)
                                            ? AppColors.primaryDeep
                                            : AppColors.textPrimary,
                                  ),
                            ),
                            if (AgendaDate.isSameDay(day, today))
                              Container(
                                margin: const EdgeInsets.only(top: 2),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.statusProspecto,
                                  borderRadius: AppRadii.borderSm,
                                ),
                                child: Text(
                                  'Hoy',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: AppColors.primary,
                                        fontSize: 10,
                                      ),
                                ),
                              )
                            else if (AgendaDate.isSameDay(day, selectedDay))
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AppColors.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const Divider(),
            Expanded(
              child: ScrollConfiguration(
                behavior:
                    ScrollConfiguration.of(context).copyWith(scrollbars: false),
                child: ListView.builder(
                  controller: TableVerticalScope.maybeOf(context)?.controller,
                  itemCount: AgendaDate.hours.length,
                  itemBuilder: (context, hi) {
                    final hour = AgendaDate.hours[hi];
                    return SizedBox(
                      height: 64,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 56,
                            child: Text(
                              AgendaDate.hourLabel(hour),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          for (final day in _days)
                            Expanded(
                              child: _SlotCell(
                                day: day,
                                hour: hour,
                                selected:
                                    AgendaDate.isSameDay(day, selectedDay),
                                event: _eventAt(day, hour),
                                enabled: slotEnabled?.call(day, hour) ?? true,
                                onTap: onSlotTap == null
                                    ? null
                                    : () => onSlotTap!(day, hour),
                                onAccept: onEventMoved == null ||
                                        !(slotEnabled?.call(day, hour) ?? true)
                                    ? null
                                    : (e) => onEventMoved!(e, day, hour),
                                onEventTap: onEventTap,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  AgendaEvent? _eventAt(DateTime day, int hour) {
    for (final e in events) {
      if (e.isSameDay(day) && e.startsAtHour(hour)) return e;
    }
    return null;
  }
}

class _SlotCell extends StatelessWidget {
  const _SlotCell({
    required this.day,
    required this.hour,
    required this.selected,
    this.enabled = true,
    this.event,
    this.onTap,
    this.onAccept,
    this.onEventTap,
  });

  final DateTime day;
  final int hour;
  final bool selected;
  final bool enabled;
  final AgendaEvent? event;
  final VoidCallback? onTap;
  final ValueChanged<AgendaEvent>? onAccept;
  final ValueChanged<AgendaEvent>? onEventTap;

  @override
  Widget build(BuildContext context) {
    return DragTarget<AgendaEvent>(
      onWillAcceptWithDetails: (d) =>
          onAccept != null && (event == null || event!.id == d.data.id),
      onAcceptWithDetails: (d) => onAccept?.call(d.data),
      builder: (context, candidate, rejected) {
        final hovering = candidate.isNotEmpty;
        return Material(
          color: !enabled && event == null
              ? AppColors.surfaceAlt
              : hovering
                  ? AppColors.statusProspecto
                  : selected
                      ? AppColors.surfaceAlt.withValues(alpha: 0.55)
                      : AppColors.surface,
          child: InkWell(
            onTap: event == null
                ? (enabled ? onTap : null)
                : (onEventTap == null ? null : () => onEventTap!(event!)),
            child: Container(
              margin: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.border),
                ),
              ),
              child: event == null
                  ? const SizedBox.expand()
                  : LongPressDraggable<AgendaEvent>(
                      data: event,
                      feedback: Material(
                        elevation: 6,
                        borderRadius: AppRadii.borderSm,
                        child: SizedBox(
                          width: 120,
                          child: _EventChip(event: event!, dragging: true),
                        ),
                      ),
                      childWhenDragging: Opacity(
                        opacity: 0.35,
                        child: _EventChip(event: event!),
                      ),
                      child: _EventChip(event: event!),
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _EventChip extends StatelessWidget {
  const _EventChip({required this.event, this.dragging = false});

  final AgendaEvent event;
  final bool dragging;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: dragging
            ? AppColors.statusProspecto
            : AppColors.statusProspecto.withValues(alpha: 0.95),
        borderRadius: AppRadii.borderSm,
        border: const Border(
          left: BorderSide(color: AppColors.primary, width: 3),
        ),
      ),
      child: Text(
        '${event.startLabel} ${event.clientName}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
      ),
    );
  }
}

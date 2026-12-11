import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/agenda_models.dart';

/// Calendario mensual funcional (navegación + selección + markers).
class AppMonthCalendar extends StatelessWidget {
  const AppMonthCalendar({
    super.key,
    required this.month,
    required this.selectedDay,
    required this.today,
    this.markedDays = const {},
    this.onPrevMonth,
    this.onNextMonth,
    this.onSelectDay,
    this.expandToHeight = true,
    this.isDayEnabled,
  });

  final DateTime month;
  final DateTime selectedDay;
  final DateTime today;
  /// Days (dateOnly) that have appointments.
  final Set<DateTime> markedDays;
  final VoidCallback? onPrevMonth;
  final VoidCallback? onNextMonth;
  final ValueChanged<DateTime>? onSelectDay;

  /// Si devuelve false, el día se ve apagado y no se puede elegir.
  final bool Function(DateTime day)? isDayEnabled;

  /// Si false, usa alto natural de celdas (evita calendario “chato” en paneles).
  final bool expandToHeight;

  bool _marked(DateTime d) => markedDays.any((m) => AgendaDate.isSameDay(m, d));

  @override
  Widget build(BuildContext context) {
    final cells = AgendaDate.monthGrid(month);
    final textTheme = Theme.of(context).textTheme;
    final rowCount = cells.length ~/ 7;

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadii.borderMd,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: AppRadii.borderMd,
          border: Border.all(color: AppColors.border),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bounded = constraints.maxHeight.isFinite &&
                constraints.maxHeight < double.infinity;

            final header = Row(
              children: [
                IconButton(
                  tooltip: 'Mes anterior',
                  onPressed: onPrevMonth,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    AgendaDate.monthTitle(month),
                    textAlign: TextAlign.center,
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.primaryDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Mes siguiente',
                  onPressed: onNextMonth,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            );

            final weekdays = Row(
              children: [
                for (final w in ['L', 'M', 'X', 'J', 'V', 'S', 'D'])
                  Expanded(
                    child: Text(
                      w,
                      textAlign: TextAlign.center,
                      style: textTheme.labelMedium,
                    ),
                  ),
              ],
            );

            Widget dayGrid({required bool expandRows}) {
              final rows = <Widget>[
                for (var row = 0; row < rowCount; row++)
                  Row(
                    children: [
                      for (var col = 0; col < 7; col++)
                        Expanded(
                          child: _DayCell(
                            day: cells[row * 7 + col],
                            selected: cells[row * 7 + col] != null &&
                                AgendaDate.isSameDay(
                                  cells[row * 7 + col]!,
                                  selectedDay,
                                ),
                            isToday: cells[row * 7 + col] != null &&
                                AgendaDate.isSameDay(
                                  cells[row * 7 + col]!,
                                  today,
                                ),
                            marked: cells[row * 7 + col] != null &&
                                _marked(cells[row * 7 + col]!),
                            compact: expandRows,
                            enabled: cells[row * 7 + col] == null ||
                                (isDayEnabled?.call(cells[row * 7 + col]!) ??
                                    true),
                            onTap: cells[row * 7 + col] == null ||
                                    onSelectDay == null ||
                                    !(isDayEnabled?.call(cells[row * 7 + col]!) ??
                                        true)
                                ? null
                                : () => onSelectDay!(cells[row * 7 + col]!),
                          ),
                        ),
                    ],
                  ),
              ];

              if (!expandRows) {
                return Column(mainAxisSize: MainAxisSize.min, children: rows);
              }

              return Column(
                children: [
                  for (final row in rows) Expanded(child: row),
                ],
              );
            }

            final useNatural = !bounded || !expandToHeight;
            if (useNatural) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  header,
                  const SizedBox(height: AppSpacing.sm),
                  weekdays,
                  const SizedBox(height: AppSpacing.xs),
                  dayGrid(expandRows: false),
                ],
              );
            }

            return Column(
              children: [
                header,
                const SizedBox(height: AppSpacing.sm),
                weekdays,
                const SizedBox(height: AppSpacing.xs),
                Expanded(child: dayGrid(expandRows: true)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.marked,
    this.compact = false,
    this.enabled = true,
    this.onTap,
  });

  final DateTime? day;
  final bool selected;
  final bool isToday;
  final bool marked;
  final bool compact;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (day == null) {
      return compact ? const SizedBox.expand() : const SizedBox(height: 36);
    }

    final circle = compact ? 24.0 : 28.0;
    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: circle,
          height: circle,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary
                : isToday
                    ? AppColors.statusProspecto
                    : null,
            shape: BoxShape.circle,
          ),
          child: Text(
            '${day!.day}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: compact ? 11 : 12,
                  color: selected
                      ? AppColors.surface
                      : enabled
                          ? AppColors.textPrimary
                          : AppColors.textMuted.withValues(alpha: 0.45),
                ),
          ),
        ),
        SizedBox(
          height: 5,
          child: marked
              ? Center(
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                )
              : null,
        ),
      ],
    );

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.borderSm,
      child: compact
          ? SizedBox.expand(child: content)
          : SizedBox(height: 36, child: content),
    );
  }
}

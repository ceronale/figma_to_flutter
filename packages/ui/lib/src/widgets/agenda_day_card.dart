import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';

import '../models/agenda_models.dart';
import 'crm_page_frame.dart';

class AgendaDayCard extends StatelessWidget {
  const AgendaDayCard({
    super.key,
    required this.date,
    required this.events,
    this.onEventTap,
  });

  final DateTime date;
  final List<AgendaEvent> events;
  final ValueChanged<AgendaEvent>? onEventTap;

  @override
  Widget build(BuildContext context) {
    final sorted = [...events]
      ..sort((a, b) => a.start.compareTo(b.start));

    return Container(
      width: 320,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadii.borderMd,
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Citas del día',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryDeep,
                ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AgendaDate.longDate(date),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            sorted.isEmpty
                ? 'Sin citas agendadas'
                : '${sorted.length} cita${sorted.length == 1 ? '' : 's'} agendada${sorted.length == 1 ? '' : 's'}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Expanded(
            child: sorted.isEmpty
                ? const CrmEmptyState(
                    title: 'Sin citas',
                    subtitle: 'Toca un horario en el calendario o Agendar cita.',
                    icon: Icons.event_busy_outlined,
                  )
                : ListView.separated(
                    itemCount: sorted.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.lg),
                    itemBuilder: (context, i) {
                      final a = sorted[i];
                      return InkWell(
                        onTap: onEventTap == null ? null : () => onEventTap!(a),
                        borderRadius: AppRadii.borderSm,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${a.startLabel}–${a.endLabel}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(color: AppColors.primary),
                              ),
                              Text(
                                a.clientName,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              Text(
                                a.topic,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                              if (a.room != null) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Sala: ${a.room}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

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
      width: 220,
      padding: const EdgeInsets.all(AppSpacing.md),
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
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.primaryDeep,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            AgendaDate.longDate(date),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
          ),
          Text(
            sorted.isEmpty
                ? 'Sin citas'
                : '${sorted.length} cita${sorted.length == 1 ? '' : 's'}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: sorted.isEmpty
                ? const CrmEmptyState(
                    title: 'Sin citas',
                    subtitle: 'Toca un horario del calendario.',
                    icon: Icons.event_busy_outlined,
                  )
                : ListView.separated(
                    itemCount: sorted.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, i) {
                      final a = sorted[i];
                      return InkWell(
                        onTap: onEventTap == null ? null : () => onEventTap!(a),
                        borderRadius: AppRadii.borderSm,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xxs,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${a.startLabel}–${a.endLabel}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(color: AppColors.primary),
                              ),
                              Text(
                                a.clientName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Text(
                                a.topic,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 11,
                                    ),
                              ),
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

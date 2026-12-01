import 'package:flutter/material.dart';

import '../../../../domain/models/server_role.dart';
import '../../../../domain/models/workload_stats.dart';
import '../../../../domain/use_cases/sunday_calendar_helper.dart';
import '../../../core/widgets/status_badge.dart';

class ServerStatsDetailSheet extends StatelessWidget {
  const ServerStatsDetailSheet({
    super.key,
    required this.summary,
    required this.historyMonthsWindow,
  });

  final ServerWorkloadSummary summary;
  final int historyMonthsWindow;

  static Future<void> show(
    BuildContext context, {
    required ServerWorkloadSummary summary,
    required int historyMonthsWindow,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ServerStatsDetailSheet(
        summary: summary,
        historyMonthsWindow: historyMonthsWindow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = summary.server;
    final windowLabel = historyMonthsWindow > 0
        ? 'Últimos ${historyMonthsWindow + 1} meses'
        : 'Mes actual';

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      minChildSize: 0.45,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        s.name,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.roleSummaryTags.join(' · '),
                        style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge.workload(
                  context: context,
                  level: summary.level,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outline),
              ),
              child: Row(
                children: <Widget>[
                  _MetricCol(
                    value: '${summary.servicesThisMonth}',
                    label: 'Cultos mes',
                  ),
                  _MetricCol(
                    value: '${summary.sundaysThisMonth}',
                    label: 'Domingos mes',
                  ),
                  _MetricCol(
                    value: '${summary.recentServicesTotal}',
                    label: windowLabel,
                  ),
                  _MetricCol(
                    value: '${summary.maxConsecutiveSundaysInMonth}',
                    label: 'Racha máx.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Desglose del mes por rol',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final entry in summary.instrumentCountsThisMonth.entries)
                  Chip(
                    label: Text('${entry.key}: ${entry.value}'),
                  ),
                if (summary.leadVocalServicesThisMonth > 0)
                  Chip(
                    label: Text(
                      'Voz Principal: ${summary.leadVocalServicesThisMonth}',
                    ),
                  ),
                if (summary.backingVocalServicesThisMonth > 0)
                  Chip(
                    label: Text(
                      'Voces de Apoyo: ${summary.backingVocalServicesThisMonth}',
                    ),
                  ),
                if (summary.servicesThisMonth == 0)
                  Text(
                    'Sin asignaciones en el mes seleccionado.',
                    style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Historial reciente ($windowLabel)',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (summary.recentRecords.isEmpty)
              Text(
                'Sin registros en esta ventana de tiempo.',
                style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
              )
            else
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outline),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: summary.recentRecords.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final rec = summary.recentRecords[index];
                    final roleText =
                        rec.role == RoleCategory.musician &&
                            rec.instrument != null
                        ? rec.instrument!
                        : rec.role.singularLabel;
                    return ListTile(
                      dense: true,
                      title: Text(
                        '${SundayCalendarHelper.formatShortDate(rec.date)} · ${rec.timeLabel}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontFeatures: <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                      trailing: Text(
                        roleText,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MetricCol extends StatelessWidget {
  const _MetricCol({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

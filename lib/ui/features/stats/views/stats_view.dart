import 'package:flutter/material.dart';

import '../../../../domain/models/server_role.dart';
import '../../../../domain/models/workload_stats.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/overload_banner.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/stats_view_model.dart';
import 'server_stats_detail_sheet.dart';

class StatsView extends StatelessWidget {
  const StatsView({super.key, required this.viewModel});

  final StatsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final wc = context.workloadColors;
        final alerts = viewModel.monthlyAlerts;
        final summaries = viewModel.filteredSummaries;
        final instruments = viewModel.settings.availableInstruments;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Estadísticas'),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: <Widget>[
                  // Month switcher
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Row(
                      children: <Widget>[
                        IconButton(
                          tooltip: 'Mes anterior',
                          onPressed: viewModel.prevMonth,
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: Text(
                            viewModel.selectedMonthTitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Mes siguiente',
                          onPressed: viewModel.nextMonth,
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Compact 3-column summary bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Row(
                      children: <Widget>[
                        _SummaryMetric(
                          value: '${viewModel.totalAssignmentsInMonth}',
                          label: 'Participaciones',
                        ),
                        Container(width: 1, height: 28, color: cs.outline),
                        _SummaryMetric(
                          value: '${viewModel.serversServedCount}',
                          label: 'Servidores activos',
                        ),
                        Container(width: 1, height: 28, color: cs.outline),
                        _SummaryMetric(
                          value: '${alerts.length}',
                          label: 'Alertas',
                          valueColor: alerts.isNotEmpty
                              ? wc.overloadedFg
                              : wc.freshFg,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Recomendaciones anti-sobrecarga',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  if (alerts.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: wc.freshBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: wc.freshFg.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.check_circle_outline_rounded,
                            color: wc.freshFg,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Sin sobrecargas detectadas en ${viewModel.selectedMonthTitle}.',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: cs.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final alert in alerts) ...<Widget>[
                      OverloadBanner(alert: alert),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Carga por servidor',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      DropdownButton<StatsSortOrder>(
                        value: viewModel.sortOrder,
                        underline: const SizedBox.shrink(),
                        borderRadius: BorderRadius.circular(10),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: cs.primary,
                        ),
                        onChanged: (order) {
                          if (order != null) viewModel.setSortOrder(order);
                        },
                        items: StatsSortOrder.values
                            .map(
                              (o) => DropdownMenuItem<StatsSortOrder>(
                                value: o,
                                child: Text(o.label),
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        ChoiceChip(
                          label: const Text('Todos'),
                          selected:
                              viewModel.roleFilter == null &&
                              viewModel.instrumentFilter == null,
                          onSelected: (_) => viewModel.setRoleFilter(null),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Voz Principal'),
                          selected:
                              viewModel.roleFilter == RoleCategory.leadVocal,
                          onSelected: (_) =>
                              viewModel.setRoleFilter(RoleCategory.leadVocal),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Voces de Apoyo'),
                          selected:
                              viewModel.roleFilter == RoleCategory.backingVocal,
                          onSelected: (_) => viewModel.setRoleFilter(
                            RoleCategory.backingVocal,
                          ),
                        ),
                        for (final inst in instruments) ...<Widget>[
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(inst),
                            selected: viewModel.instrumentFilter == inst,
                            onSelected: (sel) => viewModel.setInstrumentFilter(
                              sel ? inst : null,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (summaries.isEmpty)
                    const EmptyStateCard(
                      icon: Icons.bar_chart_rounded,
                      title: 'Sin datos para mostrar',
                      description:
                          'Registra servidores y asígnalos a los domingos del mes para ver sus estadísticas de rotación.',
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: cs.outline),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: summaries.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final summary = summaries[index];
                          return _WorkloadRow(
                            summary: summary,
                            historyWindowMonths:
                                viewModel.settings.historyMonthsWindow,
                            onTap: () => ServerStatsDetailSheet.show(
                              context,
                              summary: summary,
                              historyMonthsWindow:
                                  viewModel.settings.historyMonthsWindow,
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.value,
    required this.label,
    this.valueColor,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: valueColor ?? cs.onSurface,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _WorkloadRow extends StatelessWidget {
  const _WorkloadRow({
    required this.summary,
    required this.historyWindowMonths,
    required this.onTap,
  });

  final ServerWorkloadSummary summary;
  final int historyWindowMonths;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final wc = context.workloadColors;
    final ratio = summary.effectiveMonthlyLimit > 0
        ? (summary.servicesThisMonth / summary.effectiveMonthlyLimit).clamp(
            0.0,
            1.0,
          )
        : 0.0;
    final barColor = wc.fgFor(summary.level);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    summary.server.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (summary.maxConsecutiveSundaysInMonth >= 2) ...<Widget>[
                  StatusBadge(
                    label: '${summary.maxConsecutiveSundaysInMonth} dom. seguidos',
                    foreground: wc.moderateFg,
                    background: wc.moderateBg,
                    compact: true,
                  ),
                  const SizedBox(width: 6),
                ],
                StatusBadge.workload(
                  context: context,
                  level: summary.level,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${summary.servicesThisMonth} ${summary.servicesThisMonth == 1 ? 'culto' : 'cultos'} · '
              '${summary.sundaysThisMonth} ${summary.sundaysThisMonth == 1 ? 'domingo' : 'domingos'}'
              '${historyWindowMonths > 0 ? ' · ${summary.recentServicesTotal} en últ. ${historyWindowMonths + 1} meses' : ''}',
              style: TextStyle(
                fontSize: 12.5,
                color: cs.onSurfaceVariant,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 5,
                backgroundColor: wc.surfaceAlt,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

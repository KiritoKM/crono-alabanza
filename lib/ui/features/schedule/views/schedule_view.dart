import 'package:flutter/material.dart';

import '../../../../domain/models/monthly_schedule.dart';
import '../../../../domain/models/service_slot.dart';
import '../../../../domain/models/workload_stats.dart';
import '../../../../domain/models/worship_server.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/schedule_view_model.dart';
import 'import_from_text_page.dart';
import 'pdf_preview_view.dart';
import 'sunday_editor_page.dart';

class ScheduleView extends StatelessWidget {
  const ScheduleView({
    super.key,
    required this.viewModel,
    required this.onGoToServers,
    required this.onGoToStats,
    this.onCreateNewServer,
  });

  final ScheduleViewModel viewModel;
  final VoidCallback onGoToServers;
  final VoidCallback onGoToStats;
  final Future<WorshipServer?> Function()? onCreateNewServer;

  void _openEditor(
    BuildContext context,
    SundaySchedule sunday,
    String timeLabel,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SundayEditorPage(
          viewModel: viewModel,
          initialSunday: sunday,
          initialTimeLabel: timeLabel,
          onCreateNewServer: onCreateNewServer,
        ),
      ),
    );
  }

  void _openPdfPreview(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfPreviewView(viewModel: viewModel),
      ),
    );
  }

  Future<void> _openImportFromText(BuildContext context) async {
    final vm = viewModel.createImportViewModel();
    final result = await Navigator.of(context).push<
      ({int year, int month, int sundaysImported, int serversCreated})
    >(
      MaterialPageRoute(
        builder: (_) => ImportFromTextPage(viewModel: vm),
      ),
    );
    vm.dispose();

    if (result != null && context.mounted) {
      viewModel.goToMonth(result.year, result.month);
      final serverMsg = result.serversCreated > 0
          ? ' y ${result.serversCreated} ${result.serversCreated == 1 ? 'servidor nuevo' : 'servidores nuevos'}'
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Se importaron ${result.sundaysImported} domingos$serverMsg.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final wc = context.workloadColors;
        final schedule = viewModel.currentSchedule;
        final alerts = viewModel.monthlyAlerts;
        final workload = viewModel.workloadByServerId;
        final configuredCount = schedule.configuredSundaysCount;
        final totalSundays = schedule.sundays.length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Cronograma'),
            actions: <Widget>[
              OutlinedButton.icon(
                onPressed: () => _openImportFromText(context),
                icon: const Icon(Icons.content_paste_go_rounded, size: 17),
                label: const Text('Importar'),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.icon(
                  onPressed: () => _openPdfPreview(context),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: const Text('PDF'),
                ),
              ),
            ],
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
                  const SizedBox(height: 10),
                  // Status strip
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      StatusBadge(
                        label: '$configuredCount de $totalSundays domingos listos',
                        foreground: configuredCount == totalSundays
                            ? wc.freshFg
                            : cs.onSurfaceVariant,
                        background: configuredCount == totalSundays
                            ? wc.freshBg
                            : wc.surfaceAlt,
                        icon: Icons.event_available_rounded,
                      ),
                      if (alerts.isNotEmpty)
                        InkWell(
                          onTap: onGoToStats,
                          borderRadius: BorderRadius.circular(999),
                          child: StatusBadge(
                            label:
                                '${alerts.length} ${alerts.length == 1 ? 'alerta de carga' : 'alertas de carga'}',
                            foreground: wc.overloadedFg,
                            background: wc.overloadedBg,
                            icon: Icons.warning_amber_rounded,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (!viewModel.hasAnyServers) ...<Widget>[
                    EmptyStateCard(
                      icon: Icons.people_outline_rounded,
                      title: 'Primero registra tus servidores',
                      description:
                          'Solo tienes que guardar sus nombres y roles una vez. También puedes cargar el equipo de ejemplo para probar la app de inmediato.',
                      primaryActionLabel: 'Ir a Servidores',
                      onPrimaryAction: onGoToServers,
                      secondaryActionLabel: 'Cargar datos de ejemplo',
                      onSecondaryAction: viewModel.loadSampleData,
                    ),
                    const SizedBox(height: 14),
                  ],
                  for (final sunday in schedule.sundays) ...<Widget>[
                    _SundayCard(
                      sunday: sunday,
                      viewModel: viewModel,
                      workload: workload,
                      onTapSlot: (timeLabel) =>
                          _openEditor(context, sunday, timeLabel),
                      onCopy8To10: () => viewModel.copy8amTo10am(sunday),
                      onClear: () => viewModel.clearSunday(sunday),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SundayCard extends StatelessWidget {
  const _SundayCard({
    required this.sunday,
    required this.viewModel,
    required this.workload,
    required this.onTapSlot,
    required this.onCopy8To10,
    required this.onClear,
  });

  final SundaySchedule sunday;
  final ScheduleViewModel viewModel;
  final Map<String, ServerWorkloadSummary> workload;
  final ValueChanged<String> onTapSlot;
  final VoidCallback onCopy8To10;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final wc = context.workloadColors;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outline),
      ),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 8),
            child: Row(
              children: <Widget>[
                Text(
                  sunday.displayTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 8),
                if (sunday.isFullyConfigured)
                  StatusBadge(
                    label: 'Completo',
                    foreground: wc.freshFg,
                    background: wc.freshBg,
                    compact: true,
                  ),
                const Spacer(),
                PopupMenuButton<String>(
                  tooltip: 'Opciones del domingo',
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    color: cs.onSurfaceVariant,
                  ),
                  onSelected: (value) {
                    if (value == 'copy') onCopy8To10();
                    if (value == 'clear') onClear();
                  },
                  itemBuilder: (_) => const <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(
                      value: 'copy',
                      child: Text('Copiar 8:00 AM → 10:00 AM'),
                    ),
                    PopupMenuItem<String>(
                      value: 'clear',
                      child: Text('Limpiar domingo'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _SlotPreviewColumn(
                    slot: sunday.service8am,
                    displayTime: '8:00 AM',
                    viewModel: viewModel,
                    workload: workload,
                    onTap: () => onTapSlot('8:00AM'),
                  ),
                ),
                VerticalDivider(width: 1, thickness: 1, color: cs.outline),
                Expanded(
                  child: _SlotPreviewColumn(
                    slot: sunday.service10am,
                    displayTime: '10:00 AM',
                    viewModel: viewModel,
                    workload: workload,
                    onTap: () => onTapSlot('10:00AM'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotPreviewColumn extends StatelessWidget {
  const _SlotPreviewColumn({
    required this.slot,
    required this.displayTime,
    required this.viewModel,
    required this.workload,
    required this.onTap,
  });

  final ServiceSlot slot;
  final String displayTime;
  final ScheduleViewModel viewModel;
  final Map<String, ServerWorkloadSummary> workload;
  final VoidCallback onTap;

  String _namesForIds(List<String> ids) {
    if (ids.isEmpty) return '—';
    return ids
        .map((id) => viewModel.findServer(id)?.name ?? '?')
        .join(', ');
  }

  bool _hasOverloadedInSlot() {
    for (final id in slot.distinctAssignedServerIds) {
      if (workload[id]?.level == WorkloadLevel.overloaded) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final wc = context.workloadColors;
    final hasOverload = _hasOverloadedInSlot();

    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(14),
        bottomRight: Radius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  displayTime,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                if (hasOverload) ...<Widget>[
                  const SizedBox(width: 6),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: wc.overloadedFg,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
                const Spacer(),
                Icon(
                  Icons.edit_outlined,
                  size: 14,
                  color: cs.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 8),
            switch (slot.mode) {
              ServiceMode.regular =>
                !slot.isConfigured
                    ? Text(
                        'Toca para asignar equipo',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurfaceVariant,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _MiniRoleLine(
                            label: 'Músicos',
                            value: _namesForIds(
                              slot.musicians
                                  .map((m) => m.serverId)
                                  .toList(growable: false),
                            ),
                          ),
                          const SizedBox(height: 4),
                          _MiniRoleLine(
                            label: 'Voz Principal',
                            value: _namesForIds(slot.leadVocalIds),
                          ),
                          const SizedBox(height: 4),
                          _MiniRoleLine(
                            label: 'Apoyo',
                            value: _namesForIds(slot.backingVocalIds),
                          ),
                        ],
                      ),
              ServiceMode.youthMinistry => StatusBadge(
                label: viewModel.settings.youthLabel,
                foreground: wc.specialFg,
                background: wc.specialBg,
                compact: true,
              ),
              ServiceMode.pastorLed => StatusBadge(
                label: viewModel.settings.pastorLabel,
                foreground: wc.specialFg,
                background: wc.specialBg,
                compact: true,
              ),
              ServiceMode.generalFasting => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  StatusBadge(
                    label: viewModel.settings.generalTeamLabel,
                    foreground: wc.specialFg,
                    background: wc.specialBg,
                    compact: true,
                  ),
                  const SizedBox(height: 6),
                  _MiniRoleLine(
                    label: 'Apoyo',
                    value: _namesForIds(slot.backingVocalIds),
                  ),
                ],
              ),
              ServiceMode.customSpecial => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  StatusBadge(
                    label: (slot.customLabel ?? '').trim().isEmpty
                        ? 'Evento Especial'
                        : slot.customLabel!.trim(),
                    foreground: wc.specialFg,
                    background: wc.specialBg,
                    compact: true,
                  ),
                  if (slot.includeBackingVocalsInSpecial) ...<Widget>[
                    const SizedBox(height: 6),
                    _MiniRoleLine(
                      label: 'Apoyo',
                      value: _namesForIds(slot.backingVocalIds),
                    ),
                  ],
                ],
              ),
            },
          ],
        ),
      ),
    );
  }
}

class _MiniRoleLine extends StatelessWidget {
  const _MiniRoleLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: cs.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            color: cs.onSurface,
          ),
        ),
      ],
    );
  }
}

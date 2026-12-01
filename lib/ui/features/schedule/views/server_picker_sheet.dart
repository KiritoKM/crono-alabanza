import 'package:flutter/material.dart';

import '../../../../domain/models/monthly_schedule.dart';
import '../../../../domain/models/server_role.dart';
import '../../../../domain/models/worship_server.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/schedule_view_model.dart';

class PickedServerResult {
  const PickedServerResult({
    required this.server,
    this.instrument,
  });

  final WorshipServer server;
  final String? instrument;
}

class ServerPickerSheet extends StatefulWidget {
  const ServerPickerSheet({
    super.key,
    required this.viewModel,
    required this.sunday,
    required this.timeLabel,
    required this.role,
    required this.alreadyAssignedIdsInRole,
    this.onCreateNewServer,
  });

  final ScheduleViewModel viewModel;
  final SundaySchedule sunday;
  final String timeLabel;
  final RoleCategory role;
  final Set<String> alreadyAssignedIdsInRole;
  final Future<WorshipServer?> Function()? onCreateNewServer;

  static Future<PickedServerResult?> show(
    BuildContext context, {
    required ScheduleViewModel viewModel,
    required SundaySchedule sunday,
    required String timeLabel,
    required RoleCategory role,
    required Set<String> alreadyAssignedIdsInRole,
    Future<WorshipServer?> Function()? onCreateNewServer,
  }) {
    return showModalBottomSheet<PickedServerResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ServerPickerSheet(
        viewModel: viewModel,
        sunday: sunday,
        timeLabel: timeLabel,
        role: role,
        alreadyAssignedIdsInRole: alreadyAssignedIdsInRole,
        onCreateNewServer: onCreateNewServer,
      ),
    );
  }

  @override
  State<ServerPickerSheet> createState() => _ServerPickerSheetState();
}

class _ServerPickerSheetState extends State<ServerPickerSheet> {
  String? _selectedInstrument;
  bool _includeNonSpecialists = false;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final wc = context.workloadColors;
    final instruments = widget.viewModel.settings.availableInstruments;

    final candidates = widget.viewModel
        .rankCandidates(
          sunday: widget.sunday,
          timeLabel: widget.timeLabel,
          role: widget.role,
          instrument: _selectedInstrument,
          includeNonSpecialists: _includeNonSpecialists,
        )
        .where((c) {
          if (widget.alreadyAssignedIdsInRole.contains(c.server.id)) {
            return false;
          }
          if (_search.trim().isNotEmpty &&
              !c.server.name.toLowerCase().contains(
                _search.trim().toLowerCase(),
              )) {
            return false;
          }
          return true;
        })
        .toList(growable: false);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Elegir ${widget.role.singularLabel}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Ordenados del más descansado al más cargado',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded, size: 19),
                  hintText: 'Filtrar por nombre...',
                ),
              ),
            ),
            if (widget.role == RoleCategory.musician) ...<Widget>[
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: <Widget>[
                    ChoiceChip(
                      label: const Text('Todos'),
                      selected: _selectedInstrument == null,
                      onSelected: (_) =>
                          setState(() => _selectedInstrument = null),
                    ),
                    for (final inst in instruments) ...<Widget>[
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(inst),
                        selected: _selectedInstrument == inst,
                        onSelected: (sel) => setState(
                          () => _selectedInstrument = sel ? inst : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Mostrar también servidores de otros roles',
                  style: TextStyle(fontSize: 13),
                ),
                value: _includeNonSpecialists,
                onChanged: (v) => setState(() => _includeNonSpecialists = v),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: candidates.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              'No hay servidores disponibles con este filtro.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: cs.onSurfaceVariant),
                            ),
                            if (!_includeNonSpecialists) ...<Widget>[
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: () => setState(
                                  () => _includeNonSpecialists = true,
                                ),
                                child: const Text('Mostrar todo el equipo'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      itemCount: candidates.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final rec = candidates[index];
                        final s = rec.server;
                        final summary = rec.summary;
                        final instrumentToUse = _selectedInstrument ??
                            (s.instruments.isNotEmpty
                                ? s.instruments.first
                                : null);

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 4,
                          ),
                          leading: CircleAvatar(
                            radius: 18,
                            backgroundColor: wc.bgFor(rec.projectedLevel),
                            child: Text(
                              s.initials,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: wc.fgFor(rec.projectedLevel),
                              ),
                            ),
                          ),
                          title: Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  s.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusBadge.workload(
                                context: context,
                                level: rec.projectedLevel,
                                customLabel: rec.reasonTag,
                                compact: true,
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const SizedBox(height: 2),
                              Text(
                                '${summary.servicesThisMonth} cultos mes · ${summary.sundaysThisMonth} dom. · ${summary.recentServicesTotal} últ. meses',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurfaceVariant,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (s.instruments.isNotEmpty ||
                                  rec.alreadyInOtherSlotSameDay ||
                                  rec.alreadyInThisSlotDifferentRole ||
                                  s.notes.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 2),
                                Text(
                                  <String>[
                                    if (s.instruments.isNotEmpty)
                                      s.instruments.join(', '),
                                    if (rec.alreadyInOtherSlotSameDay)
                                      'Ya está en el otro culto hoy',
                                    if (rec.alreadyInThisSlotDifferentRole)
                                      'Ya tiene otro rol en este culto',
                                    if (s.notes.isNotEmpty) s.notes,
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: cs.primary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          trailing: Icon(
                            Icons.add_circle_outline_rounded,
                            color: cs.primary,
                          ),
                          onTap: () {
                            Navigator.pop(
                              context,
                              PickedServerResult(
                                server: s,
                                instrument: widget.role == RoleCategory.musician
                                    ? instrumentToUse
                                    : null,
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
            if (widget.onCreateNewServer != null) ...<Widget>[
              const Divider(height: 1),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final created = await widget.onCreateNewServer!();
                        if (created != null && context.mounted) {
                          Navigator.pop(
                            context,
                            PickedServerResult(
                              server: created,
                              instrument: widget.role == RoleCategory.musician
                                  ? (_selectedInstrument ??
                                        (created.instruments.isNotEmpty
                                            ? created.instruments.first
                                            : null))
                                  : null,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                      label: const Text('Registrar nuevo servidor'),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

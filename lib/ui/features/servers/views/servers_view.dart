import 'package:flutter/material.dart';

import '../../../../domain/models/worship_server.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/servers_view_model.dart';
import 'server_form_sheet.dart';

class ServersView extends StatelessWidget {
  const ServersView({super.key, required this.viewModel});

  final ServersViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final servers = viewModel.filteredServers;
        final workload = viewModel.currentMonthWorkload();
        final instruments = viewModel.settings.availableInstruments;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Servidores'),
            actions: <Widget>[
              IconButton(
                tooltip: viewModel.showArchived
                    ? 'Ocultar archivados'
                    : 'Mostrar archivados',
                onPressed: () =>
                    viewModel.setShowArchived(!viewModel.showArchived),
                icon: Icon(
                  viewModel.showArchived
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_outlined,
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () =>
                ServerFormSheet.show(context, viewModel: viewModel),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: const Text('Nuevo servidor'),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: <Widget>[
                  TextField(
                    onChanged: viewModel.setSearchQuery,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                      hintText: 'Buscar servidor por nombre...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        ChoiceChip(
                          label: const Text('Todos'),
                          selected: viewModel.roleFilter == ServerFilter.all,
                          onSelected: (_) =>
                              viewModel.setRoleFilter(ServerFilter.all),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Músicos'),
                          selected:
                              viewModel.roleFilter == ServerFilter.musicians &&
                              viewModel.instrumentFilter == null,
                          onSelected: (_) {
                            viewModel.setInstrumentFilter(null);
                            viewModel.setRoleFilter(ServerFilter.musicians);
                          },
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Voz Principal'),
                          selected:
                              viewModel.roleFilter == ServerFilter.leadVocals,
                          onSelected: (_) =>
                              viewModel.setRoleFilter(ServerFilter.leadVocals),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Voces de Apoyo'),
                          selected:
                              viewModel.roleFilter ==
                              ServerFilter.backingVocals,
                          onSelected: (_) => viewModel.setRoleFilter(
                            ServerFilter.backingVocals,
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
                  const SizedBox(height: 16),
                  if (!viewModel.hasAnyServers)
                    EmptyStateCard(
                      icon: Icons.groups_outlined,
                      title: 'Registra tu equipo una sola vez',
                      description:
                          'Agrega los músicos, voces principales y voces de apoyo para asignarlos en segundos a cualquier domingo.',
                      primaryActionLabel: 'Agregar primer servidor',
                      onPrimaryAction: () =>
                          ServerFormSheet.show(context, viewModel: viewModel),
                      secondaryActionLabel: 'Cargar equipo de ejemplo',
                      onSecondaryAction: viewModel.loadSampleData,
                    )
                  else if (servers.isEmpty)
                    EmptyStateCard(
                      icon: Icons.search_off_rounded,
                      title: 'Sin coincidencias',
                      description:
                          'No hay servidores que coincidan con el filtro o búsqueda actual.',
                      primaryActionLabel: 'Limpiar filtros',
                      onPrimaryAction: () {
                        viewModel.setSearchQuery('');
                        viewModel.setRoleFilter(ServerFilter.all);
                      },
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
                        itemCount: servers.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final server = servers[index];
                          final summary = workload[server.id];
                          return _ServerRow(
                            server: server,
                            servicesThisMonth: summary?.servicesThisMonth ?? 0,
                            sundaysThisMonth: summary?.sundaysThisMonth ?? 0,
                            workload: summary,
                            onTap: () => ServerFormSheet.show(
                              context,
                              viewModel: viewModel,
                              existing: server,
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

class _ServerRow extends StatelessWidget {
  const _ServerRow({
    required this.server,
    required this.servicesThisMonth,
    required this.sundaysThisMonth,
    required this.workload,
    required this.onTap,
  });

  final WorshipServer server;
  final int servicesThisMonth;
  final int sundaysThisMonth;
  final dynamic workload;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tags = server.roleSummaryTags;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              radius: 20,
              backgroundColor: server.isActive
                  ? cs.primaryContainer
                  : context.workloadColors.surfaceAlt,
              child: Text(
                server.initials,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: server.isActive ? cs.primary : cs.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          server.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: server.isActive
                                ? cs.onSurface
                                : cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (!server.isActive) ...<Widget>[
                        const SizedBox(width: 6),
                        StatusBadge(
                          label: 'Archivado',
                          foreground: cs.onSurfaceVariant,
                          background: context.workloadColors.surfaceAlt,
                          compact: true,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tags.isEmpty ? 'Sin roles asignados' : tags.join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  if (server.notes.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      server.notes,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (workload != null)
              StatusBadge.workload(
                context: context,
                level: workload.level,
                customLabel: '$servicesThisMonth c · $sundaysThisMonth d',
                compact: true,
              ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              color: cs.onSurfaceVariant,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

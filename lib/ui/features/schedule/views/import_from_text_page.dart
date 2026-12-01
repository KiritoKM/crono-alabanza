import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/schedule_import_models.dart';
import '../../../../domain/models/server_role.dart';
import '../../../../domain/models/service_slot.dart';
import '../../../../domain/use_cases/sunday_calendar_helper.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/import_text_view_model.dart';

class ImportFromTextPage extends StatefulWidget {
  const ImportFromTextPage({super.key, required this.viewModel});

  final ImportTextViewModel viewModel;

  @override
  State<ImportFromTextPage> createState() => _ImportFromTextPageState();
}

class _ImportFromTextPageState extends State<ImportFromTextPage> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.viewModel.rawText);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text ?? '';
    if (text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('El portapapeles está vacío.')),
        );
      }
      return;
    }
    _textController.text = text;
  }

  void _analyze() {
    final error = widget.viewModel.analyzeText(_textController.text);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  Future<void> _apply() async {
    final result = await widget.viewModel.applyImport();
    if (mounted) {
      Navigator.pop(context, result);
    }
  }

  Future<void> _promptAddInstrument(
    String? unresolvedKey,
    List<String> currentInstruments,
  ) async {
    final controller = TextEditingController();
    final added = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo instrumento'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Ej. Violín, Saxofón'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Agregar'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (added != null && added.isNotEmpty) {
      await widget.viewModel.addCustomInstrument(added);
      if (unresolvedKey != null) {
        widget.viewModel.configureNewServer(
          unresolvedKey,
          instruments: <String>[...currentInstruments, added],
        );
      }
    }
  }

  Future<void> _openEntryEditor({
    required int dayNumber,
    required String timeLabel,
    required ParsedPersonEntry entry,
  }) async {
    final vm = widget.viewModel;
    final server = vm.findExistingServer(entry.matchedServerId);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _EntryRoleEditorSheet(
        entry: entry,
        serverInstruments: server?.instruments ?? const <String>[],
        allInstruments: vm.settings.availableInstruments,
        hasExistingServer: server != null,
        onSave: (role, instrument, saveToProfile) {
          vm.overrideEntryRole(
            dayNumber: dayNumber,
            timeLabel: timeLabel,
            entryId: entry.entryId,
            role: role,
            instrument: instrument,
            saveRoleToProfile: saveToProfile,
          );
        },
        onAddInstrument: (name) => vm.addCustomInstrument(name),
        onRemove: () {
          vm.removeEntry(
            dayNumber: dayNumber,
            timeLabel: timeLabel,
            entryId: entry.entryId,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final cs = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              vm.isReviewStep ? 'Revisar cronograma' : 'Importar desde texto',
            ),
            actions: <Widget>[
              if (vm.isReviewStep)
                TextButton.icon(
                  onPressed: vm.backToEditText,
                  icon: const Icon(Icons.edit_note_rounded, size: 19),
                  label: const Text('Editar texto'),
                ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: vm.isReviewStep
                  ? _buildReviewStep(context, vm, cs)
                  : _buildPasteStep(context, vm, cs),
            ),
          ),
          bottomNavigationBar: vm.isReviewStep
              ? SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      border: Border(top: BorderSide(color: cs.outline)),
                    ),
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (vm.unresolvedPendingCount > 0)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'Configura ${vm.unresolvedPendingCount} ${vm.unresolvedPendingCount == 1 ? 'servidor nuevo' : 'servidores nuevos'} arriba para continuar.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color:
                                        context.workloadColors.moderateFg,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: vm.canApply ? _apply : null,
                                icon: const Icon(Icons.check_rounded, size: 18),
                                label: Text(
                                  vm.isApplying
                                      ? 'Aplicando...'
                                      : 'Aplicar al cronograma',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  Widget _buildPasteStep(
    BuildContext context,
    ImportTextViewModel vm,
    ColorScheme cs,
  ) {
    return ListView(
      key: const ValueKey<String>('paste_step_list'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
      children: <Widget>[
        _MonthPickerBar(
          title: vm.targetMonthTitle,
          onPrev: vm.prevMonth,
          onNext: vm.nextMonth,
        ),
        const SizedBox(height: 14),
        Text(
          'Pega el texto tal como lo envían por WhatsApp. La app detectará los domingos, horarios, eventos especiales y clasificará a los músicos, voces principales y coros.',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.4,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: _pasteFromClipboard,
              icon: const Icon(Icons.content_paste_rounded, size: 18),
              label: const Text('Pegar del portapapeles'),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => _textController.clear(),
              child: const Text('Limpiar'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _textController,
          minLines: 11,
          maxLines: 20,
          decoration: const InputDecoration(
            alignLabelWithHint: true,
            hintText:
                '*06*\nEN AMBOS ALABANZA ADA\n\n*13*\n( *8:00am* )\nDavid\nDanny\nMayra\n\nDiana\n\n( *10:00am* )\n...',
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _analyze,
            icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
            label: const Text('Analizar y organizar'),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewStep(
    BuildContext context,
    ImportTextViewModel vm,
    ColorScheme cs,
  ) {
    final draft = vm.draft!;
    final wc = context.workloadColors;
    final unresolvedList = draft.unresolvedByKey.values.toList(growable: false);

    return ListView(
      key: const ValueKey<String>('review_step_list'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
      children: <Widget>[
        _MonthPickerBar(
          title: vm.targetMonthTitle,
          onPrev: vm.prevMonth,
          onNext: vm.nextMonth,
        ),
        if (draft.suggestedMonth != null) ...<Widget>[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.event_note_rounded, size: 19, color: cs.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Los días del texto coinciden con los domingos de ${SundayCalendarHelper.monthTitle(draft.suggestedMonth!.year, draft.suggestedMonth!.month)}.',
                    style: TextStyle(fontSize: 13, color: cs.onSurface),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => vm.setTargetMonth(
                    draft.suggestedMonth!.year,
                    draft.suggestedMonth!.month,
                  ),
                  child: const Text('Cambiar'),
                ),
              ],
            ),
          ),
        ],
        if (unresolvedList.isNotEmpty) ...<Widget>[
          const SizedBox(height: 18),
          const Text(
            'Servidores nuevos o por confirmar',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Escoge si cada persona es músico (y su instrumento), voz principal, voces de apoyo, o si coincide con alguien ya registrado.',
            style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          for (final item in unresolvedList) ...<Widget>[
            _UnresolvedServerCard(
              item: item,
              availableInstruments: vm.settings.availableInstruments,
              onLinkExisting: (id) =>
                  vm.linkUnresolvedToExisting(item.normalizedKey, id),
              onSwitchToCreateNew: () =>
                  vm.setUnresolvedCreateNewMode(item.normalizedKey),
              onToggleInstrument: (inst, selected) {
                final updated = Set<String>.from(item.newInstruments);
                if (selected) {
                  updated.add(inst);
                } else {
                  updated.remove(inst);
                }
                vm.configureNewServer(
                  item.normalizedKey,
                  instruments: updated.toList(growable: false),
                );
              },
              onToggleLead: (v) =>
                  vm.configureNewServer(item.normalizedKey, canLeadVocal: v),
              onToggleBacking: (v) =>
                  vm.configureNewServer(item.normalizedKey, canBackingVocal: v),
              onAddCustomInstrument: () => _promptAddInstrument(
                item.normalizedKey,
                item.newInstruments,
              ),
              onIgnore: () => vm.ignoreUnresolved(item.normalizedKey),
            ),
            const SizedBox(height: 10),
          ],
        ],
        const SizedBox(height: 18),
        const Text(
          'Vista previa organizada',
          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'Toca cualquier nombre para cambiar si va como pianista, otro instrumento, voz principal o voces de apoyo.',
          style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        for (final sunday in draft.sundays) ...<Widget>[
          _SundayPreviewCard(
            sunday: sunday,
            youthLabel: vm.settings.youthLabel,
            pastorLabel: vm.settings.pastorLabel,
            generalLabel: vm.settings.generalTeamLabel,
            onTapEntry: (timeLabel, entry) => _openEntryEditor(
              dayNumber: sunday.dayNumber,
              timeLabel: timeLabel,
              entry: entry,
            ),
            wc: wc,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _MonthPickerBar extends StatelessWidget {
  const _MonthPickerBar({
    required this.title,
    required this.onPrev,
    required this.onNext,
  });

  final String title;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outline),
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: 'Mes anterior',
            onPressed: onPrev,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            tooltip: 'Mes siguiente',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _UnresolvedServerCard extends StatelessWidget {
  const _UnresolvedServerCard({
    required this.item,
    required this.availableInstruments,
    required this.onLinkExisting,
    required this.onSwitchToCreateNew,
    required this.onToggleInstrument,
    required this.onToggleLead,
    required this.onToggleBacking,
    required this.onAddCustomInstrument,
    required this.onIgnore,
  });

  final UnresolvedServerDraft item;
  final List<String> availableInstruments;
  final ValueChanged<String> onLinkExisting;
  final VoidCallback onSwitchToCreateNew;
  final void Function(String instrument, bool selected) onToggleInstrument;
  final ValueChanged<bool> onToggleLead;
  final ValueChanged<bool> onToggleBacking;
  final VoidCallback onAddCustomInstrument;
  final VoidCallback onIgnore;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final wc = context.workloadColors;
    final match = item.closestMatch;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.isResolved
              ? wc.freshFg.withValues(alpha: 0.4)
              : wc.moderateFg.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${item.rawName} · ${item.occurrencesCount} ${item.occurrencesCount == 1 ? 'vez' : 'veces'}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              StatusBadge(
                label: item.action == UnresolvedAction.ignore
                    ? 'Omitido'
                    : (item.isResolved ? 'Listo' : 'Pendiente'),
                foreground: item.isResolved ? wc.freshFg : wc.moderateFg,
                background: item.isResolved ? wc.freshBg : wc.moderateBg,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              if (match != null)
                ChoiceChip(
                  label: Text('Vincular con ${match.server.name}'),
                  selected:
                      item.action == UnresolvedAction.linkExisting &&
                      item.linkedServerId == match.server.id,
                  onSelected: (_) => onLinkExisting(match.server.id),
                ),
              ChoiceChip(
                label: const Text('Crear como nuevo'),
                selected: item.action == UnresolvedAction.createNew,
                onSelected: (_) => onSwitchToCreateNew(),
              ),
              ChoiceChip(
                label: const Text('Omitir'),
                selected: item.action == UnresolvedAction.ignore,
                onSelected: (_) => onIgnore(),
              ),
            ],
          ),
          if (item.action == UnresolvedAction.createNew) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                FilterChip(
                  label: const Text('Voz Principal'),
                  selected: item.newCanLeadVocal,
                  onSelected: onToggleLead,
                ),
                FilterChip(
                  label: const Text('Voces de Apoyo'),
                  selected: item.newCanBackingVocal,
                  onSelected: onToggleBacking,
                ),
                for (final inst in availableInstruments)
                  FilterChip(
                    label: Text(inst),
                    selected: item.newInstruments.contains(inst),
                    onSelected: (sel) => onToggleInstrument(inst, sel),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Otro'),
                  onPressed: onAddCustomInstrument,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SundayPreviewCard extends StatelessWidget {
  const _SundayPreviewCard({
    required this.sunday,
    required this.youthLabel,
    required this.pastorLabel,
    required this.generalLabel,
    required this.onTapEntry,
    required this.wc,
  });

  final ParsedSundayDraft sunday;
  final String youthLabel;
  final String pastorLabel;
  final String generalLabel;
  final void Function(String timeLabel, ParsedPersonEntry entry) onTapEntry;
  final WorkloadColors wc;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dayLabel = 'Domingo ${sunday.dayNumber.toString().padLeft(2, '0')}';

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: sunday.isValidSundayInMonth
              ? cs.outline
              : wc.overloadedFg.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Row(
              children: <Widget>[
                Text(
                  dayLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                if (!sunday.isValidSundayInMonth)
                  StatusBadge(
                    label: 'No es domingo en este mes',
                    foreground: wc.overloadedFg,
                    background: wc.overloadedBg,
                    compact: true,
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          _SlotPreviewSection(
            slot: sunday.service8am,
            displayTime: '8:00 AM',
            youthLabel: youthLabel,
            pastorLabel: pastorLabel,
            generalLabel: generalLabel,
            onTapEntry: (e) => onTapEntry('8:00AM', e),
            wc: wc,
          ),
          const Divider(height: 1),
          _SlotPreviewSection(
            slot: sunday.service10am,
            displayTime: '10:00 AM',
            youthLabel: youthLabel,
            pastorLabel: pastorLabel,
            generalLabel: generalLabel,
            onTapEntry: (e) => onTapEntry('10:00AM', e),
            wc: wc,
          ),
        ],
      ),
    );
  }
}

class _SlotPreviewSection extends StatelessWidget {
  const _SlotPreviewSection({
    required this.slot,
    required this.displayTime,
    required this.youthLabel,
    required this.pastorLabel,
    required this.generalLabel,
    required this.onTapEntry,
    required this.wc,
  });

  final ParsedSlotDraft slot;
  final String displayTime;
  final String youthLabel;
  final String pastorLabel;
  final String generalLabel;
  final ValueChanged<ParsedPersonEntry> onTapEntry;
  final WorkloadColors wc;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final musicians = slot.entries
        .where((e) => e.assignedRole == RoleCategory.musician)
        .toList(growable: false);
    final leads = slot.entries
        .where((e) => e.assignedRole == RoleCategory.leadVocal)
        .toList(growable: false);
    final backing = slot.entries
        .where((e) => e.assignedRole == RoleCategory.backingVocal)
        .toList(growable: false);
    final unassigned = slot.entries
        .where((e) => e.assignedRole == null)
        .toList(growable: false);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            displayTime,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: cs.primary,
            ),
          ),
          const SizedBox(height: 6),
          if (slot.mode == ServiceMode.youthMinistry)
            StatusBadge(
              label: youthLabel,
              foreground: wc.specialFg,
              background: wc.specialBg,
            )
          else if (slot.mode == ServiceMode.pastorLed)
            StatusBadge(
              label: pastorLabel,
              foreground: wc.specialFg,
              background: wc.specialBg,
            )
          else if (!slot.hasContent)
            Text(
              'Sin asignaciones en el texto',
              style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
            )
          else ...<Widget>[
            if (slot.mode == ServiceMode.generalFasting) ...<Widget>[
              StatusBadge(
                label: generalLabel,
                foreground: wc.specialFg,
                background: wc.specialBg,
              ),
              const SizedBox(height: 8),
            ],
            if (slot.mode == ServiceMode.customSpecial) ...<Widget>[
              StatusBadge(
                label: slot.customLabel ?? 'EVENTO ESPECIAL',
                foreground: wc.specialFg,
                background: wc.specialBg,
              ),
              const SizedBox(height: 8),
            ],
            if (musicians.isNotEmpty)
              _RoleChipGroup(
                heading: 'Músicos',
                entries: musicians,
                onTapEntry: onTapEntry,
                wc: wc,
              ),
            if (leads.isNotEmpty)
              _RoleChipGroup(
                heading: 'Voz Principal',
                entries: leads,
                onTapEntry: onTapEntry,
                wc: wc,
              ),
            if (backing.isNotEmpty)
              _RoleChipGroup(
                heading: 'Voces de Apoyo',
                entries: backing,
                onTapEntry: onTapEntry,
                wc: wc,
              ),
            if (unassigned.isNotEmpty)
              _RoleChipGroup(
                heading: 'Por asignar rol',
                entries: unassigned,
                onTapEntry: onTapEntry,
                wc: wc,
              ),
          ],
        ],
      ),
    );
  }
}

class _RoleChipGroup extends StatelessWidget {
  const _RoleChipGroup({
    required this.heading,
    required this.entries,
    required this.onTapEntry,
    required this.wc,
  });

  final String heading;
  final List<ParsedPersonEntry> entries;
  final ValueChanged<ParsedPersonEntry> onTapEntry;
  final WorkloadColors wc;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            heading,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final entry in entries)
                ActionChip(
                  backgroundColor: entry.assignedRole == null
                      ? wc.moderateBg
                      : cs.primaryContainer,
                  side: BorderSide(
                    color: entry.needsAttention
                        ? wc.moderateFg.withValues(alpha: 0.45)
                        : cs.primary.withValues(alpha: 0.2),
                  ),
                  label: Text(
                    entry.assignedRole == RoleCategory.musician &&
                            entry.assignedInstrument != null
                        ? '${entry.rawName} · ${entry.assignedInstrument}'
                        : entry.assignedRole == RoleCategory.musician &&
                              entry.assignedInstrument == null
                        ? '${entry.rawName} · Elegir instrumento'
                        : entry.rawName,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: cs.onSurface,
                    ),
                  ),
                  onPressed: () => onTapEntry(entry),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EntryRoleEditorSheet extends StatefulWidget {
  const _EntryRoleEditorSheet({
    required this.entry,
    required this.serverInstruments,
    required this.allInstruments,
    required this.hasExistingServer,
    required this.onSave,
    required this.onAddInstrument,
    required this.onRemove,
  });

  final ParsedPersonEntry entry;
  final List<String> serverInstruments;
  final List<String> allInstruments;
  final bool hasExistingServer;
  final void Function(RoleCategory role, String? instrument, bool saveToProfile)
  onSave;
  final Future<void> Function(String name) onAddInstrument;
  final VoidCallback onRemove;

  @override
  State<_EntryRoleEditorSheet> createState() => _EntryRoleEditorSheetState();
}

class _EntryRoleEditorSheetState extends State<_EntryRoleEditorSheet> {
  late RoleCategory _role;
  String? _instrument;
  bool _saveToProfile = false;
  late List<String> _instruments;

  @override
  void initState() {
    super.initState();
    _role = widget.entry.assignedRole ?? RoleCategory.musician;
    _instrument =
        widget.entry.assignedInstrument ??
        (widget.serverInstruments.isNotEmpty
            ? widget.serverInstruments.first
            : widget.allInstruments.firstOrNull);
    _saveToProfile = widget.entry.saveRoleToProfile;
    _instruments = List<String>.from(widget.allInstruments);
  }

  Future<void> _addInstrument() async {
    final controller = TextEditingController();
    final added = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo instrumento'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Agregar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (added != null && added.isNotEmpty) {
      await widget.onAddInstrument(added);
      setState(() {
        if (!_instruments.contains(added)) _instruments.add(added);
        _instrument = added;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Rol para ${widget.entry.rawName}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    widget.onRemove();
                    Navigator.pop(context);
                  },
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: context.workloadColors.overloadedFg,
                  ),
                  label: Text(
                    'Quitar',
                    style: TextStyle(
                      color: context.workloadColors.overloadedFg,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<RoleCategory>(
              segments: const <ButtonSegment<RoleCategory>>[
                ButtonSegment<RoleCategory>(
                  value: RoleCategory.musician,
                  label: Text('Músico'),
                ),
                ButtonSegment<RoleCategory>(
                  value: RoleCategory.leadVocal,
                  label: Text('Voz Princ.'),
                ),
                ButtonSegment<RoleCategory>(
                  value: RoleCategory.backingVocal,
                  label: Text('Coros'),
                ),
              ],
              selected: <RoleCategory>{_role},
              onSelectionChanged: (sel) => setState(() => _role = sel.first),
            ),
            if (_role == RoleCategory.musician) ...<Widget>[
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Instrumento en este culto',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addInstrument,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Otro'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final inst in _instruments)
                    ChoiceChip(
                      label: Text(inst),
                      selected: _instrument == inst,
                      onSelected: (_) => setState(() => _instrument = inst),
                    ),
                ],
              ),
            ],
            if (widget.hasExistingServer) ...<Widget>[
              const SizedBox(height: 10),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Guardar también este rol en el perfil de ${widget.entry.rawName}',
                  style: const TextStyle(fontSize: 13),
                ),
                value: _saveToProfile,
                onChanged: (v) => setState(() => _saveToProfile = v),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  widget.onSave(
                    _role,
                    _role == RoleCategory.musician ? _instrument : null,
                    _saveToProfile,
                  );
                  Navigator.pop(context);
                },
                child: const Text('Guardar cambio'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

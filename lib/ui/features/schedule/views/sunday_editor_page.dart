import 'package:flutter/material.dart';

import '../../../../domain/models/monthly_schedule.dart';
import '../../../../domain/models/server_role.dart';
import '../../../../domain/models/service_slot.dart';
import '../../../../domain/models/workload_stats.dart';
import '../../../../domain/models/worship_server.dart';
import '../../../../domain/use_cases/sunday_calendar_helper.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/overload_banner.dart';
import '../view_models/schedule_view_model.dart';
import 'server_picker_sheet.dart';

class SundayEditorPage extends StatefulWidget {
  const SundayEditorPage({
    super.key,
    required this.viewModel,
    required this.initialSunday,
    this.initialTimeLabel = '8:00AM',
    this.onCreateNewServer,
  });

  final ScheduleViewModel viewModel;
  final SundaySchedule initialSunday;
  final String initialTimeLabel;
  final Future<WorshipServer?> Function()? onCreateNewServer;

  @override
  State<SundayEditorPage> createState() => _SundayEditorPageState();
}

class _SundayEditorPageState extends State<SundayEditorPage> {
  late SundaySchedule _sunday;
  late String _activeTimeLabel;
  bool _applyModeToBoth = false;
  late TextEditingController _customLabelController;

  @override
  void initState() {
    super.initState();
    _sunday = widget.initialSunday;
    _activeTimeLabel = widget.initialTimeLabel;
    _customLabelController = TextEditingController(
      text: _activeSlot.customLabel ?? '',
    );
  }

  @override
  void dispose() {
    _customLabelController.dispose();
    super.dispose();
  }

  ServiceSlot get _activeSlot =>
      _activeTimeLabel == '8:00AM' ? _sunday.service8am : _sunday.service10am;

  Future<void> _saveSlot(ServiceSlot updatedSlot) async {
    final updatedSunday = _activeTimeLabel == '8:00AM'
        ? _sunday.copyWith(service8am: updatedSlot)
        : _sunday.copyWith(service10am: updatedSlot);
    setState(() => _sunday = updatedSunday);
    await widget.viewModel.updateSunday(updatedSunday);
  }

  Future<void> _saveSunday(SundaySchedule updatedSunday) async {
    setState(() => _sunday = updatedSunday);
    await widget.viewModel.updateSunday(updatedSunday);
  }

  void _switchTimeTab(String timeLabel) {
    setState(() {
      _activeTimeLabel = timeLabel;
      _customLabelController.text = _activeSlot.customLabel ?? '';
    });
  }

  Future<void> _changeMode(ServiceMode mode) async {
    final defaultIncludeBacking = mode == ServiceMode.generalFasting;
    final updatedActive = _activeSlot.copyWith(
      mode: mode,
      includeBackingVocalsInSpecial: mode == ServiceMode.customSpecial
          ? _activeSlot.includeBackingVocalsInSpecial
          : defaultIncludeBacking,
    );

    if (_applyModeToBoth && mode != ServiceMode.regular) {
      final other = _activeTimeLabel == '8:00AM'
          ? _sunday.service10am
          : _sunday.service8am;
      final updatedOther = other.copyWith(
        mode: mode,
        customLabel: updatedActive.customLabel,
        includeBackingVocalsInSpecial:
            updatedActive.includeBackingVocalsInSpecial,
      );
      await _saveSunday(
        _activeTimeLabel == '8:00AM'
            ? _sunday.copyWith(
                service8am: updatedActive,
                service10am: updatedOther,
              )
            : _sunday.copyWith(
                service8am: updatedOther,
                service10am: updatedActive,
              ),
      );
    } else {
      await _saveSlot(updatedActive);
    }
  }

  Future<void> _copyToOtherSlot() async {
    final targetTime = _activeTimeLabel == '8:00AM' ? '10:00AM' : '8:00AM';
    final copied = _activeSlot.copyWith(timeLabel: targetTime);
    final updated = _activeTimeLabel == '8:00AM'
        ? _sunday.copyWith(service10am: copied)
        : _sunday.copyWith(service8am: copied);
    await _saveSunday(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Equipo copiado de $_activeTimeLabel a $targetTime.'),
        ),
      );
    }
  }

  Future<void> _autoFillBalanced() async {
    final previous = _activeSlot;
    final suggested = widget.viewModel.suggestBalancedSlot(
      sunday: _sunday,
      timeLabel: _activeTimeLabel,
    );
    await _saveSlot(suggested);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Equipo equilibrado sugerido para $_activeTimeLabel.'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => _saveSlot(previous),
        ),
      ),
    );
  }

  Future<void> _pickAndAdd(RoleCategory role) async {
    final slot = _activeSlot;
    final alreadyInRole = switch (role) {
      RoleCategory.musician => slot.musicians.map((m) => m.serverId).toSet(),
      RoleCategory.leadVocal => slot.leadVocalIds.toSet(),
      RoleCategory.backingVocal => slot.backingVocalIds.toSet(),
    };

    final result = await ServerPickerSheet.show(
      context,
      viewModel: widget.viewModel,
      sunday: _sunday,
      timeLabel: _activeTimeLabel,
      role: role,
      alreadyAssignedIdsInRole: alreadyInRole,
      onCreateNewServer: widget.onCreateNewServer,
    );
    if (result == null) return;

    switch (role) {
      case RoleCategory.musician:
        await _saveSlot(
          slot.copyWith(
            musicians: <MusicianAssignment>[
              ...slot.musicians,
              MusicianAssignment(
                serverId: result.server.id,
                instrument: result.instrument,
              ),
            ],
          ),
        );
      case RoleCategory.leadVocal:
        await _saveSlot(
          slot.copyWith(
            leadVocalIds: <String>[...slot.leadVocalIds, result.server.id],
          ),
        );
      case RoleCategory.backingVocal:
        await _saveSlot(
          slot.copyWith(
            backingVocalIds: <String>[
              ...slot.backingVocalIds,
              result.server.id,
            ],
          ),
        );
    }
  }

  Future<void> _swapServer({
    required RoleCategory role,
    required String oldServerId,
    required WorshipServer newServer,
    String? instrument,
  }) async {
    final slot = _activeSlot;
    switch (role) {
      case RoleCategory.musician:
        final updated = slot.musicians.map((m) {
          if (m.serverId != oldServerId) return m;
          return MusicianAssignment(
            serverId: newServer.id,
            instrument:
                instrument ??
                m.instrument ??
                (newServer.instruments.isNotEmpty
                    ? newServer.instruments.first
                    : null),
          );
        }).toList(growable: false);
        await _saveSlot(slot.copyWith(musicians: updated));
      case RoleCategory.leadVocal:
        final updated = slot.leadVocalIds
            .map((id) => id == oldServerId ? newServer.id : id)
            .toList(growable: false);
        await _saveSlot(slot.copyWith(leadVocalIds: updated));
      case RoleCategory.backingVocal:
        final updated = slot.backingVocalIds
            .map((id) => id == oldServerId ? newServer.id : id)
            .toList(growable: false);
        await _saveSlot(slot.copyWith(backingVocalIds: updated));
    }
  }

  List<({OverloadRecommendationAlert alert, RoleCategory role, String? instrument})>
  _collectSlotWarnings(ServiceSlot slot) {
    final warnings =
        <
          ({
            OverloadRecommendationAlert alert,
            RoleCategory role,
            String? instrument,
          })
        >[];
    final seen = <String>{};

    if (slot.showsMusiciansAndLead) {
      for (final m in slot.musicians) {
        final server = widget.viewModel.findServer(m.serverId);
        if (server == null) continue;
        final alert = widget.viewModel.evaluateSlotServerWarning(
          server: server,
          sunday: _sunday,
          timeLabel: slot.timeLabel,
          role: RoleCategory.musician,
          instrument: m.instrument,
        );
        if (alert != null && seen.add('${server.id}|musician|${m.instrument}')) {
          warnings.add((
            alert: alert,
            role: RoleCategory.musician,
            instrument: m.instrument,
          ));
        }
      }
      for (final id in slot.leadVocalIds) {
        final server = widget.viewModel.findServer(id);
        if (server == null) continue;
        final alert = widget.viewModel.evaluateSlotServerWarning(
          server: server,
          sunday: _sunday,
          timeLabel: slot.timeLabel,
          role: RoleCategory.leadVocal,
        );
        if (alert != null && seen.add('${server.id}|lead')) {
          warnings.add((
            alert: alert,
            role: RoleCategory.leadVocal,
            instrument: null,
          ));
        }
      }
    }

    if (slot.showsBackingVocals) {
      for (final id in slot.backingVocalIds) {
        final server = widget.viewModel.findServer(id);
        if (server == null) continue;
        final alert = widget.viewModel.evaluateSlotServerWarning(
          server: server,
          sunday: _sunday,
          timeLabel: slot.timeLabel,
          role: RoleCategory.backingVocal,
        );
        if (alert != null && seen.add('${server.id}|backing')) {
          warnings.add((
            alert: alert,
            role: RoleCategory.backingVocal,
            instrument: null,
          ));
        }
      }
    }

    return warnings;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final wc = context.workloadColors;
        final slot = _activeSlot;
        final otherTime = _activeTimeLabel == '8:00AM' ? '10:00AM' : '8:00AM';
        final warnings = _collectSlotWarnings(slot);
        final monthName = SundayCalendarHelper.monthNameOnly(
          _sunday.date.month,
        );

        return Scaffold(
          appBar: AppBar(
            title: Text('${_sunday.displayTitle} · $monthName'),
            actions: <Widget>[
              TextButton.icon(
                onPressed: _copyToOtherSlot,
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: Text('Copiar a $otherTime'),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: <Widget>[
                  SegmentedButton<String>(
                    segments: const <ButtonSegment<String>>[
                      ButtonSegment<String>(
                        value: '8:00AM',
                        label: Text('8:00 AM'),
                      ),
                      ButtonSegment<String>(
                        value: '10:00AM',
                        label: Text('10:00 AM'),
                      ),
                    ],
                    selected: <String>{_activeTimeLabel},
                    onSelectionChanged: (sel) => _switchTimeTab(sel.first),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Modalidad del culto',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final mode in ServiceMode.values)
                        ChoiceChip(
                          label: Text(mode.label),
                          selected: slot.mode == mode,
                          onSelected: (_) => _changeMode(mode),
                        ),
                    ],
                  ),
                  if (slot.mode != ServiceMode.regular) ...<Widget>[
                    const SizedBox(height: 6),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Aplicar esta modalidad a ambos cultos del domingo',
                        style: TextStyle(fontSize: 13),
                      ),
                      value: _applyModeToBoth,
                      onChanged: (v) async {
                        setState(() => _applyModeToBoth = v);
                        if (v) await _changeMode(slot.mode);
                      },
                    ),
                  ],
                  if (slot.mode == ServiceMode.customSpecial) ...<Widget>[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _customLabelController,
                      decoration: const InputDecoration(
                        labelText: 'Texto que aparecerá en el PDF',
                        hintText: 'Ej. CULTO MISIONERO, SANTA CENA',
                      ),
                      onChanged: (val) => _saveSlot(
                        slot.copyWith(customLabel: val),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Incluir sección de Voces de Apoyo',
                        style: TextStyle(fontSize: 13.5),
                      ),
                      value: slot.includeBackingVocalsInSpecial,
                      onChanged: (v) => _saveSlot(
                        slot.copyWith(includeBackingVocalsInSpecial: v),
                      ),
                    ),
                  ],
                  if (slot.mode == ServiceMode.youthMinistry ||
                      slot.mode == ServiceMode.pastorLed) ...<Widget>[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: wc.specialBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: wc.specialFg.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            slot.mode == ServiceMode.youthMinistry
                                ? widget.viewModel.settings.youthLabel
                                : widget.viewModel.settings.pastorLabel,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: wc.specialFg,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Este culto no suma carga al equipo regular de alabanza.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (slot.mode == ServiceMode.generalFasting) ...<Widget>[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: wc.specialBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: wc.specialFg.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        'En el PDF se mostrará "${widget.viewModel.settings.generalTeamLabel}" y debajo las Voces de Apoyo asignadas.',
                        style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                  ],
                  if (slot.mode == ServiceMode.regular) ...<Widget>[
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: widget.viewModel.hasAnyServers
                                ? _autoFillBalanced
                                : null,
                            icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                            label: const Text('Sugerir equipo equilibrado'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (warnings.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 14),
                    for (final w in warnings) ...<Widget>[
                      OverloadBanner(
                        alert: w.alert,
                        onSwapAlternative: (alt) => _swapServer(
                          role: w.role,
                          oldServerId: w.alert.overloadedServer.id,
                          newServer: alt,
                          instrument: w.instrument,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                  if (slot.showsMusiciansAndLead) ...<Widget>[
                    const SizedBox(height: 16),
                    _RoleAssignmentSection(
                      title: 'Músicos',
                      addLabel: 'Agregar músico',
                      onAdd: () => _pickAndAdd(RoleCategory.musician),
                      chips: <Widget>[
                        for (var i = 0; i < slot.musicians.length; i++)
                          _ServerChip(
                            label: () {
                              final m = slot.musicians[i];
                              final name =
                                  widget.viewModel.findServer(m.serverId)?.name ??
                                  'Servidor';
                              return m.instrument != null
                                  ? '$name · ${m.instrument}'
                                  : name;
                            }(),
                            onDelete: () {
                              final updated = List<MusicianAssignment>.from(
                                slot.musicians,
                              )..removeAt(i);
                              _saveSlot(slot.copyWith(musicians: updated));
                            },
                          ),
                      ],
                    ),
                    const Divider(height: 28),
                    _RoleAssignmentSection(
                      title: 'Voz Principal (Dirige)',
                      addLabel: 'Agregar voz principal',
                      onAdd: () => _pickAndAdd(RoleCategory.leadVocal),
                      chips: <Widget>[
                        for (var i = 0; i < slot.leadVocalIds.length; i++)
                          _ServerChip(
                            label:
                                widget.viewModel
                                    .findServer(slot.leadVocalIds[i])
                                    ?.name ??
                                'Servidor',
                            onDelete: () {
                              final updated = List<String>.from(
                                slot.leadVocalIds,
                              )..removeAt(i);
                              _saveSlot(slot.copyWith(leadVocalIds: updated));
                            },
                          ),
                      ],
                    ),
                  ],
                  if (slot.showsBackingVocals) ...<Widget>[
                    const Divider(height: 28),
                    _RoleAssignmentSection(
                      title: 'Voces de Apoyo (Coros)',
                      addLabel: 'Agregar voz de apoyo',
                      onAdd: () => _pickAndAdd(RoleCategory.backingVocal),
                      chips: <Widget>[
                        for (var i = 0; i < slot.backingVocalIds.length; i++)
                          _ServerChip(
                            label:
                                widget.viewModel
                                    .findServer(slot.backingVocalIds[i])
                                    ?.name ??
                                'Servidor',
                            onDelete: () {
                              final updated = List<String>.from(
                                slot.backingVocalIds,
                              )..removeAt(i);
                              _saveSlot(slot.copyWith(backingVocalIds: updated));
                            },
                          ),
                      ],
                    ),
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

class _RoleAssignmentSection extends StatelessWidget {
  const _RoleAssignmentSection({
    required this.title,
    required this.addLabel,
    required this.onAdd,
    required this.chips,
  });

  final String title;
  final String addLabel;
  final VoidCallback onAdd;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(addLabel),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (chips.isEmpty)
          Text(
            'Sin asignar todavía',
            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: chips,
          ),
      ],
    );
  }
}

class _ServerChip extends StatelessWidget {
  const _ServerChip({
    required this.label,
    required this.onDelete,
  });

  final String label;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InputChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: cs.onSurface,
        ),
      ),
      backgroundColor: cs.primaryContainer,
      side: BorderSide(color: cs.primary.withValues(alpha: 0.25)),
      deleteIcon: Icon(Icons.close_rounded, size: 16, color: cs.primary),
      onDeleted: onDelete,
    );
  }
}

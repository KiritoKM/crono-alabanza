import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/app_settings.dart';
import '../view_models/settings_view_model.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.viewModel});

  final SettingsViewModel viewModel;

  Future<void> _editNoteDialog(
    BuildContext context, {
    int? index,
    String initial = '',
  }) async {
    final controller = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index == null ? 'Agregar nota' : 'Editar nota ${index + 1}'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Escribe el texto de la nota para el PDF...',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result == null || result.isEmpty) return;
    final notes = List<String>.from(viewModel.settings.pdfNotes);
    if (index == null) {
      notes.add(result);
    } else {
      notes[index] = result;
    }
    await viewModel.updateSettings(
      viewModel.settings.copyWith(pdfNotes: notes),
    );
  }

  Future<void> _editSpecialLabelDialog(
    BuildContext context, {
    required String title,
    required String initial,
    required ValueChanged<String> onSave,
  }) async {
    final controller = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result.isNotEmpty) {
      onSave(result);
    }
  }

  Future<void> _addInstrumentDialog(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Agregar instrumento'),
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
    if (result != null && result.isNotEmpty) {
      await viewModel.addInstrument(result);
    }
  }

  Future<void> _exportBackupDialog(BuildContext context) async {
    final jsonText = viewModel.exportBackupJson();
    await Clipboard.setData(ClipboardData(text: jsonText));
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Respaldo copiado al portapapeles'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text(
                  'Guarda este texto en WhatsApp, Notas o Google Drive para restaurar tus servidores y cronogramas cuando quieras.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 10),
                SelectableText(
                  jsonText,
                  style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
                ),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Listo'),
          ),
        ],
      ),
    );
  }

  Future<void> _restoreBackupDialog(BuildContext context) async {
    final controller = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restaurar respaldo JSON'),
        content: SizedBox(
          width: 480,
          child: TextField(
            controller: controller,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: 'Pega aquí el texto JSON del respaldo...',
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (raw == null || raw.isEmpty) return;

    try {
      final result = await viewModel.restoreBackupJson(raw);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Respaldo restaurado: ${result.serverCount} servidores y ${result.scheduleCount} meses.',
            ),
          ),
        );
      }
    } on FormatException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  Future<void> _confirmLoadSampleData(BuildContext context) async {
    if (viewModel.hasExistingData) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Cargar datos de ejemplo'),
          content: const Text(
            'Esto reemplazará los servidores actuales y el cronograma del mes actual con los datos de ejemplo. ¿Deseas continuar?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Cargar'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await viewModel.loadSampleData();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Datos de ejemplo cargados.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final s = viewModel.settings;

        return Scaffold(
          appBar: AppBar(title: const Text('Ajustes')),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
                children: <Widget>[
                  _SectionHeader(
                    title: 'Encabezado del PDF (NOTA:)',
                    trailing: TextButton(
                      onPressed: viewModel.resetPdfNotes,
                      child: const Text('Restaurar'),
                    ),
                  ),
                  _SectionCard(
                    children: <Widget>[
                      for (var i = 0; i < s.pdfNotes.length; i++) ...<Widget>[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          leading: Text(
                            '${i + 1}.',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          ),
                          title: Text(
                            s.pdfNotes[i],
                            style: const TextStyle(fontSize: 13.5),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                tooltip: 'Editar nota',
                                icon: const Icon(Icons.edit_outlined, size: 19),
                                onPressed: () => _editNoteDialog(
                                  context,
                                  index: i,
                                  initial: s.pdfNotes[i],
                                ),
                              ),
                              if (s.pdfNotes.length > 1)
                                IconButton(
                                  tooltip: 'Eliminar nota',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                  ),
                                  onPressed: () {
                                    final updated = List<String>.from(s.pdfNotes)
                                      ..removeAt(i);
                                    viewModel.updateSettings(
                                      s.copyWith(pdfNotes: updated),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(Icons.add_rounded, color: cs.primary),
                        title: Text(
                          'Agregar nueva nota',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: cs.primary,
                          ),
                        ),
                        onTap: () => _editNoteDialog(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const _SectionHeader(title: 'Etiquetas de cultos especiales'),
                  _SectionCard(
                    children: <Widget>[
                      ListTile(
                        title: const Text('Ministerio de jóvenes'),
                        subtitle: Text(s.youthLabel),
                        trailing: const Icon(Icons.edit_outlined, size: 19),
                        onTap: () => _editSpecialLabelDialog(
                          context,
                          title: 'Texto para Jóvenes',
                          initial: s.youthLabel,
                          onSave: (v) => viewModel.updateSettings(
                            s.copyWith(youthLabel: v),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Culto a cargo del Pastor'),
                        subtitle: Text(s.pastorLabel),
                        trailing: const Icon(Icons.edit_outlined, size: 19),
                        onTap: () => _editSpecialLabelDialog(
                          context,
                          title: 'Texto para Pastor',
                          initial: s.pastorLabel,
                          onSave: (v) => viewModel.updateSettings(
                            s.copyWith(pastorLabel: v),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Ayuno / Todo el ministerio'),
                        subtitle: Text(s.generalTeamLabel),
                        trailing: const Icon(Icons.edit_outlined, size: 19),
                        onTap: () => _editSpecialLabelDialog(
                          context,
                          title: 'Texto para Ayuno / General',
                          initial: s.generalTeamLabel,
                          onSave: (v) => viewModel.updateSettings(
                            s.copyWith(generalTeamLabel: v),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _SectionHeader(
                    title: 'Instrumentos disponibles',
                    trailing: TextButton.icon(
                      onPressed: () => _addInstrumentDialog(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Agregar'),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final inst in s.availableInstruments)
                          InputChip(
                            label: Text(inst),
                            onDeleted: s.availableInstruments.length > 1
                                ? () => viewModel.removeInstrument(inst)
                                : null,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _SectionHeader(title: 'Reglas anti-sobrecarga'),
                  _SectionCard(
                    children: <Widget>[
                      _StepperRow(
                        title: 'Alerta de cultos al mes',
                        subtitle:
                            'Sugerir reemplazo al llegar a este número de cultos',
                        value: s.overloadServicesThreshold,
                        min: 2,
                        max: 12,
                        onChanged: (v) => viewModel.updateSettings(
                          s.copyWith(overloadServicesThreshold: v),
                        ),
                      ),
                      const Divider(height: 1),
                      _StepperRow(
                        title: 'Máximo de domingos seguidos',
                        subtitle:
                            'Alertar si supera esta racha consecutiva',
                        value: s.maxConsecutiveSundays,
                        min: 1,
                        max: 5,
                        onChanged: (v) => viewModel.updateSettings(
                          s.copyWith(maxConsecutiveSundays: v),
                        ),
                      ),
                      const Divider(height: 1),
                      _StepperRow(
                        title: 'Meses de historial reciente',
                        subtitle:
                            'Meses anteriores considerados en las recomendaciones',
                        value: s.historyMonthsWindow,
                        min: 0,
                        max: 4,
                        onChanged: (v) => viewModel.updateSettings(
                          s.copyWith(historyMonthsWindow: v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const _SectionHeader(title: 'Apariencia'),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: cs.outline),
                    ),
                    child: SegmentedButton<AppThemePreference>(
                      segments: <ButtonSegment<AppThemePreference>>[
                        for (final pref in AppThemePreference.values)
                          ButtonSegment<AppThemePreference>(
                            value: pref,
                            label: Text(pref.label),
                          ),
                      ],
                      selected: <AppThemePreference>{s.themePreference},
                      onSelectionChanged: (sel) => viewModel.updateSettings(
                        s.copyWith(themePreference: sel.first),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _SectionHeader(title: 'Respaldo y datos'),
                  _SectionCard(
                    children: <Widget>[
                      ListTile(
                        leading: const Icon(Icons.upload_file_rounded),
                        title: const Text('Exportar respaldo (copiar JSON)'),
                        subtitle: const Text(
                          'Copia todos tus servidores, notas y cronogramas',
                        ),
                        onTap: () => _exportBackupDialog(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.download_rounded),
                        title: const Text('Restaurar desde respaldo JSON'),
                        subtitle: const Text(
                          'Pega un respaldo guardado previamente',
                        ),
                        onTap: () => _restoreBackupDialog(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.auto_awesome_outlined),
                        title: const Text('Cargar datos de ejemplo'),
                        subtitle: const Text(
                          'Carga un equipo y cronograma de muestra para probar',
                        ),
                        onTap: () => _confirmLoadSampleData(context),
                      ),
                    ],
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
          IconButton(
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

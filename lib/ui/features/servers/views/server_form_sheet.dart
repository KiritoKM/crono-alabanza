import 'package:flutter/material.dart';

import '../../../../domain/models/worship_server.dart';
import '../../../core/theme/app_theme.dart';
import '../view_models/servers_view_model.dart';

class ServerFormSheet extends StatefulWidget {
  const ServerFormSheet({
    super.key,
    required this.viewModel,
    this.existing,
  });

  final ServersViewModel viewModel;
  final WorshipServer? existing;

  static Future<WorshipServer?> show(
    BuildContext context, {
    required ServersViewModel viewModel,
    WorshipServer? existing,
  }) {
    return showModalBottomSheet<WorshipServer>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ServerFormSheet(
        viewModel: viewModel,
        existing: existing,
      ),
    );
  }

  @override
  State<ServerFormSheet> createState() => _ServerFormSheetState();
}

class _ServerFormSheetState extends State<ServerFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late final TextEditingController _limitController;

  late Set<String> _selectedInstruments;
  late bool _canLeadVocal;
  late bool _canBackingVocal;
  late bool _isActive;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _limitController = TextEditingController(
      text: existing?.maxServicesPerMonth?.toString() ?? '',
    );
    _selectedInstruments = Set<String>.from(
      existing?.instruments ?? const <String>[],
    );
    _canLeadVocal = existing?.canLeadVocal ?? false;
    _canBackingVocal = existing?.canBackingVocal ?? false;
    _isActive = existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  Future<void> _promptAddInstrument() async {
    final controller = TextEditingController();
    final added = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo instrumento'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Ej. Violín, Saxofón, Teclado',
          ),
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
      setState(() {
        _selectedInstruments.add(added);
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedInstruments.isEmpty && !_canLeadVocal && !_canBackingVocal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Selecciona al menos un instrumento o rol vocal para este servidor.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final limitText = _limitController.text.trim();
    final parsedLimit = limitText.isEmpty ? null : int.tryParse(limitText);

    final saved = await widget.viewModel.saveServer(
      existing: widget.existing,
      name: _nameController.text,
      instruments: _selectedInstruments.toList(growable: false),
      canLeadVocal: _canLeadVocal,
      canBackingVocal: _canBackingVocal,
      maxServicesPerMonth: parsedLimit,
      notes: _notesController.text,
      isActive: _isActive,
    );
    if (mounted) {
      Navigator.pop(context, saved);
    }
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar servidor'),
        content: Text(
          '¿Deseas eliminar a ${existing.name}? Si prefieres conservar su historial en estadísticas, puedes archivarlo en su lugar.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.workloadColors.overloadedFg,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await widget.viewModel.deleteServer(existing.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final instruments = widget.viewModel.settings.availableInstruments;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? 'Registrar servidor'
                          : 'Editar servidor',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (widget.existing != null)
                    IconButton(
                      tooltip: 'Eliminar servidor',
                      onPressed: _confirmDelete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: context.workloadColors.overloadedFg,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nombre completo o como aparece en el PDF',
                  hintText: 'Ej. Emanuel Jesús, Julián, Yolima',
                ),
                validator: (value) {
                  final v = (value ?? '').trim();
                  if (v.isEmpty) return 'Ingresa el nombre del servidor.';
                  if (widget.viewModel.nameExists(
                    v,
                    excludeId: widget.existing?.id,
                  )) {
                    return 'Ya existe un servidor registrado con este nombre.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              const Text(
                'Roles vocales',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilterChip(
                    label: const Text('Voz Principal (Dirige)'),
                    selected: _canLeadVocal,
                    onSelected: (v) => setState(() => _canLeadVocal = v),
                  ),
                  FilterChip(
                    label: const Text('Voces de Apoyo (Coros)'),
                    selected: _canBackingVocal,
                    onSelected: (v) => setState(() => _canBackingVocal = v),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Instrumentos (Músicos)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _promptAddInstrument,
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
                  for (final inst in instruments)
                    FilterChip(
                      label: Text(inst),
                      selected: _selectedInstruments.contains(inst),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedInstruments.add(inst);
                          } else {
                            _selectedInstruments.remove(inst);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _limitController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Límite mensual personalizado (opcional)',
                  hintText:
                      'Por defecto: ${widget.viewModel.settings.overloadServicesThreshold} cultos al mes',
                ),
                validator: (value) {
                  final v = (value ?? '').trim();
                  if (v.isEmpty) return null;
                  final n = int.tryParse(v);
                  if (n == null || n < 1 || n > 20) {
                    return 'Ingresa un número entre 1 y 20.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notas o disponibilidad (opcional)',
                  hintText: 'Ej. Solo puede a las 10:00 AM',
                ),
              ),
              if (widget.existing != null) ...<Widget>[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Servidor activo',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    'Desactívalo para archivarlo sin perder su historial.',
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                  ),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: Text(
                    widget.existing == null
                        ? 'Guardar servidor'
                        : 'Guardar cambios',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

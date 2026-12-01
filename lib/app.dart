import 'package:flutter/material.dart';

import 'data/repositories/schedule_repository.dart';
import 'data/repositories/server_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/local_storage_service.dart';
import 'data/services/pdf_schedule_service.dart';
import 'domain/models/app_settings.dart';
import 'domain/use_cases/workload_analyzer.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/home/views/home_shell.dart';
import 'ui/features/schedule/view_models/schedule_view_model.dart';
import 'ui/features/servers/view_models/servers_view_model.dart';
import 'ui/features/settings/view_models/settings_view_model.dart';
import 'ui/features/stats/view_models/stats_view_model.dart';

class CronoAlabanzaApp extends StatefulWidget {
  const CronoAlabanzaApp({
    super.key,
    required this.storageService,
    required this.settingsRepository,
    required this.serverRepository,
    required this.scheduleRepository,
    this.initialDate,
  });

  final LocalStorageService storageService;
  final SettingsRepository settingsRepository;
  final ServerRepository serverRepository;
  final ScheduleRepository scheduleRepository;
  final DateTime? initialDate;

  @override
  State<CronoAlabanzaApp> createState() => _CronoAlabanzaAppState();
}

class _CronoAlabanzaAppState extends State<CronoAlabanzaApp> {
  late final WorkloadAnalyzer _analyzer;
  late final PdfScheduleService _pdfService;
  late final ScheduleViewModel _scheduleViewModel;
  late final ServersViewModel _serversViewModel;
  late final StatsViewModel _statsViewModel;
  late final SettingsViewModel _settingsViewModel;

  @override
  void initState() {
    super.initState();
    _analyzer = const WorkloadAnalyzer();
    _pdfService = const PdfScheduleService();
    _scheduleViewModel = ScheduleViewModel(
      scheduleRepository: widget.scheduleRepository,
      serverRepository: widget.serverRepository,
      settingsRepository: widget.settingsRepository,
      analyzer: _analyzer,
      pdfService: _pdfService,
      initialDate: widget.initialDate,
    );
    _serversViewModel = ServersViewModel(
      serverRepository: widget.serverRepository,
      scheduleRepository: widget.scheduleRepository,
      settingsRepository: widget.settingsRepository,
      analyzer: _analyzer,
    );
    _statsViewModel = StatsViewModel(
      scheduleRepository: widget.scheduleRepository,
      serverRepository: widget.serverRepository,
      settingsRepository: widget.settingsRepository,
      analyzer: _analyzer,
      initialDate: widget.initialDate,
    );
    _settingsViewModel = SettingsViewModel(
      settingsRepository: widget.settingsRepository,
      serverRepository: widget.serverRepository,
      scheduleRepository: widget.scheduleRepository,
      storageService: widget.storageService,
    );
  }

  @override
  void dispose() {
    _scheduleViewModel.dispose();
    _serversViewModel.dispose();
    _statsViewModel.dispose();
    _settingsViewModel.dispose();
    super.dispose();
  }

  ThemeMode _resolveThemeMode(AppThemePreference pref) => switch (pref) {
    AppThemePreference.system => ThemeMode.system,
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settingsRepository,
      builder: (context, _) {
        return MaterialApp(
          title: 'CronoAlabanza',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _resolveThemeMode(
            widget.settingsRepository.settings.themePreference,
          ),
          home: HomeShell(
            scheduleViewModel: _scheduleViewModel,
            serversViewModel: _serversViewModel,
            statsViewModel: _statsViewModel,
            settingsViewModel: _settingsViewModel,
          ),
        );
      },
    );
  }
}

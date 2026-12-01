import 'package:flutter/foundation.dart';

import '../../../../data/repositories/schedule_repository.dart';
import '../../../../data/repositories/server_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/services/sample_data_seeder.dart';
import '../../../../domain/models/app_settings.dart';
import '../../../../domain/models/server_role.dart';
import '../../../../domain/models/workload_stats.dart';
import '../../../../domain/models/worship_server.dart';
import '../../../../domain/use_cases/workload_analyzer.dart';

enum ServerFilter {
  all,
  musicians,
  leadVocals,
  backingVocals,
}

class ServersViewModel extends ChangeNotifier {
  ServersViewModel({
    required ServerRepository serverRepository,
    required ScheduleRepository scheduleRepository,
    required SettingsRepository settingsRepository,
    required this._analyzer,
  }) : _serverRepo = serverRepository,
       _scheduleRepo = scheduleRepository,
       _settingsRepo = settingsRepository {
    _serverRepo.addListener(_onDependencyChanged);
    _scheduleRepo.addListener(_onDependencyChanged);
    _settingsRepo.addListener(_onDependencyChanged);
  }

  final ServerRepository _serverRepo;
  final ScheduleRepository _scheduleRepo;
  final SettingsRepository _settingsRepo;
  final WorkloadAnalyzer _analyzer;

  String _searchQuery = '';
  ServerFilter _roleFilter = ServerFilter.all;
  String? _instrumentFilter;
  bool _showArchived = false;

  String get searchQuery => _searchQuery;
  ServerFilter get roleFilter => _roleFilter;
  String? get instrumentFilter => _instrumentFilter;
  bool get showArchived => _showArchived;

  AppSettings get settings => _settingsRepo.settings;
  bool get hasAnyServers => _serverRepo.servers.isNotEmpty;

  void _onDependencyChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    _serverRepo.removeListener(_onDependencyChanged);
    _scheduleRepo.removeListener(_onDependencyChanged);
    _settingsRepo.removeListener(_onDependencyChanged);
    super.dispose();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setRoleFilter(ServerFilter filter) {
    _roleFilter = filter;
    if (filter != ServerFilter.musicians) {
      _instrumentFilter = null;
    }
    notifyListeners();
  }

  void setInstrumentFilter(String? instrument) {
    _instrumentFilter = instrument;
    if (instrument != null) {
      _roleFilter = ServerFilter.musicians;
    }
    notifyListeners();
  }

  void setShowArchived(bool value) {
    _showArchived = value;
    notifyListeners();
  }

  Map<String, ServerWorkloadSummary> currentMonthWorkload() {
    final now = DateTime.now();
    return _analyzer.analyzeMonth(
      year: now.year,
      month: now.month,
      servers: _serverRepo.servers,
      allSchedules: _scheduleRepo.allSchedules,
      settings: _settingsRepo.settings,
    );
  }

  List<WorshipServer> get filteredServers {
    final q = _searchQuery.trim().toLowerCase();
    return _serverRepo.servers.where((s) {
      if (!_showArchived && !s.isActive) return false;
      if (q.isNotEmpty && !s.name.toLowerCase().contains(q)) return false;

      switch (_roleFilter) {
        case ServerFilter.all:
          break;
        case ServerFilter.musicians:
          if (!s.isMusician) return false;
          if (_instrumentFilter != null &&
              !s.instruments.contains(_instrumentFilter)) {
            return false;
          }
        case ServerFilter.leadVocals:
          if (!s.canLeadVocal) return false;
        case ServerFilter.backingVocals:
          if (!s.canBackingVocal) return false;
      }
      return true;
    }).toList(growable: false);
  }

  Future<WorshipServer> saveServer({
    WorshipServer? existing,
    required String name,
    required List<String> instruments,
    required bool canLeadVocal,
    required bool canBackingVocal,
    int? maxServicesPerMonth,
    required String notes,
    required bool isActive,
  }) async {
    final cleanedName = name.trim();
    if (existing != null) {
      final updated = existing.copyWith(
        name: cleanedName,
        instruments: List<String>.unmodifiable(instruments),
        canLeadVocal: canLeadVocal,
        canBackingVocal: canBackingVocal,
        maxServicesPerMonth: maxServicesPerMonth,
        clearMaxServicesPerMonth: maxServicesPerMonth == null,
        notes: notes.trim(),
        isActive: isActive,
      );
      await _serverRepo.updateServer(updated);
      return updated;
    } else {
      final created = WorshipServer(
        id: 'srv_${DateTime.now().microsecondsSinceEpoch}',
        name: cleanedName,
        instruments: List<String>.unmodifiable(instruments),
        canLeadVocal: canLeadVocal,
        canBackingVocal: canBackingVocal,
        maxServicesPerMonth: maxServicesPerMonth,
        notes: notes.trim(),
        isActive: isActive,
      );
      await _serverRepo.addServer(created);
      return created;
    }
  }

  Future<void> toggleArchive(WorshipServer server) =>
      _serverRepo.toggleActive(server.id);

  Future<void> deleteServer(String id) => _serverRepo.deleteServer(id);

  Future<void> addCustomInstrument(String instrument) =>
      _settingsRepo.addInstrument(instrument);

  bool nameExists(String name, {String? excludeId}) {
    final target = name.trim().toLowerCase();
    return _serverRepo.servers.any(
      (s) => s.id != excludeId && s.name.trim().toLowerCase() == target,
    );
  }

  Future<void> loadSampleData() {
    final now = DateTime.now();
    return SampleDataSeeder.seed(
      serverRepository: _serverRepo,
      scheduleRepository: _scheduleRepo,
      targetYear: now.year,
      targetMonth: now.month,
    );
  }

  String countLabelForCategory(RoleCategory category) {
    final count = _serverRepo.servers
        .where((s) => s.isActive && s.canServeAs(category))
        .length;
    return '$count';
  }
}

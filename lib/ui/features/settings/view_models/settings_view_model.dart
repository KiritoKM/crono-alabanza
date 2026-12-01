import 'package:flutter/foundation.dart';

import '../../../../data/repositories/schedule_repository.dart';
import '../../../../data/repositories/server_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/services/local_storage_service.dart';
import '../../../../data/services/sample_data_seeder.dart';
import '../../../../domain/models/app_settings.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required SettingsRepository settingsRepository,
    required ServerRepository serverRepository,
    required ScheduleRepository scheduleRepository,
    required LocalStorageService storageService,
  }) : _settingsRepo = settingsRepository,
       _serverRepo = serverRepository,
       _scheduleRepo = scheduleRepository,
       _storage = storageService {
    _settingsRepo.addListener(_onChanged);
  }

  final SettingsRepository _settingsRepo;
  final ServerRepository _serverRepo;
  final ScheduleRepository _scheduleRepo;
  final LocalStorageService _storage;

  AppSettings get settings => _settingsRepo.settings;
  bool get hasExistingData =>
      _serverRepo.servers.isNotEmpty || _scheduleRepo.allSchedules.isNotEmpty;

  void _onChanged() => notifyListeners();

  @override
  void dispose() {
    _settingsRepo.removeListener(_onChanged);
    super.dispose();
  }

  Future<void> updateSettings(AppSettings updated) =>
      _settingsRepo.updateSettings(updated);

  Future<void> resetPdfNotes() => _settingsRepo.resetPdfNotes();

  Future<void> addInstrument(String instrument) =>
      _settingsRepo.addInstrument(instrument);

  Future<void> removeInstrument(String instrument) =>
      _settingsRepo.removeInstrument(instrument);

  String exportBackupJson() {
    return _storage.exportBackupPayload(
      settings: _settingsRepo.settings,
      servers: _serverRepo.servers,
      schedules: _scheduleRepo.allSchedules,
    );
  }

  Future<({int serverCount, int scheduleCount})> restoreBackupJson(
    String rawJson,
  ) async {
    final payload = _storage.parseBackupPayload(rawJson);
    await _settingsRepo.updateSettings(payload.settings);
    await _serverRepo.replaceAll(payload.servers);
    await _scheduleRepo.replaceAll(payload.schedules);
    return (
      serverCount: payload.servers.length,
      scheduleCount: payload.schedules.length,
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
}

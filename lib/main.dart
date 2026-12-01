import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/repositories/schedule_repository.dart';
import 'data/repositories/server_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/local_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final storage = LocalStorageService(prefs);
  final settingsRepo = SettingsRepository(storage);
  final serverRepo = ServerRepository(storage);
  final scheduleRepo = ScheduleRepository(storage);

  await Future.wait(<Future<void>>[
    settingsRepo.load(),
    serverRepo.load(),
    scheduleRepo.load(),
  ]);

  runApp(
    CronoAlabanzaApp(
      storageService: storage,
      settingsRepository: settingsRepo,
      serverRepository: serverRepo,
      scheduleRepository: scheduleRepo,
    ),
  );
}

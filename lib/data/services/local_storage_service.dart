import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/models/monthly_schedule.dart';
import '../../domain/models/worship_server.dart';

class BackupPayload {
  const BackupPayload({
    required this.settings,
    required this.servers,
    required this.schedules,
  });

  final AppSettings settings;
  final List<WorshipServer> servers;
  final List<MonthlySchedule> schedules;
}

/// Local persistence wrapper around [SharedPreferences] with versioned JSON
/// backup export and strict import validation.
class LocalStorageService {
  LocalStorageService(this._prefs);

  final SharedPreferences _prefs;

  static const String _serversKey = 'crono_servers_v1';
  static const String _schedulesKey = 'crono_schedules_v1';
  static const String _settingsKey = 'crono_settings_v1';

  String? loadServersJson() => _prefs.getString(_serversKey);

  Future<void> saveServersJson(String value) =>
      _prefs.setString(_serversKey, value);

  String? loadSchedulesJson() => _prefs.getString(_schedulesKey);

  Future<void> saveSchedulesJson(String value) =>
      _prefs.setString(_schedulesKey, value);

  String? loadSettingsJson() => _prefs.getString(_settingsKey);

  Future<void> saveSettingsJson(String value) =>
      _prefs.setString(_settingsKey, value);

  String exportBackupPayload({
    required AppSettings settings,
    required List<WorshipServer> servers,
    required List<MonthlySchedule> schedules,
  }) {
    final payload = <String, dynamic>{
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': settings.toJson(),
      'servers': servers.map((s) => s.toJson()).toList(growable: false),
      'schedules': schedules.map((m) => m.toJson()).toList(growable: false),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  BackupPayload parseBackupPayload(String rawJson) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      throw const FormatException(
        'El texto ingresado no tiene un formato JSON válido.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'El respaldo debe ser un objeto JSON válido.',
      );
    }

    final version = decoded['schemaVersion'];
    if (version is! num || version.toInt() != 1) {
      throw const FormatException(
        'Versión de respaldo no compatible o faltante.',
      );
    }

    final rawSettings = decoded['settings'];
    if (rawSettings is! Map) {
      throw const FormatException('Falta la sección "settings" en el respaldo.');
    }
    final settings = AppSettings.fromJson(
      Map<String, dynamic>.from(rawSettings),
    );

    final rawServers = decoded['servers'];
    if (rawServers is! List) {
      throw const FormatException('Falta la lista "servers" en el respaldo.');
    }
    final servers = rawServers
        .whereType<Map>()
        .map((e) => WorshipServer.fromJson(Map<String, dynamic>.from(e)))
        .where((s) => s.id.isNotEmpty && s.name.trim().isNotEmpty)
        .toList(growable: false);

    final rawSchedules = decoded['schedules'];
    if (rawSchedules is! List) {
      throw const FormatException(
        'Falta la lista "schedules" en el respaldo.',
      );
    }
    final schedules = rawSchedules
        .whereType<Map>()
        .map((e) => MonthlySchedule.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);

    return BackupPayload(
      settings: settings,
      servers: servers,
      schedules: schedules,
    );
  }
}

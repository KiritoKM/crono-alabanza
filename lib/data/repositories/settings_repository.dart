import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/models/app_settings.dart';
import '../services/local_storage_service.dart';

class SettingsRepository extends ChangeNotifier {
  SettingsRepository(this._storage);

  final LocalStorageService _storage;
  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;

  Future<void> load() async {
    final raw = _storage.loadSettingsJson();
    if (raw == null || raw.trim().isEmpty) {
      _settings = const AppSettings();
      notifyListeners();
      return;
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _settings = AppSettings.fromJson(decoded);
    } catch (_) {
      _settings = const AppSettings();
    }
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    await _storage.saveSettingsJson(jsonEncode(_settings.toJson()));
    notifyListeners();
  }

  Future<void> resetPdfNotes() async {
    await updateSettings(_settings.copyWith(pdfNotes: kDefaultPdfNotes));
  }

  Future<void> addInstrument(String instrument) async {
    final cleaned = instrument.trim();
    if (cleaned.isEmpty) return;
    final exists = _settings.availableInstruments.any(
      (i) => i.toLowerCase() == cleaned.toLowerCase(),
    );
    if (exists) return;
    await updateSettings(
      _settings.copyWith(
        availableInstruments: <String>[
          ..._settings.availableInstruments,
          cleaned,
        ],
      ),
    );
  }

  Future<void> removeInstrument(String instrument) async {
    if (_settings.availableInstruments.length <= 1) return;
    await updateSettings(
      _settings.copyWith(
        availableInstruments: _settings.availableInstruments
            .where((i) => i != instrument)
            .toList(growable: false),
      ),
    );
  }
}

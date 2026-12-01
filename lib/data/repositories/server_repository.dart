import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/models/worship_server.dart';
import '../services/local_storage_service.dart';

class ServerRepository extends ChangeNotifier {
  ServerRepository(this._storage);

  final LocalStorageService _storage;
  List<WorshipServer> _servers = <WorshipServer>[];

  List<WorshipServer> get servers => List<WorshipServer>.unmodifiable(_servers);

  List<WorshipServer> get activeServers =>
      List<WorshipServer>.unmodifiable(_servers.where((s) => s.isActive));

  Future<void> load() async {
    final raw = _storage.loadServersJson();
    if (raw == null || raw.trim().isEmpty) {
      _servers = <WorshipServer>[];
      notifyListeners();
      return;
    }

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _servers = list
          .whereType<Map>()
          .map((e) => WorshipServer.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.id.isNotEmpty)
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } catch (_) {
      _servers = <WorshipServer>[];
    }
    notifyListeners();
  }

  WorshipServer? findById(String id) {
    for (final s in _servers) {
      if (s.id == id) return s;
    }
    return null;
  }

  Future<void> addServer(WorshipServer server) async {
    _servers = <WorshipServer>[..._servers, server]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    await _persist();
    notifyListeners();
  }

  Future<void> updateServer(WorshipServer updated) async {
    _servers = _servers
        .map((s) => s.id == updated.id ? updated : s)
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    await _persist();
    notifyListeners();
  }

  Future<void> toggleActive(String id) async {
    final existing = findById(id);
    if (existing == null) return;
    await updateServer(existing.copyWith(isActive: !existing.isActive));
  }

  Future<void> deleteServer(String id) async {
    _servers = _servers.where((s) => s.id != id).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> replaceAll(List<WorshipServer> servers) async {
    _servers = List<WorshipServer>.from(servers)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final encoded = jsonEncode(
      _servers.map((s) => s.toJson()).toList(growable: false),
    );
    await _storage.saveServersJson(encoded);
  }
}

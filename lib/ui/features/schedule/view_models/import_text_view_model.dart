import 'package:flutter/foundation.dart';

import '../../../../data/repositories/schedule_repository.dart';
import '../../../../data/repositories/server_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../domain/models/app_settings.dart';
import '../../../../domain/models/monthly_schedule.dart';
import '../../../../domain/models/schedule_import_models.dart';
import '../../../../domain/models/server_role.dart';
import '../../../../domain/models/service_slot.dart';
import '../../../../domain/models/worship_server.dart';
import '../../../../domain/use_cases/schedule_text_parser.dart';
import '../../../../domain/use_cases/sunday_calendar_helper.dart';

class ImportTextViewModel extends ChangeNotifier {
  ImportTextViewModel({
    required ScheduleRepository scheduleRepository,
    required ServerRepository serverRepository,
    required SettingsRepository settingsRepository,
    required this._parser,
    required int initialYear,
    required int initialMonth,
  }) : _scheduleRepo = scheduleRepository,
       _serverRepo = serverRepository,
       _settingsRepo = settingsRepository,
       _targetYear = initialYear,
       _targetMonth = initialMonth;

  final ScheduleRepository _scheduleRepo;
  final ServerRepository _serverRepo;
  final SettingsRepository _settingsRepo;
  final ScheduleTextParser _parser;

  int _targetYear;
  int _targetMonth;
  String _rawText = '';
  ParsedScheduleDraft? _draft;
  bool _isReviewStep = false;
  bool _isApplying = false;

  int get targetYear => _targetYear;
  int get targetMonth => _targetMonth;
  String get targetMonthTitle =>
      SundayCalendarHelper.monthTitle(_targetYear, _targetMonth);

  String get rawText => _rawText;
  ParsedScheduleDraft? get draft => _draft;
  bool get isReviewStep => _isReviewStep;
  bool get isApplying => _isApplying;

  AppSettings get settings => _settingsRepo.settings;
  List<WorshipServer> get existingServers => _serverRepo.servers;

  int get unresolvedPendingCount {
    final d = _draft;
    if (d == null) return 0;
    return d.unresolvedByKey.values.where((u) => !u.isResolved).length;
  }

  bool get canApply {
    final d = _draft;
    if (d == null || _isApplying) return false;
    return d.sundays.any((s) => s.isValidSundayInMonth) &&
        unresolvedPendingCount == 0;
  }

  void prevMonth() {
    final next = SundayCalendarHelper.addMonths(_targetYear, _targetMonth, -1);
    setTargetMonth(next.year, next.month);
  }

  void nextMonth() {
    final next = SundayCalendarHelper.addMonths(_targetYear, _targetMonth, 1);
    setTargetMonth(next.year, next.month);
  }

  void setTargetMonth(int year, int month) {
    _targetYear = year;
    _targetMonth = month;
    if (_draft != null) {
      _draft = _parser.remappingDates(
        draft: _draft!,
        targetYear: year,
        targetMonth: month,
      );
    }
    notifyListeners();
  }

  /// Parses [text] into a structured draft. Returns null on success or a
  /// user-facing Spanish error message if no Sunday blocks were recognized.
  String? analyzeText(String text) {
    _rawText = text;
    if (text.trim().isEmpty) {
      return 'Pega el texto del cronograma antes de analizar.';
    }

    final parsed = _parser.parse(
      rawText: text,
      targetYear: _targetYear,
      targetMonth: _targetMonth,
      existingServers: _serverRepo.servers,
      settings: _settingsRepo.settings,
    );

    if (parsed.sundays.isEmpty) {
      return 'No se detectaron días del mes (por ejemplo *06*, *13*, *20* o Domingo 06).';
    }

    _draft = parsed;
    _isReviewStep = true;
    notifyListeners();
    return null;
  }

  void backToEditText() {
    _isReviewStep = false;
    notifyListeners();
  }

  WorshipServer? findExistingServer(String? id) {
    if (id == null) return null;
    return _serverRepo.findById(id);
  }

  void linkUnresolvedToExisting(String normalizedKey, String serverId) {
    final d = _draft;
    if (d == null) return;
    final current = d.unresolvedByKey[normalizedKey];
    if (current == null) return;

    final updatedMap = Map<String, UnresolvedServerDraft>.from(d.unresolvedByKey);
    updatedMap[normalizedKey] = current.copyWith(
      action: UnresolvedAction.linkExisting,
      linkedServerId: serverId,
    );

    _draft = _parser.reclassifyDraft(
      draft: d.copyWith(
        unresolvedByKey: Map<String, UnresolvedServerDraft>.unmodifiable(
          updatedMap,
        ),
      ),
      existingServers: _serverRepo.servers,
    );
    notifyListeners();
  }

  void setUnresolvedCreateNewMode(String normalizedKey) {
    final d = _draft;
    if (d == null) return;
    final current = d.unresolvedByKey[normalizedKey];
    if (current == null) return;

    final updatedMap = Map<String, UnresolvedServerDraft>.from(d.unresolvedByKey);
    updatedMap[normalizedKey] = current.copyWith(
      action: UnresolvedAction.createNew,
      clearLinkedServerId: true,
    );

    _draft = _parser.reclassifyDraft(
      draft: d.copyWith(
        unresolvedByKey: Map<String, UnresolvedServerDraft>.unmodifiable(
          updatedMap,
        ),
      ),
      existingServers: _serverRepo.servers,
    );
    notifyListeners();
  }

  void configureNewServer(
    String normalizedKey, {
    List<String>? instruments,
    bool? canLeadVocal,
    bool? canBackingVocal,
  }) {
    final d = _draft;
    if (d == null) return;
    final current = d.unresolvedByKey[normalizedKey];
    if (current == null) return;

    final updatedMap = Map<String, UnresolvedServerDraft>.from(d.unresolvedByKey);
    updatedMap[normalizedKey] = current.copyWith(
      action: UnresolvedAction.createNew,
      clearLinkedServerId: true,
      newInstruments: instruments ?? current.newInstruments,
      newCanLeadVocal: canLeadVocal ?? current.newCanLeadVocal,
      newCanBackingVocal: canBackingVocal ?? current.newCanBackingVocal,
    );

    _draft = _parser.reclassifyDraft(
      draft: d.copyWith(
        unresolvedByKey: Map<String, UnresolvedServerDraft>.unmodifiable(
          updatedMap,
        ),
      ),
      existingServers: _serverRepo.servers,
    );
    notifyListeners();
  }

  void ignoreUnresolved(String normalizedKey) {
    final d = _draft;
    if (d == null) return;
    final current = d.unresolvedByKey[normalizedKey];
    if (current == null) return;

    final updatedMap = Map<String, UnresolvedServerDraft>.from(d.unresolvedByKey);
    updatedMap[normalizedKey] = current.copyWith(
      action: UnresolvedAction.ignore,
      clearLinkedServerId: true,
    );

    _draft = _parser.reclassifyDraft(
      draft: d.copyWith(
        unresolvedByKey: Map<String, UnresolvedServerDraft>.unmodifiable(
          updatedMap,
        ),
      ),
      existingServers: _serverRepo.servers,
    );
    notifyListeners();
  }

  Future<void> addCustomInstrument(String instrument) async {
    await _settingsRepo.addInstrument(instrument);
    notifyListeners();
  }

  void overrideEntryRole({
    required int dayNumber,
    required String timeLabel,
    required String entryId,
    required RoleCategory role,
    String? instrument,
    bool saveRoleToProfile = false,
  }) {
    final d = _draft;
    if (d == null) return;

    final updatedSundays = d.sundays.map((sun) {
      if (sun.dayNumber != dayNumber) return sun;
      if (timeLabel == '8:00AM') {
        return sun.copyWith(
          service8am: _overrideInSlot(
            slot: sun.service8am,
            entryId: entryId,
            role: role,
            instrument: instrument,
            saveRoleToProfile: saveRoleToProfile,
          ),
        );
      } else {
        return sun.copyWith(
          service10am: _overrideInSlot(
            slot: sun.service10am,
            entryId: entryId,
            role: role,
            instrument: instrument,
            saveRoleToProfile: saveRoleToProfile,
          ),
        );
      }
    }).toList(growable: false);

    _draft = d.copyWith(sundays: updatedSundays);
    notifyListeners();
  }

  ParsedSlotDraft _overrideInSlot({
    required ParsedSlotDraft slot,
    required String entryId,
    required RoleCategory role,
    String? instrument,
    required bool saveRoleToProfile,
  }) {
    final updatedEntries = slot.entries.map((e) {
      if (e.entryId != entryId) return e;
      return e.copyWith(
        assignedRole: role,
        assignedInstrument: role == RoleCategory.musician ? instrument : null,
        clearAssignedInstrument: role != RoleCategory.musician,
        manuallyOverridden: true,
        needsAttention: false,
        saveRoleToProfile: saveRoleToProfile,
      );
    }).toList(growable: false);
    return slot.copyWith(entries: updatedEntries);
  }

  void removeEntry({
    required int dayNumber,
    required String timeLabel,
    required String entryId,
  }) {
    final d = _draft;
    if (d == null) return;

    final updatedSundays = d.sundays.map((sun) {
      if (sun.dayNumber != dayNumber) return sun;
      if (timeLabel == '8:00AM') {
        return sun.copyWith(
          service8am: sun.service8am.copyWith(
            entries: sun.service8am.entries
                .where((e) => e.entryId != entryId)
                .toList(growable: false),
          ),
        );
      } else {
        return sun.copyWith(
          service10am: sun.service10am.copyWith(
            entries: sun.service10am.entries
                .where((e) => e.entryId != entryId)
                .toList(growable: false),
          ),
        );
      }
    }).toList(growable: false);

    _draft = d.copyWith(sundays: updatedSundays);
    notifyListeners();
  }

  Future<({int year, int month, int sundaysImported, int serversCreated})>
  applyImport() async {
    final d = _draft;
    if (d == null) {
      return (
        year: _targetYear,
        month: _targetMonth,
        sundaysImported: 0,
        serversCreated: 0,
      );
    }

    _isApplying = true;
    notifyListeners();

    try {
      // 1. Create new servers for unresolved entries marked createNew
      final createdIdsByKey = <String, String>{};
      var serversCreated = 0;

      for (final u in d.unresolvedByKey.values) {
        if (u.action == UnresolvedAction.createNew && u.isResolved) {
          final id =
              'srv_${DateTime.now().microsecondsSinceEpoch}_$serversCreated';
          final server = WorshipServer(
            id: id,
            name: u.rawName.trim(),
            instruments: List<String>.unmodifiable(u.newInstruments),
            canLeadVocal: u.newCanLeadVocal,
            canBackingVocal: u.newCanBackingVocal,
          );
          await _serverRepo.addServer(server);
          createdIdsByKey[u.normalizedKey] = id;
          serversCreated++;
        }
      }

      // 2. Optionally update existing server profiles if user checked saveRoleToProfile
      for (final sun in d.sundays) {
        if (!sun.isValidSundayInMonth) continue;
        for (final slot in <ParsedSlotDraft>[sun.service8am, sun.service10am]) {
          for (final entry in slot.entries) {
            if (!entry.saveRoleToProfile || entry.assignedRole == null) {
              continue;
            }
            final serverId =
                entry.matchedServerId ?? createdIdsByKey[entry.normalizedKey];
            if (serverId == null) continue;
            final existing = _serverRepo.findById(serverId);
            if (existing == null) continue;

            var changed = false;
            var instruments = existing.instruments;
            var canLead = existing.canLeadVocal;
            var canBacking = existing.canBackingVocal;

            switch (entry.assignedRole!) {
              case RoleCategory.musician:
                final inst = entry.assignedInstrument;
                if (inst != null &&
                    inst.isNotEmpty &&
                    !instruments.contains(inst)) {
                  instruments = <String>[...instruments, inst];
                  changed = true;
                }
              case RoleCategory.leadVocal:
                if (!canLead) {
                  canLead = true;
                  changed = true;
                }
              case RoleCategory.backingVocal:
                if (!canBacking) {
                  canBacking = true;
                  changed = true;
                }
            }

            if (changed) {
              await _serverRepo.updateServer(
                existing.copyWith(
                  instruments: instruments,
                  canLeadVocal: canLead,
                  canBackingVocal: canBacking,
                ),
              );
            }
          }
        }
      }

      // 3. Convert each valid Sunday draft into SundaySchedule and save
      var sundaysImported = 0;
      for (final sun in d.sundays) {
        final date = sun.matchedSundayDate;
        if (date == null) continue;

        final slot8 = _toServiceSlot(sun.service8am, createdIdsByKey);
        final slot10 = _toServiceSlot(sun.service10am, createdIdsByKey);

        await _scheduleRepo.updateSunday(
          _targetYear,
          _targetMonth,
          SundaySchedule(
            date: date,
            service8am: slot8,
            service10am: slot10,
          ),
        );
        sundaysImported++;
      }

      return (
        year: _targetYear,
        month: _targetMonth,
        sundaysImported: sundaysImported,
        serversCreated: serversCreated,
      );
    } finally {
      _isApplying = false;
      notifyListeners();
    }
  }

  ServiceSlot _toServiceSlot(
    ParsedSlotDraft draftSlot,
    Map<String, String> createdIdsByKey,
  ) {
    if (draftSlot.mode == ServiceMode.youthMinistry ||
        draftSlot.mode == ServiceMode.pastorLed) {
      return ServiceSlot(
        timeLabel: draftSlot.timeLabel,
        mode: draftSlot.mode,
      );
    }

    final musicians = <MusicianAssignment>[];
    final seenMusicianIds = <String>{};
    final leadIds = <String>[];
    final seenLeadIds = <String>{};
    final backingIds = <String>[];
    final seenBackingIds = <String>{};

    for (final entry in draftSlot.entries) {
      final serverId =
          entry.matchedServerId ?? createdIdsByKey[entry.normalizedKey];
      if (serverId == null || entry.assignedRole == null) continue;

      switch (entry.assignedRole!) {
        case RoleCategory.musician:
          if (seenMusicianIds.add(serverId)) {
            musicians.add(
              MusicianAssignment(
                serverId: serverId,
                instrument: entry.assignedInstrument,
              ),
            );
          }
        case RoleCategory.leadVocal:
          if (seenLeadIds.add(serverId)) {
            leadIds.add(serverId);
          }
        case RoleCategory.backingVocal:
          if (seenBackingIds.add(serverId)) {
            backingIds.add(serverId);
          }
      }
    }

    return ServiceSlot(
      timeLabel: draftSlot.timeLabel,
      mode: draftSlot.mode,
      customLabel: draftSlot.customLabel,
      includeBackingVocalsInSpecial: draftSlot.includeBackingVocalsInSpecial,
      musicians: List<MusicianAssignment>.unmodifiable(musicians),
      leadVocalIds: List<String>.unmodifiable(leadIds),
      backingVocalIds: List<String>.unmodifiable(backingIds),
    );
  }
}

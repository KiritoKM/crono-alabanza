import 'dart:math' as math;

import '../models/app_settings.dart';
import '../models/schedule_import_models.dart';
import '../models/server_role.dart';
import '../models/service_slot.dart';
import '../models/worship_server.dart';
import 'sunday_calendar_helper.dart';

/// Parses WhatsApp-style or plain-text Sunday worship schedules into structured
/// [ParsedScheduleDraft]s, matching existing servers, suggesting close spellings
/// for typos, and classifying roles/instruments automatically.
class ScheduleTextParser {
  const ScheduleTextParser();

  static final RegExp _dayHeaderRegex = RegExp(
    r'^(?:dom(?:ingo)?\.?\s*)?(\d{1,2})(?:\s+(8|10)\s*(?::?00)?\s*(?:am|a\.m\.)?)?$',
    caseSensitive: false,
  );

  static final RegExp _time8Regex = RegExp(
    r'^(?:8(?::?00)?\s*(?:am|a\.m\.)?|1er\s*culto|primer\s*culto)(?:\s+(.*))?$',
    caseSensitive: false,
  );

  static final RegExp _time10Regex = RegExp(
    r'^(?:10(?::?00)?\s*(?:am|a\.m\.)?|2do\s*culto|segundo\s*culto)(?:\s+(.*))?$',
    caseSensitive: false,
  );

  static String stripWhatsAppFormatting(String input) {
    return input
        .replaceAll('*', '')
        .replaceAll('_', '')
        .replaceAll('~', '')
        .trim();
  }

  static String normalizeName(String input) {
    final lower = input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    const map = <String, String>{
      'á': 'a',
      'à': 'a',
      'ä': 'a',
      'â': 'a',
      'é': 'e',
      'è': 'e',
      'ë': 'e',
      'ê': 'e',
      'í': 'i',
      'ì': 'i',
      'ï': 'i',
      'î': 'i',
      'ó': 'o',
      'ò': 'o',
      'ö': 'o',
      'ô': 'o',
      'ú': 'u',
      'ù': 'u',
      'ü': 'u',
      'û': 'u',
      'ñ': 'n',
    };
    final buffer = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      buffer.write(map[ch] ?? ch);
    }
    return buffer.toString();
  }

  static String phoneticKey(String input) {
    var s = normalizeName(input)
        .replaceAll('h', '')
        .replaceAll('ey', 'i')
        .replaceAll('ei', 'i')
        .replaceAll('ay', 'i')
        .replaceAll('ai', 'i')
        .replaceAll('y', 'i')
        .replaceAll('z', 's')
        .replaceAll('ll', 'y');
    s = s.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m.group(1)!);
    return s;
  }

  static int levenshteinDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var prev = List<int>.generate(b.length + 1, (i) => i);
    var curr = List<int>.filled(b.length + 1, 0);

    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        curr[j] = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final temp = prev;
      prev = curr;
      curr = temp;
    }
    return prev[b.length];
  }

  ParsedScheduleDraft parse({
    required String rawText,
    required int targetYear,
    required int targetMonth,
    required List<WorshipServer> existingServers,
    required AppSettings settings,
  }) {
    final lines = rawText.split(RegExp(r'\r?\n'));
    final sundayBuilders = <int, _MutableSundayBuilder>{};
    final sundayOrder = <int>[];
    final unresolved = <String, UnresolvedServerDraft>{};

    int? activeDay;
    String? activeTimeLabel;
    RoleCategory? currentSectionHint;
    var nextPrecededByBlankLine = false;
    var entryCounter = 0;

    _MutableSundayBuilder ensureSunday(int day) {
      return sundayBuilders.putIfAbsent(day, () {
        sundayOrder.add(day);
        return _MutableSundayBuilder(day);
      });
    }

    void applyModeToTarget({
      required _MutableSundayBuilder builder,
      required bool bothSlots,
      required ServiceMode mode,
      String? customLabel,
      bool includeBacking = false,
    }) {
      if (bothSlots) {
        builder.service8am = builder.service8am.copyWith(
          mode: mode,
          customLabel: customLabel,
          clearCustomLabel: customLabel == null,
          includeBackingVocalsInSpecial: includeBacking,
        );
        builder.service10am = builder.service10am.copyWith(
          mode: mode,
          customLabel: customLabel,
          clearCustomLabel: customLabel == null,
          includeBackingVocalsInSpecial: includeBacking,
        );
      } else {
        final target = (activeTimeLabel ?? '8:00AM') == '10:00AM'
            ? builder.service10am
            : builder.service8am;
        final updated = target.copyWith(
          mode: mode,
          customLabel: customLabel,
          clearCustomLabel: customLabel == null,
          includeBackingVocalsInSpecial: includeBacking,
        );
        if ((activeTimeLabel ?? '8:00AM') == '10:00AM') {
          builder.service10am = updated;
        } else {
          builder.service8am = updated;
        }
      }
    }

    void processContentLine(String rawCleanLine) {
      if (rawCleanLine.isEmpty || activeDay == null) return;
      final builder = ensureSunday(activeDay);

      // 1. Check explicit role section headers
      final normUpper = normalizeName(rawCleanLine).toUpperCase();
      if (normUpper == 'MUSICOS' || normUpper == 'MUSICO') {
        currentSectionHint = RoleCategory.musician;
        nextPrecededByBlankLine = false;
        return;
      }
      if (normUpper == 'VOZ PRINCIPAL' ||
          normUpper == 'VOCALISTA PRINCIPAL' ||
          normUpper == 'DIRIGE') {
        currentSectionHint = RoleCategory.leadVocal;
        nextPrecededByBlankLine = false;
        return;
      }
      if (normUpper == 'VOCES DE APOYO' ||
          normUpper == 'COROS' ||
          normUpper == 'CORO' ||
          normUpper == 'APOYO') {
        currentSectionHint = RoleCategory.backingVocal;
        nextPrecededByBlankLine = false;
        return;
      }

      // 2. Check special mode declarations
      final special = _detectSpecialMode(
        rawCleanLine: rawCleanLine,
        normUpper: normUpper,
        activeTimeLabel: activeTimeLabel,
        settings: settings,
      );
      if (special != null) {
        applyModeToTarget(
          builder: builder,
          bothSlots: special.applyBoth,
          mode: special.mode,
          customLabel: special.customLabel,
          includeBacking: special.includeBacking,
        );
        nextPrecededByBlankLine = false;
        return;
      }

      // 3. Server name(s) line
      final slotTime = activeTimeLabel ?? '8:00AM';
      activeTimeLabel ??= slotTime;

      final tokens = rawCleanLine
          .split(RegExp(r'[,/;]+'))
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty);

      for (final token in tokens) {
        final normKey = normalizeName(token);
        if (normKey.isEmpty) continue;

        final matched = _findExactMatch(normKey, existingServers);
        if (matched == null) {
          final existingUnresolved = unresolved[normKey];
          if (existingUnresolved == null) {
            unresolved[normKey] = UnresolvedServerDraft(
              normalizedKey: normKey,
              rawName: token,
              occurrencesCount: 1,
              closestMatch: _findClosestMatch(normKey, existingServers),
            );
          } else {
            unresolved[normKey] = existingUnresolved.copyWith(
              occurrencesCount: existingUnresolved.occurrencesCount + 1,
            );
          }
        }

        final entry = ParsedPersonEntry(
          entryId: 'e_${activeDay}_${slotTime}_${entryCounter++}',
          rawName: matched?.name ?? token,
          normalizedKey: normKey,
          matchedServerId: matched?.id,
          precededByBlankLine: nextPrecededByBlankLine,
          explicitSectionHint: currentSectionHint,
        );
        nextPrecededByBlankLine = false;

        if (slotTime == '10:00AM') {
          builder.service10am = builder.service10am.copyWith(
            entries: <ParsedPersonEntry>[...builder.service10am.entries, entry],
          );
        } else {
          builder.service8am = builder.service8am.copyWith(
            entries: <ParsedPersonEntry>[...builder.service8am.entries, entry],
          );
        }
      }
    }

    for (final rawLine in lines) {
      final stripped = stripWhatsAppFormatting(rawLine);
      if (stripped.isEmpty) {
        nextPrecededByBlankLine = true;
        continue;
      }

      // Clean outer parentheses / trailing colon for header detection
      final headerCandidate = stripped
          .replaceAll(RegExp(r'^[\(\[\s]+|[\)\]:\s]+$'), '')
          .trim();

      final dayMatch = _dayHeaderRegex.firstMatch(headerCandidate);
      if (dayMatch != null) {
        final dayNum = int.tryParse(dayMatch.group(1) ?? '');
        if (dayNum != null && dayNum >= 1 && dayNum <= 31) {
          activeDay = dayNum;
          ensureSunday(dayNum);
          final inlineHour = dayMatch.group(2);
          activeTimeLabel = inlineHour == '10'
              ? '10:00AM'
              : (inlineHour == '8' ? '8:00AM' : null);
          currentSectionHint = null;
          nextPrecededByBlankLine = false;
          continue;
        }
      }

      final time8Match = _time8Regex.firstMatch(headerCandidate);
      if (time8Match != null && activeDay != null) {
        activeTimeLabel = '8:00AM';
        currentSectionHint = null;
        nextPrecededByBlankLine = false;
        final trailing = (time8Match.group(1) ?? '').trim();
        if (trailing.isNotEmpty) {
          processContentLine(trailing);
        }
        continue;
      }

      final time10Match = _time10Regex.firstMatch(headerCandidate);
      if (time10Match != null && activeDay != null) {
        activeTimeLabel = '10:00AM';
        currentSectionHint = null;
        nextPrecededByBlankLine = false;
        final trailing = (time10Match.group(1) ?? '').trim();
        if (trailing.isNotEmpty) {
          processContentLine(trailing);
        }
        continue;
      }

      processContentLine(stripped);
    }

    final initialSundays = sundayOrder
        .map((day) {
          final b = sundayBuilders[day]!;
          return ParsedSundayDraft(
            dayNumber: day,
            matchedSundayDate: null,
            service8am: b.service8am,
            service10am: b.service10am,
          );
        })
        .toList(growable: false);

    final draft = ParsedScheduleDraft(
      targetYear: targetYear,
      targetMonth: targetMonth,
      sundays: initialSundays,
      unresolvedByKey: Map<String, UnresolvedServerDraft>.unmodifiable(
        unresolved,
      ),
    );

    return reclassifyDraft(
      draft: remappingDates(
        draft: draft,
        targetYear: targetYear,
        targetMonth: targetMonth,
      ),
      existingServers: existingServers,
    );
  }

  /// Updates [matchedSundayDate] and [suggestedMonth] when target month changes.
  ParsedScheduleDraft remappingDates({
    required ParsedScheduleDraft draft,
    required int targetYear,
    required int targetMonth,
  }) {
    final sundaysInMonth = SundayCalendarHelper.getSundaysInMonth(
      targetYear,
      targetMonth,
    );
    final byDay = <int, DateTime>{
      for (final d in sundaysInMonth) d.day: d,
    };

    final updatedSundays = draft.sundays
        .map(
          (s) => s.copyWith(
            matchedSundayDate: byDay[s.dayNumber],
            clearMatchedSundayDate: !byDay.containsKey(s.dayNumber),
          ),
        )
        .toList(growable: false);

    final allMatch = updatedSundays.every((s) => s.isValidSundayInMonth);
    ({int year, int month})? suggested;
    if (!allMatch && updatedSundays.isNotEmpty) {
      suggested = findSuggestedMonth(
        dayNumbers: updatedSundays.map((s) => s.dayNumber).toList(),
        aroundYear: targetYear,
        aroundMonth: targetMonth,
      );
    }

    return draft.copyWith(
      targetYear: targetYear,
      targetMonth: targetMonth,
      sundays: updatedSundays,
      suggestedMonth: suggested,
      clearSuggestedMonth: suggested == null,
    );
  }

  /// Finds the nearest month within ±6 months where every day in [dayNumbers]
  /// falls on a real Sunday.
  ({int year, int month})? findSuggestedMonth({
    required List<int> dayNumbers,
    required int aroundYear,
    required int aroundMonth,
  }) {
    if (dayNumbers.isEmpty) return null;
    const offsets = <int>[-1, 1, -2, 2, -3, 3, -4, 4, -5, 5, -6, 6];
    for (final delta in offsets) {
      final candidate = SundayCalendarHelper.addMonths(
        aroundYear,
        aroundMonth,
        delta,
      );
      final sundayDays = SundayCalendarHelper.getSundaysInMonth(
        candidate.year,
        candidate.month,
      ).map((d) => d.day).toSet();
      if (dayNumbers.every(sundayDays.contains)) {
        return candidate;
      }
    }
    return null;
  }

  /// Re-evaluates server links and auto-assigned roles/instruments across [draft],
  /// preserving any entry where [ParsedPersonEntry.manuallyOverridden] is true.
  ParsedScheduleDraft reclassifyDraft({
    required ParsedScheduleDraft draft,
    required List<WorshipServer> existingServers,
  }) {
    final serverById = <String, WorshipServer>{
      for (final s in existingServers) s.id: s,
    };

    final updatedSundays = draft.sundays
        .map(
          (sun) => sun.copyWith(
            service8am: _classifySlot(
              slot: sun.service8am,
              serverById: serverById,
              unresolvedByKey: draft.unresolvedByKey,
            ),
            service10am: _classifySlot(
              slot: sun.service10am,
              serverById: serverById,
              unresolvedByKey: draft.unresolvedByKey,
            ),
          ),
        )
        .toList(growable: false);

    return draft.copyWith(sundays: updatedSundays);
  }

  ParsedSlotDraft _classifySlot({
    required ParsedSlotDraft slot,
    required Map<String, WorshipServer> serverById,
    required Map<String, UnresolvedServerDraft> unresolvedByKey,
  }) {
    if (slot.mode != ServiceMode.regular &&
        !(slot.mode == ServiceMode.generalFasting ||
            (slot.mode == ServiceMode.customSpecial &&
                slot.includeBackingVocalsInSpecial))) {
      return slot;
    }

    // Resolve each entry's effective WorshipServer (existing, linked, or draft)
    final resolvedServers = <WorshipServer?>[];
    final updatedEntries = <ParsedPersonEntry>[];

    for (final entry in slot.entries) {
      final unresolved = unresolvedByKey[entry.normalizedKey];
      WorshipServer? server;
      var effectiveEntry = entry;

      if (unresolved != null) {
        switch (unresolved.action) {
          case UnresolvedAction.ignore:
            continue;
          case UnresolvedAction.linkExisting:
            if (unresolved.linkedServerId != null) {
              server = serverById[unresolved.linkedServerId!];
              effectiveEntry = effectiveEntry.copyWith(
                matchedServerId: server?.id,
                rawName: server?.name ?? effectiveEntry.rawName,
              );
            }
          case UnresolvedAction.createNew:
            effectiveEntry = effectiveEntry.copyWith(clearMatchedServerId: true);
            if (unresolved.isResolved) {
              server = unresolved.toTemporaryServer();
            }
        }
      } else if (entry.matchedServerId != null) {
        server = serverById[entry.matchedServerId!];
      }

      resolvedServers.add(server);
      updatedEntries.add(effectiveEntry);
    }

    // Special backing-vocals-only modes (Ayuno / General)
    if (slot.mode != ServiceMode.regular) {
      final specialEntries = <ParsedPersonEntry>[
        for (var i = 0; i < updatedEntries.length; i++)
          updatedEntries[i].manuallyOverridden
              ? updatedEntries[i]
              : updatedEntries[i].copyWith(
                  assignedRole: resolvedServers[i] != null
                      ? RoleCategory.backingVocal
                      : null,
                  clearAssignedRole: resolvedServers[i] == null,
                  clearAssignedInstrument: true,
                  needsAttention: resolvedServers[i] == null,
                ),
      ];
      return slot.copyWith(entries: specialEntries);
    }

    // Count duplicate occurrences of the same resolved server in this slot
    final occurrenceIndicesByServer = <String, List<int>>{};
    for (var i = 0; i < updatedEntries.length; i++) {
      final server = resolvedServers[i];
      if (server == null) continue;
      occurrenceIndicesByServer
          .putIfAbsent(server.id, () => <int>[])
          .add(i);
    }

    // Find first vocal-only server index to separate musician zone vs vocal zone
    var firstVocalOnlyIdx = -1;
    for (var i = 0; i < resolvedServers.length; i++) {
      final s = resolvedServers[i];
      if (s != null && !s.isMusician && (s.canLeadVocal || s.canBackingVocal)) {
        firstVocalOnlyIdx = i;
        break;
      }
    }

    final usedInstruments = <String>{};
    for (final entry in updatedEntries) {
      if (entry.manuallyOverridden &&
          entry.assignedRole == RoleCategory.musician &&
          entry.assignedInstrument != null) {
        usedInstruments.add(entry.assignedInstrument!);
      }
    }

    var hasLeadAssignedEarlier = false;
    final finalEntries = <ParsedPersonEntry>[];

    for (var i = 0; i < updatedEntries.length; i++) {
      final entry = updatedEntries[i];
      final server = resolvedServers[i];

      if (entry.manuallyOverridden) {
        if (entry.assignedRole == RoleCategory.leadVocal) {
          hasLeadAssignedEarlier = true;
        }
        finalEntries.add(entry);
        continue;
      }

      if (server == null) {
        finalEntries.add(
          entry.copyWith(
            clearAssignedRole: true,
            clearAssignedInstrument: true,
            needsAttention: true,
          ),
        );
        continue;
      }

      // Check duplicate person in same slot (e.g. Julián appearing twice)
      final dupIndices = occurrenceIndicesByServer[server.id]!;
      if (dupIndices.length > 1) {
        final posInDup = dupIndices.indexOf(i);
        if (posInDup == 0) {
          final pickedInst = _pickInstrument(server, usedInstruments);
          if (pickedInst != null) usedInstruments.add(pickedInst);
          finalEntries.add(
            entry.copyWith(
              assignedRole: RoleCategory.musician,
              assignedInstrument: pickedInst,
              clearAssignedInstrument: pickedInst == null,
              needsAttention: pickedInst == null,
            ),
          );
          continue;
        } else {
          final role = server.canLeadVocal || !hasLeadAssignedEarlier
              ? RoleCategory.leadVocal
              : RoleCategory.backingVocal;
          if (role == RoleCategory.leadVocal) hasLeadAssignedEarlier = true;
          finalEntries.add(
            entry.copyWith(
              assignedRole: role,
              clearAssignedInstrument: true,
              needsAttention: false,
            ),
          );
          continue;
        }
      }

      // Explicit section header hint
      if (entry.explicitSectionHint != null) {
        final hint = entry.explicitSectionHint!;
        if (hint == RoleCategory.musician) {
          final pickedInst = _pickInstrument(server, usedInstruments);
          if (pickedInst != null) usedInstruments.add(pickedInst);
          finalEntries.add(
            entry.copyWith(
              assignedRole: RoleCategory.musician,
              assignedInstrument: pickedInst,
              clearAssignedInstrument: pickedInst == null,
              needsAttention: pickedInst == null,
            ),
          );
        } else {
          if (hint == RoleCategory.leadVocal) hasLeadAssignedEarlier = true;
          finalEntries.add(
            entry.copyWith(
              assignedRole: hint,
              clearAssignedInstrument: true,
              needsAttention: false,
            ),
          );
        }
        continue;
      }

      // Single-role vs multi-role classification
      final canMusician = server.isMusician;
      final canLead = server.canLeadVocal;
      final canBacking = server.canBackingVocal;

      if (canMusician && !canLead && !canBacking) {
        final pickedInst = _pickInstrument(server, usedInstruments);
        if (pickedInst != null) usedInstruments.add(pickedInst);
        finalEntries.add(
          entry.copyWith(
            assignedRole: RoleCategory.musician,
            assignedInstrument: pickedInst,
            needsAttention: server.instruments.length > 1,
          ),
        );
      } else if (!canMusician && canLead && !canBacking) {
        hasLeadAssignedEarlier = true;
        finalEntries.add(
          entry.copyWith(
            assignedRole: RoleCategory.leadVocal,
            clearAssignedInstrument: true,
            needsAttention: false,
          ),
        );
      } else if (!canMusician && !canLead && canBacking) {
        finalEntries.add(
          entry.copyWith(
            assignedRole: RoleCategory.backingVocal,
            clearAssignedInstrument: true,
            needsAttention: false,
          ),
        );
      } else if (canMusician && (canLead || canBacking)) {
        final inVocalZone =
            entry.precededByBlankLine ||
            hasLeadAssignedEarlier ||
            (firstVocalOnlyIdx != -1 && i > firstVocalOnlyIdx);
        if (inVocalZone) {
          final role = canBacking
              ? RoleCategory.backingVocal
              : RoleCategory.leadVocal;
          if (role == RoleCategory.leadVocal) hasLeadAssignedEarlier = true;
          finalEntries.add(
            entry.copyWith(
              assignedRole: role,
              clearAssignedInstrument: true,
              needsAttention: true,
            ),
          );
        } else {
          final pickedInst = _pickInstrument(server, usedInstruments);
          if (pickedInst != null) usedInstruments.add(pickedInst);
          finalEntries.add(
            entry.copyWith(
              assignedRole: RoleCategory.musician,
              assignedInstrument: pickedInst,
              needsAttention: true,
            ),
          );
        }
      } else if (canLead && canBacking) {
        final role = (!hasLeadAssignedEarlier && !entry.precededByBlankLine)
            ? RoleCategory.leadVocal
            : RoleCategory.backingVocal;
        if (role == RoleCategory.leadVocal) hasLeadAssignedEarlier = true;
        finalEntries.add(
          entry.copyWith(
            assignedRole: role,
            clearAssignedInstrument: true,
            needsAttention: true,
          ),
        );
      } else {
        finalEntries.add(
          entry.copyWith(
            clearAssignedRole: true,
            clearAssignedInstrument: true,
            needsAttention: true,
          ),
        );
      }
    }

    return slot.copyWith(entries: finalEntries);
  }

  String? _pickInstrument(WorshipServer server, Set<String> usedInstruments) {
    if (server.instruments.isEmpty) return null;
    for (final inst in server.instruments) {
      if (!usedInstruments.contains(inst)) return inst;
    }
    return server.instruments.first;
  }

  WorshipServer? _findExactMatch(
    String normKey,
    List<WorshipServer> servers,
  ) {
    // 1. Exact full normalized name match (active preferred)
    final activeExact = servers.where(
      (s) => s.isActive && normalizeName(s.name) == normKey,
    );
    if (activeExact.isNotEmpty) return activeExact.first;

    final anyExact = servers.where((s) => normalizeName(s.name) == normKey);
    if (anyExact.isNotEmpty) return anyExact.first;

    // 2. Unique first-word match (e.g. 'emanuel' -> 'Emanuel Jesús')
    final firstWordMatches = servers.where((s) {
      if (!s.isActive) return false;
      final parts = normalizeName(s.name).split(' ');
      return parts.isNotEmpty && parts.first == normKey;
    }).toList();
    if (firstWordMatches.length == 1) {
      return firstWordMatches.first;
    }

    return null;
  }

  ServerMatchSuggestion? _findClosestMatch(
    String normKey,
    List<WorshipServer> servers,
  ) {
    if (normKey.length < 3) return null;
    final keyPhonetic = phoneticKey(normKey);

    ServerMatchSuggestion? best;
    for (final server in servers) {
      if (!server.isActive) continue;
      final candidateNorm = normalizeName(server.name);
      final candidateFirst = candidateNorm.split(' ').first;
      final candidatePhonetic = phoneticKey(candidateFirst);

      double? score;
      if (keyPhonetic == candidatePhonetic) {
        score = 0.95;
      } else {
        final dist = levenshteinDistance(normKey, candidateFirst);
        final maxLen = math.max(normKey.length, candidateFirst.length);
        final minPhoneticLen = math.min(
          keyPhonetic.length,
          candidatePhonetic.length,
        );
        if (minPhoneticLen >= 4 &&
            (candidatePhonetic.startsWith(keyPhonetic) ||
                keyPhonetic.startsWith(candidatePhonetic))) {
          score = 0.85;
        } else if (maxLen >= 4 && dist <= 2) {
          score = 1.0 - (dist / maxLen);
        }
      }

      if (score != null && (best == null || score > best.similarity)) {
        best = ServerMatchSuggestion(server: server, similarity: score);
      }
    }

    return best;
  }

  ({ServiceMode mode, String? customLabel, bool applyBoth, bool includeBacking})?
  _detectSpecialMode({
    required String rawCleanLine,
    required String normUpper,
    required String? activeTimeLabel,
    required AppSettings settings,
  }) {
    var applyBoth = activeTimeLabel == null;
    var workingNorm = normUpper;
    var workingRaw = rawCleanLine;

    final bothPrefix = RegExp(
      r'^(?:EN\s+AMBOS(?:\s+CULTOS)?|AMBOS\s+CULTOS|TODO\s+EL\s+DIA)\s*:?\s*',
      caseSensitive: false,
    );
    if (bothPrefix.hasMatch(workingNorm)) {
      applyBoth = true;
      workingNorm = workingNorm.replaceFirst(bothPrefix, '').trim();
      workingRaw = workingRaw
          .replaceFirst(
            RegExp(
              r'^(?:EN\s+AMBOS(?:\s+CULTOS)?|AMBOS\s+CULTOS|TODO\s+EL\s+DIA)\s*:?\s*',
              caseSensitive: false,
            ),
            '',
          )
          .trim();
    }

    final youthNorm = normalizeName(settings.youthLabel).toUpperCase();
    final pastorNorm = normalizeName(settings.pastorLabel).toUpperCase();
    final generalNorm = normalizeName(settings.generalTeamLabel).toUpperCase();

    if (workingNorm == youthNorm ||
        workingNorm.contains('ALABANZA ADA') ||
        workingNorm == 'JOVENES' ||
        workingNorm.contains('MINISTERIO DE JOVENES')) {
      return (
        mode: ServiceMode.youthMinistry,
        customLabel: null,
        applyBoth: applyBoth,
        includeBacking: false,
      );
    }

    if (workingNorm == pastorNorm ||
        workingNorm.contains('CARGO DEL PASTOR') ||
        workingNorm == 'PASTOR') {
      return (
        mode: ServiceMode.pastorLed,
        customLabel: null,
        applyBoth: applyBoth,
        includeBacking: false,
      );
    }

    if (workingNorm == generalNorm ||
        workingNorm.contains('ALABANZA GENERAL') ||
        workingNorm == 'AYUNO') {
      return (
        mode: ServiceMode.generalFasting,
        customLabel: null,
        applyBoth: applyBoth,
        includeBacking: true,
      );
    }

    if (bothPrefix.hasMatch(normUpper) && workingRaw.isNotEmpty) {
      return (
        mode: ServiceMode.customSpecial,
        customLabel: workingRaw,
        applyBoth: true,
        includeBacking: false,
      );
    }

    return null;
  }
}

class _MutableSundayBuilder {
  _MutableSundayBuilder(this.day);

  final int day;
  ParsedSlotDraft service8am = const ParsedSlotDraft(timeLabel: '8:00AM');
  ParsedSlotDraft service10am = const ParsedSlotDraft(timeLabel: '10:00AM');
}

import 'package:flutter/foundation.dart';

import 'server_role.dart';
import 'service_slot.dart';
import 'worship_server.dart';

enum UnresolvedAction {
  createNew,
  linkExisting,
  ignore,
}

@immutable
class ServerMatchSuggestion {
  const ServerMatchSuggestion({
    required this.server,
    required this.similarity,
  });

  final WorshipServer server;
  final double similarity;
}

@immutable
class UnresolvedServerDraft {
  const UnresolvedServerDraft({
    required this.normalizedKey,
    required this.rawName,
    this.occurrencesCount = 1,
    this.closestMatch,
    this.action = UnresolvedAction.createNew,
    this.linkedServerId,
    this.newInstruments = const <String>[],
    this.newCanLeadVocal = false,
    this.newCanBackingVocal = false,
  });

  final String normalizedKey;
  final String rawName;
  final int occurrencesCount;
  final ServerMatchSuggestion? closestMatch;
  final UnresolvedAction action;
  final String? linkedServerId;
  final List<String> newInstruments;
  final bool newCanLeadVocal;
  final bool newCanBackingVocal;

  bool get isResolved => switch (action) {
    UnresolvedAction.ignore => true,
    UnresolvedAction.linkExisting => linkedServerId != null,
    UnresolvedAction.createNew =>
      newInstruments.isNotEmpty || newCanLeadVocal || newCanBackingVocal,
  };

  WorshipServer toTemporaryServer() {
    return WorshipServer(
      id: '__draft__$normalizedKey',
      name: rawName,
      instruments: newInstruments,
      canLeadVocal: newCanLeadVocal,
      canBackingVocal: newCanBackingVocal,
    );
  }

  UnresolvedServerDraft copyWith({
    String? normalizedKey,
    String? rawName,
    int? occurrencesCount,
    ServerMatchSuggestion? closestMatch,
    bool clearClosestMatch = false,
    UnresolvedAction? action,
    String? linkedServerId,
    bool clearLinkedServerId = false,
    List<String>? newInstruments,
    bool? newCanLeadVocal,
    bool? newCanBackingVocal,
  }) {
    return UnresolvedServerDraft(
      normalizedKey: normalizedKey ?? this.normalizedKey,
      rawName: rawName ?? this.rawName,
      occurrencesCount: occurrencesCount ?? this.occurrencesCount,
      closestMatch: clearClosestMatch
          ? null
          : (closestMatch ?? this.closestMatch),
      action: action ?? this.action,
      linkedServerId: clearLinkedServerId
          ? null
          : (linkedServerId ?? this.linkedServerId),
      newInstruments: newInstruments ?? this.newInstruments,
      newCanLeadVocal: newCanLeadVocal ?? this.newCanLeadVocal,
      newCanBackingVocal: newCanBackingVocal ?? this.newCanBackingVocal,
    );
  }
}

@immutable
class ParsedPersonEntry {
  const ParsedPersonEntry({
    required this.entryId,
    required this.rawName,
    required this.normalizedKey,
    this.matchedServerId,
    this.precededByBlankLine = false,
    this.explicitSectionHint,
    this.assignedRole,
    this.assignedInstrument,
    this.manuallyOverridden = false,
    this.needsAttention = false,
    this.saveRoleToProfile = false,
  });

  final String entryId;
  final String rawName;
  final String normalizedKey;
  final String? matchedServerId;
  final bool precededByBlankLine;
  final RoleCategory? explicitSectionHint;
  final RoleCategory? assignedRole;
  final String? assignedInstrument;
  final bool manuallyOverridden;
  final bool needsAttention;
  final bool saveRoleToProfile;

  ParsedPersonEntry copyWith({
    String? entryId,
    String? rawName,
    String? normalizedKey,
    String? matchedServerId,
    bool clearMatchedServerId = false,
    bool? precededByBlankLine,
    RoleCategory? explicitSectionHint,
    RoleCategory? assignedRole,
    bool clearAssignedRole = false,
    String? assignedInstrument,
    bool clearAssignedInstrument = false,
    bool? manuallyOverridden,
    bool? needsAttention,
    bool? saveRoleToProfile,
  }) {
    return ParsedPersonEntry(
      entryId: entryId ?? this.entryId,
      rawName: rawName ?? this.rawName,
      normalizedKey: normalizedKey ?? this.normalizedKey,
      matchedServerId: clearMatchedServerId
          ? null
          : (matchedServerId ?? this.matchedServerId),
      precededByBlankLine: precededByBlankLine ?? this.precededByBlankLine,
      explicitSectionHint: explicitSectionHint ?? this.explicitSectionHint,
      assignedRole: clearAssignedRole
          ? null
          : (assignedRole ?? this.assignedRole),
      assignedInstrument: clearAssignedInstrument
          ? null
          : (assignedInstrument ?? this.assignedInstrument),
      manuallyOverridden: manuallyOverridden ?? this.manuallyOverridden,
      needsAttention: needsAttention ?? this.needsAttention,
      saveRoleToProfile: saveRoleToProfile ?? this.saveRoleToProfile,
    );
  }
}

@immutable
class ParsedSlotDraft {
  const ParsedSlotDraft({
    required this.timeLabel,
    this.mode = ServiceMode.regular,
    this.customLabel,
    this.includeBackingVocalsInSpecial = false,
    this.entries = const <ParsedPersonEntry>[],
  });

  final String timeLabel;
  final ServiceMode mode;
  final String? customLabel;
  final bool includeBackingVocalsInSpecial;
  final List<ParsedPersonEntry> entries;

  bool get hasContent =>
      mode != ServiceMode.regular || entries.isNotEmpty;

  ParsedSlotDraft copyWith({
    String? timeLabel,
    ServiceMode? mode,
    String? customLabel,
    bool clearCustomLabel = false,
    bool? includeBackingVocalsInSpecial,
    List<ParsedPersonEntry>? entries,
  }) {
    return ParsedSlotDraft(
      timeLabel: timeLabel ?? this.timeLabel,
      mode: mode ?? this.mode,
      customLabel: clearCustomLabel ? null : (customLabel ?? this.customLabel),
      includeBackingVocalsInSpecial:
          includeBackingVocalsInSpecial ?? this.includeBackingVocalsInSpecial,
      entries: entries ?? this.entries,
    );
  }
}

@immutable
class ParsedSundayDraft {
  const ParsedSundayDraft({
    required this.dayNumber,
    required this.matchedSundayDate,
    required this.service8am,
    required this.service10am,
  });

  final int dayNumber;
  final DateTime? matchedSundayDate;
  final ParsedSlotDraft service8am;
  final ParsedSlotDraft service10am;

  bool get isValidSundayInMonth => matchedSundayDate != null;

  ParsedSundayDraft copyWith({
    int? dayNumber,
    DateTime? matchedSundayDate,
    bool clearMatchedSundayDate = false,
    ParsedSlotDraft? service8am,
    ParsedSlotDraft? service10am,
  }) {
    return ParsedSundayDraft(
      dayNumber: dayNumber ?? this.dayNumber,
      matchedSundayDate: clearMatchedSundayDate
          ? null
          : (matchedSundayDate ?? this.matchedSundayDate),
      service8am: service8am ?? this.service8am,
      service10am: service10am ?? this.service10am,
    );
  }
}

@immutable
class ParsedScheduleDraft {
  const ParsedScheduleDraft({
    required this.targetYear,
    required this.targetMonth,
    required this.sundays,
    required this.unresolvedByKey,
    this.suggestedMonth,
  });

  final int targetYear;
  final int targetMonth;
  final List<ParsedSundayDraft> sundays;
  final Map<String, UnresolvedServerDraft> unresolvedByKey;
  final ({int year, int month})? suggestedMonth;

  ParsedScheduleDraft copyWith({
    int? targetYear,
    int? targetMonth,
    List<ParsedSundayDraft>? sundays,
    Map<String, UnresolvedServerDraft>? unresolvedByKey,
    ({int year, int month})? suggestedMonth,
    bool clearSuggestedMonth = false,
  }) {
    return ParsedScheduleDraft(
      targetYear: targetYear ?? this.targetYear,
      targetMonth: targetMonth ?? this.targetMonth,
      sundays: sundays ?? this.sundays,
      unresolvedByKey: unresolvedByKey ?? this.unresolvedByKey,
      suggestedMonth: clearSuggestedMonth
          ? null
          : (suggestedMonth ?? this.suggestedMonth),
    );
  }
}

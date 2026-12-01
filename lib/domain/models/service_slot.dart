import 'package:flutter/foundation.dart';

/// Modality for a Sunday worship service slot.
enum ServiceMode {
  regular,
  youthMinistry,
  pastorLed,
  generalFasting,
  customSpecial;

  String get label => switch (this) {
    ServiceMode.regular => 'Regular',
    ServiceMode.youthMinistry => 'Alabanza ADA',
    ServiceMode.pastorLed => 'A cargo del Pastor',
    ServiceMode.generalFasting => 'Ayuno / Alabanza General',
    ServiceMode.customSpecial => 'Evento Especial',
  };

  static ServiceMode fromName(String? value) {
    return ServiceMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ServiceMode.regular,
    );
  }
}

/// A musician assignment in a service, retaining the specific instrument played
/// for peer workload comparisons.
@immutable
class MusicianAssignment {
  const MusicianAssignment({
    required this.serverId,
    this.instrument,
  });

  final String serverId;
  final String? instrument;

  MusicianAssignment copyWith({
    String? serverId,
    String? instrument,
    bool clearInstrument = false,
  }) {
    return MusicianAssignment(
      serverId: serverId ?? this.serverId,
      instrument: clearInstrument ? null : (instrument ?? this.instrument),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'serverId': serverId,
      'instrument': instrument,
    };
  }

  factory MusicianAssignment.fromJson(Map<String, dynamic> json) {
    final rawInst = json['instrument']?.toString().trim();
    return MusicianAssignment(
      serverId: (json['serverId'] ?? '').toString(),
      instrument: (rawInst == null || rawInst.isEmpty) ? null : rawInst,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MusicianAssignment &&
          runtimeType == other.runtimeType &&
          serverId == other.serverId &&
          instrument == other.instrument;

  @override
  int get hashCode => Object.hash(serverId, instrument);
}

/// Immutable domain model for a single Sunday service (8:00AM or 10:00AM).
@immutable
class ServiceSlot {
  const ServiceSlot({
    required this.timeLabel,
    this.mode = ServiceMode.regular,
    this.customLabel,
    this.includeBackingVocalsInSpecial = false,
    this.musicians = const <MusicianAssignment>[],
    this.leadVocalIds = const <String>[],
    this.backingVocalIds = const <String>[],
  });

  final String timeLabel;
  final ServiceMode mode;
  final String? customLabel;
  final bool includeBackingVocalsInSpecial;
  final List<MusicianAssignment> musicians;
  final List<String> leadVocalIds;
  final List<String> backingVocalIds;

  bool get showsMusiciansAndLead => mode == ServiceMode.regular;

  bool get showsBackingVocals =>
      mode == ServiceMode.regular ||
      mode == ServiceMode.generalFasting ||
      (mode == ServiceMode.customSpecial && includeBackingVocalsInSpecial);

  bool get isConfigured {
    return switch (mode) {
      ServiceMode.regular =>
        musicians.isNotEmpty ||
            leadVocalIds.isNotEmpty ||
            backingVocalIds.isNotEmpty,
      ServiceMode.youthMinistry ||
      ServiceMode.pastorLed ||
      ServiceMode.generalFasting => true,
      ServiceMode.customSpecial => (customLabel ?? '').trim().isNotEmpty,
    };
  }

  /// Distinct server IDs actively assigned to this service slot.
  Set<String> get distinctAssignedServerIds {
    final ids = <String>{};
    if (showsMusiciansAndLead) {
      for (final m in musicians) {
        if (m.serverId.isNotEmpty) ids.add(m.serverId);
      }
      for (final id in leadVocalIds) {
        if (id.isNotEmpty) ids.add(id);
      }
    }
    if (showsBackingVocals) {
      for (final id in backingVocalIds) {
        if (id.isNotEmpty) ids.add(id);
      }
    }
    return ids;
  }

  ServiceSlot cleared() {
    return ServiceSlot(
      timeLabel: timeLabel,
      mode: ServiceMode.regular,
    );
  }

  ServiceSlot copyWith({
    String? timeLabel,
    ServiceMode? mode,
    String? customLabel,
    bool clearCustomLabel = false,
    bool? includeBackingVocalsInSpecial,
    List<MusicianAssignment>? musicians,
    List<String>? leadVocalIds,
    List<String>? backingVocalIds,
  }) {
    return ServiceSlot(
      timeLabel: timeLabel ?? this.timeLabel,
      mode: mode ?? this.mode,
      customLabel: clearCustomLabel ? null : (customLabel ?? this.customLabel),
      includeBackingVocalsInSpecial:
          includeBackingVocalsInSpecial ?? this.includeBackingVocalsInSpecial,
      musicians: musicians ?? this.musicians,
      leadVocalIds: leadVocalIds ?? this.leadVocalIds,
      backingVocalIds: backingVocalIds ?? this.backingVocalIds,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'timeLabel': timeLabel,
      'mode': mode.name,
      'customLabel': customLabel,
      'includeBackingVocalsInSpecial': includeBackingVocalsInSpecial,
      'musicians': musicians.map((m) => m.toJson()).toList(growable: false),
      'leadVocalIds': leadVocalIds,
      'backingVocalIds': backingVocalIds,
    };
  }

  factory ServiceSlot.fromJson(Map<String, dynamic> json) {
    final rawMusicians = json['musicians'];
    final musicians = rawMusicians is List
        ? rawMusicians
              .whereType<Map>()
              .map((m) => MusicianAssignment.fromJson(
                    Map<String, dynamic>.from(m),
                  ))
              .where((m) => m.serverId.isNotEmpty)
              .toList(growable: false)
        : const <MusicianAssignment>[];

    final rawLeads = json['leadVocalIds'];
    final leads = rawLeads is List
        ? rawLeads
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    final rawBacking = json['backingVocalIds'];
    final backing = rawBacking is List
        ? rawBacking
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    final mode = ServiceMode.fromName(json['mode']?.toString());
    final rawCustom = json['customLabel']?.toString();

    return ServiceSlot(
      timeLabel: (json['timeLabel'] ?? '8:00AM').toString(),
      mode: mode,
      customLabel: (rawCustom == null || rawCustom.isEmpty) ? null : rawCustom,
      includeBackingVocalsInSpecial:
          json['includeBackingVocalsInSpecial'] == true ||
          (mode == ServiceMode.generalFasting &&
              json['includeBackingVocalsInSpecial'] == null),
      musicians: List<MusicianAssignment>.unmodifiable(musicians),
      leadVocalIds: List<String>.unmodifiable(leads),
      backingVocalIds: List<String>.unmodifiable(backing),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ServiceSlot &&
          runtimeType == other.runtimeType &&
          timeLabel == other.timeLabel &&
          mode == other.mode &&
          customLabel == other.customLabel &&
          includeBackingVocalsInSpecial ==
              other.includeBackingVocalsInSpecial &&
          listEquals(musicians, other.musicians) &&
          listEquals(leadVocalIds, other.leadVocalIds) &&
          listEquals(backingVocalIds, other.backingVocalIds);

  @override
  int get hashCode => Object.hash(
    timeLabel,
    mode,
    customLabel,
    includeBackingVocalsInSpecial,
    Object.hashAll(musicians),
    Object.hashAll(leadVocalIds),
    Object.hashAll(backingVocalIds),
  );
}

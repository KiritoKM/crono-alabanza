import 'package:flutter/foundation.dart';

import 'server_role.dart';

/// Immutable domain model representing a worship ministry team member.
@immutable
class WorshipServer {
  const WorshipServer({
    required this.id,
    required this.name,
    this.instruments = const <String>[],
    this.canLeadVocal = false,
    this.canBackingVocal = false,
    this.isActive = true,
    this.maxServicesPerMonth,
    this.notes = '',
  });

  final String id;
  final String name;
  final List<String> instruments;
  final bool canLeadVocal;
  final bool canBackingVocal;
  final bool isActive;
  final int? maxServicesPerMonth;
  final String notes;

  bool get isMusician => instruments.isNotEmpty;

  bool get hasAnyRole => isMusician || canLeadVocal || canBackingVocal;

  /// Checks whether this server can fulfill [category], optionally matching [instrument].
  bool canServeAs(RoleCategory category, {String? instrument}) {
    return switch (category) {
      RoleCategory.musician =>
        instrument != null && instrument.isNotEmpty
            ? instruments.contains(instrument)
            : isMusician,
      RoleCategory.leadVocal => canLeadVocal,
      RoleCategory.backingVocal => canBackingVocal,
    };
  }

  /// Human-readable tags summarizing all roles and instruments.
  List<String> get roleSummaryTags => <String>[
    ...instruments,
    if (canLeadVocal) 'Voz Principal',
    if (canBackingVocal) 'Voces de Apoyo',
  ];

  /// Initials for compact avatar display.
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  WorshipServer copyWith({
    String? id,
    String? name,
    List<String>? instruments,
    bool? canLeadVocal,
    bool? canBackingVocal,
    bool? isActive,
    int? maxServicesPerMonth,
    bool clearMaxServicesPerMonth = false,
    String? notes,
  }) {
    return WorshipServer(
      id: id ?? this.id,
      name: name ?? this.name,
      instruments: instruments ?? this.instruments,
      canLeadVocal: canLeadVocal ?? this.canLeadVocal,
      canBackingVocal: canBackingVocal ?? this.canBackingVocal,
      isActive: isActive ?? this.isActive,
      maxServicesPerMonth: clearMaxServicesPerMonth
          ? null
          : (maxServicesPerMonth ?? this.maxServicesPerMonth),
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'instruments': instruments,
      'canLeadVocal': canLeadVocal,
      'canBackingVocal': canBackingVocal,
      'isActive': isActive,
      'maxServicesPerMonth': maxServicesPerMonth,
      'notes': notes,
    };
  }

  factory WorshipServer.fromJson(Map<String, dynamic> json) {
    final rawInstruments = json['instruments'];
    final instruments = rawInstruments is List
        ? rawInstruments
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    return WorshipServer(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      instruments: List<String>.unmodifiable(instruments),
      canLeadVocal: json['canLeadVocal'] == true,
      canBackingVocal: json['canBackingVocal'] == true,
      isActive: json['isActive'] != false,
      maxServicesPerMonth: json['maxServicesPerMonth'] is num
          ? (json['maxServicesPerMonth'] as num).toInt()
          : null,
      notes: (json['notes'] ?? '').toString(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorshipServer &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          listEquals(instruments, other.instruments) &&
          canLeadVocal == other.canLeadVocal &&
          canBackingVocal == other.canBackingVocal &&
          isActive == other.isActive &&
          maxServicesPerMonth == other.maxServicesPerMonth &&
          notes == other.notes;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    Object.hashAll(instruments),
    canLeadVocal,
    canBackingVocal,
    isActive,
    maxServicesPerMonth,
    notes,
  );
}

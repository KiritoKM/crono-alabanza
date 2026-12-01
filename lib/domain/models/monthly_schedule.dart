import 'package:flutter/foundation.dart';

import 'service_slot.dart';

/// Immutable domain model for a single Sunday (8:00AM and 10:00AM services).
@immutable
class SundaySchedule {
  SundaySchedule({
    required DateTime date,
    ServiceSlot? service8am,
    ServiceSlot? service10am,
  }) : date = DateTime(date.year, date.month, date.day),
       service8am = service8am ?? const ServiceSlot(timeLabel: '8:00AM'),
       service10am = service10am ?? const ServiceSlot(timeLabel: '10:00AM');

  final DateTime date;
  final ServiceSlot service8am;
  final ServiceSlot service10am;

  String get dateKey =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String get pdfSundayHeader =>
      'DOMINGO ${date.day.toString().padLeft(2, '0')}';

  String get displayTitle =>
      'Domingo ${date.day.toString().padLeft(2, '0')}';

  bool get isFullyConfigured =>
      service8am.isConfigured && service10am.isConfigured;

  bool get hasAnyAssignments =>
      service8am.isConfigured || service10am.isConfigured;

  SundaySchedule copyWith({
    DateTime? date,
    ServiceSlot? service8am,
    ServiceSlot? service10am,
  }) {
    return SundaySchedule(
      date: date ?? this.date,
      service8am: service8am ?? this.service8am,
      service10am: service10am ?? this.service10am,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'date': dateKey,
      'service8am': service8am.toJson(),
      'service10am': service10am.toJson(),
    };
  }

  factory SundaySchedule.fromJson(Map<String, dynamic> json) {
    final parsedDate = DateTime.parse((json['date'] ?? '').toString());
    final raw8 = json['service8am'];
    final raw10 = json['service10am'];
    return SundaySchedule(
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      service8am: raw8 is Map
          ? ServiceSlot.fromJson(Map<String, dynamic>.from(raw8))
                .copyWith(timeLabel: '8:00AM')
          : const ServiceSlot(timeLabel: '8:00AM'),
      service10am: raw10 is Map
          ? ServiceSlot.fromJson(Map<String, dynamic>.from(raw10))
                .copyWith(timeLabel: '10:00AM')
          : const ServiceSlot(timeLabel: '10:00AM'),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SundaySchedule &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          service8am == other.service8am &&
          service10am == other.service10am;

  @override
  int get hashCode => Object.hash(date, service8am, service10am);
}

/// Immutable domain model for a monthly worship schedule.
@immutable
class MonthlySchedule {
  const MonthlySchedule({
    required this.year,
    required this.month,
    required this.sundays,
    this.customNotes,
  });

  final int year;
  final int month;
  final List<SundaySchedule> sundays;
  final List<String>? customNotes;

  String get monthKey => '$year-${month.toString().padLeft(2, '0')}';

  int get configuredSundaysCount =>
      sundays.where((s) => s.isFullyConfigured).length;

  MonthlySchedule copyWith({
    int? year,
    int? month,
    List<SundaySchedule>? sundays,
    List<String>? customNotes,
    bool clearCustomNotes = false,
  }) {
    return MonthlySchedule(
      year: year ?? this.year,
      month: month ?? this.month,
      sundays: sundays ?? this.sundays,
      customNotes: clearCustomNotes ? null : (customNotes ?? this.customNotes),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'year': year,
      'month': month,
      'sundays': sundays.map((s) => s.toJson()).toList(growable: false),
      'customNotes': customNotes,
    };
  }

  factory MonthlySchedule.fromJson(Map<String, dynamic> json) {
    final rawSundays = json['sundays'];
    final sundays = rawSundays is List
        ? rawSundays
              .whereType<Map>()
              .map((s) => SundaySchedule.fromJson(Map<String, dynamic>.from(s)))
              .toList(growable: false)
        : const <SundaySchedule>[];
    final rawNotes = json['customNotes'];
    final notes = rawNotes is List
        ? rawNotes.map((e) => e.toString()).toList(growable: false)
        : null;

    return MonthlySchedule(
      year: (json['year'] as num).toInt(),
      month: (json['month'] as num).toInt(),
      sundays: List<SundaySchedule>.unmodifiable(sundays),
      customNotes: notes == null ? null : List<String>.unmodifiable(notes),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MonthlySchedule &&
          runtimeType == other.runtimeType &&
          year == other.year &&
          month == other.month &&
          listEquals(sundays, other.sundays) &&
          listEquals(customNotes, other.customNotes);

  @override
  int get hashCode => Object.hash(
    year,
    month,
    Object.hashAll(sundays),
    customNotes == null ? null : Object.hashAll(customNotes!),
  );
}

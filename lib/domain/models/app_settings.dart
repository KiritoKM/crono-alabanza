import 'package:flutter/foundation.dart';

import 'server_role.dart';

enum AppThemePreference {
  system,
  light,
  dark;

  String get label => switch (this) {
    AppThemePreference.system => 'Sistema',
    AppThemePreference.light => 'Claro',
    AppThemePreference.dark => 'Oscuro',
  };

  static AppThemePreference fromName(String? value) {
    return AppThemePreference.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AppThemePreference.light,
    );
  }
}

/// Default PDF notes matching the church's official schedule header.
const List<String> kDefaultPdfNotes = <String>[
  'Estar una hora antes de cada servicio para llevar a cabo oración, calentamiento, organización y ultimar detalles.',
  'Faltando máximo 10 minutos antes de iniciar el servicio nos disponemos para orar',
  'Tener presente la presentación personal',
  'El día que no estemos programados debemos de congregarnos (indicación pastoral), he implementar las canciones que se están montando en nuestros repertorios y las que el pastor envió',
];

@immutable
class AppSettings {
  const AppSettings({
    this.pdfNotes = kDefaultPdfNotes,
    this.youthLabel = 'ALABANZA ADA',
    this.pastorLabel = 'ALABANZA A CARGO DEL PASTOR',
    this.generalTeamLabel = 'Equipo de Alabanza General',
    this.availableInstruments = kDefaultInstruments,
    this.overloadServicesThreshold = 4,
    this.maxConsecutiveSundays = 2,
    this.historyMonthsWindow = 2,
    this.themePreference = AppThemePreference.light,
  });

  final List<String> pdfNotes;
  final String youthLabel;
  final String pastorLabel;
  final String generalTeamLabel;
  final List<String> availableInstruments;
  final int overloadServicesThreshold;
  final int maxConsecutiveSundays;
  final int historyMonthsWindow;
  final AppThemePreference themePreference;

  AppSettings copyWith({
    List<String>? pdfNotes,
    String? youthLabel,
    String? pastorLabel,
    String? generalTeamLabel,
    List<String>? availableInstruments,
    int? overloadServicesThreshold,
    int? maxConsecutiveSundays,
    int? historyMonthsWindow,
    AppThemePreference? themePreference,
  }) {
    return AppSettings(
      pdfNotes: pdfNotes ?? this.pdfNotes,
      youthLabel: youthLabel ?? this.youthLabel,
      pastorLabel: pastorLabel ?? this.pastorLabel,
      generalTeamLabel: generalTeamLabel ?? this.generalTeamLabel,
      availableInstruments: availableInstruments ?? this.availableInstruments,
      overloadServicesThreshold:
          overloadServicesThreshold ?? this.overloadServicesThreshold,
      maxConsecutiveSundays:
          maxConsecutiveSundays ?? this.maxConsecutiveSundays,
      historyMonthsWindow: historyMonthsWindow ?? this.historyMonthsWindow,
      themePreference: themePreference ?? this.themePreference,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'pdfNotes': pdfNotes,
      'youthLabel': youthLabel,
      'pastorLabel': pastorLabel,
      'generalTeamLabel': generalTeamLabel,
      'availableInstruments': availableInstruments,
      'overloadServicesThreshold': overloadServicesThreshold,
      'maxConsecutiveSundays': maxConsecutiveSundays,
      'historyMonthsWindow': historyMonthsWindow,
      'themePreference': themePreference.name,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawNotes = json['pdfNotes'];
    final notes = rawNotes is List
        ? rawNotes
              .map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList(growable: false)
        : kDefaultPdfNotes;

    final rawInstruments = json['availableInstruments'];
    final instruments = rawInstruments is List
        ? rawInstruments
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false)
        : kDefaultInstruments;

    return AppSettings(
      pdfNotes: List<String>.unmodifiable(
        notes.isEmpty ? kDefaultPdfNotes : notes,
      ),
      youthLabel: (json['youthLabel'] ?? 'ALABANZA ADA').toString(),
      pastorLabel:
          (json['pastorLabel'] ?? 'ALABANZA A CARGO DEL PASTOR').toString(),
      generalTeamLabel:
          (json['generalTeamLabel'] ?? 'Equipo de Alabanza General').toString(),
      availableInstruments: List<String>.unmodifiable(
        instruments.isEmpty ? kDefaultInstruments : instruments,
      ),
      overloadServicesThreshold:
          json['overloadServicesThreshold'] is num
              ? (json['overloadServicesThreshold'] as num).toInt().clamp(1, 20)
              : 4,
      maxConsecutiveSundays:
          json['maxConsecutiveSundays'] is num
              ? (json['maxConsecutiveSundays'] as num).toInt().clamp(1, 10)
              : 2,
      historyMonthsWindow:
          json['historyMonthsWindow'] is num
              ? (json['historyMonthsWindow'] as num).toInt().clamp(0, 6)
              : 2,
      themePreference: AppThemePreference.fromName(
        json['themePreference']?.toString(),
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettings &&
          runtimeType == other.runtimeType &&
          listEquals(pdfNotes, other.pdfNotes) &&
          youthLabel == other.youthLabel &&
          pastorLabel == other.pastorLabel &&
          generalTeamLabel == other.generalTeamLabel &&
          listEquals(availableInstruments, other.availableInstruments) &&
          overloadServicesThreshold == other.overloadServicesThreshold &&
          maxConsecutiveSundays == other.maxConsecutiveSundays &&
          historyMonthsWindow == other.historyMonthsWindow &&
          themePreference == other.themePreference;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(pdfNotes),
    youthLabel,
    pastorLabel,
    generalTeamLabel,
    Object.hashAll(availableInstruments),
    overloadServicesThreshold,
    maxConsecutiveSundays,
    historyMonthsWindow,
    themePreference,
  );
}

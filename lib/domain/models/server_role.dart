/// Categories of worship ministry roles.
enum RoleCategory {
  musician,
  leadVocal,
  backingVocal;

  String get label => switch (this) {
    RoleCategory.musician => 'Músicos',
    RoleCategory.leadVocal => 'Voz Principal',
    RoleCategory.backingVocal => 'Voces de Apoyo',
  };

  String get singularLabel => switch (this) {
    RoleCategory.musician => 'Músico',
    RoleCategory.leadVocal => 'Voz Principal',
    RoleCategory.backingVocal => 'Voz de Apoyo',
  };

  String get pdfHeading => switch (this) {
    RoleCategory.musician => 'MUSICOS',
    RoleCategory.leadVocal => 'VOZ PRINCIPAL',
    RoleCategory.backingVocal => 'VOCES DE APOYO',
  };

  static RoleCategory fromName(String? value) {
    return RoleCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => RoleCategory.musician,
    );
  }
}

/// Default instrument options for worship musicians.
const List<String> kDefaultInstruments = <String>[
  'Pianista',
  'Baterista',
  'Bajista',
  'Guitarrista',
  'Guitarra Acústica',
  'Percusión',
];

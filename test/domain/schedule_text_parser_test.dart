import 'package:crono_alabanza/data/services/sample_data_seeder.dart';
import 'package:crono_alabanza/domain/models/app_settings.dart';
import 'package:crono_alabanza/domain/models/server_role.dart';
import 'package:crono_alabanza/domain/models/service_slot.dart';
import 'package:crono_alabanza/domain/use_cases/schedule_text_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = ScheduleTextParser();
  const settings = AppSettings();
  final servers = SampleDataSeeder.buildSampleServers();

  const sampleWhatsappText = '''
*06* 
EN AMBOS ALABANZA ADA

 *13* 
 ( *8:00am* ) 
David 
Danny
Mayra 

Ingrid 
Diana 
Darling 

( *10:00am* )
David 
Daniel 
Mayra 
Yolima 
Gloria 


 *20*

( *8:00am* ) 
Emanuel 
Daniel 
Deysi 
Gloria 
Diana 

( *10:00am* )
Julián 
Daniel 
Julián 
Yolima 
Ingrid
''';

  group('ScheduleTextParser', () {
    test('parses WhatsApp sample text, special modes, roles, duplicates, and unresolved matches', () {
      final draft = parser.parse(
        rawText: sampleWhatsappText,
        targetYear: 2026,
        targetMonth: 9,
        existingServers: servers,
        settings: settings,
      );

      expect(draft.sundays.length, equals(3));
      expect(draft.suggestedMonth, isNull);

      // *06* EN AMBOS ALABANZA ADA
      final d6 = draft.sundays[0];
      expect(d6.dayNumber, equals(6));
      expect(d6.isValidSundayInMonth, isTrue);
      expect(d6.service8am.mode, equals(ServiceMode.youthMinistry));
      expect(d6.service10am.mode, equals(ServiceMode.youthMinistry));

      // *13* (8:00am)
      final d13 = draft.sundays[1];
      expect(d13.dayNumber, equals(13));
      final d13_8 = d13.service8am.entries;
      expect(d13_8.length, equals(6));
      expect(d13_8[0].assignedRole, equals(RoleCategory.musician));
      expect(d13_8[0].assignedInstrument, equals('Bajista'));
      expect(d13_8[1].assignedRole, equals(RoleCategory.musician));
      expect(d13_8[1].assignedInstrument, equals('Baterista'));
      expect(d13_8[2].assignedRole, equals(RoleCategory.leadVocal));
      expect(d13_8[3].rawName, equals('Ingrid'));
      expect(d13_8[3].assignedRole, isNull); // unresolved
      expect(d13_8[4].rawName, equals('Diana'));
      expect(d13_8[4].assignedRole, equals(RoleCategory.backingVocal));
      expect(d13_8[5].rawName, equals('Darling'));
      expect(d13_8[5].assignedRole, isNull); // unresolved

      // *13* (10:00am)
      final d13_10 = d13.service10am.entries;
      expect(d13_10[0].assignedInstrument, equals('Bajista'));
      expect(d13_10[1].assignedInstrument, equals('Pianista'));
      expect(d13_10[2].assignedRole, equals(RoleCategory.leadVocal));
      expect(d13_10[3].assignedRole, equals(RoleCategory.backingVocal));
      expect(d13_10[4].assignedRole, equals(RoleCategory.backingVocal));

      // *20* (8:00am) -> Emanuel takes Pianista, so Daniel avoids duplicate & picks Guitarrista
      final d20 = draft.sundays[2];
      final d20_8 = d20.service8am.entries;
      expect(d20_8[0].rawName, equals('Emanuel'));
      expect(d20_8[0].assignedInstrument, equals('Pianista'));
      expect(d20_8[1].rawName, equals('Daniel'));
      expect(d20_8[1].assignedInstrument, equals('Guitarrista'));
      expect(d20_8[2].rawName, equals('Deysi'));
      expect(d20_8[2].assignedRole, isNull);
      expect(d20_8[3].assignedRole, equals(RoleCategory.backingVocal));
      expect(d20_8[4].assignedRole, equals(RoleCategory.backingVocal));

      // *20* (10:00am) -> Julián appears twice: 1st needs instrument, 2nd is leadVocal
      final d20_10 = d20.service10am.entries;
      expect(d20_10[0].rawName, equals('Julián'));
      expect(d20_10[0].assignedRole, equals(RoleCategory.musician));
      expect(d20_10[0].needsAttention, isTrue);
      expect(d20_10[1].rawName, equals('Daniel'));
      expect(d20_10[1].assignedInstrument, equals('Pianista'));
      expect(d20_10[2].rawName, equals('Julián'));
      expect(d20_10[2].assignedRole, equals(RoleCategory.leadVocal));
      expect(d20_10[3].assignedRole, equals(RoleCategory.backingVocal));
      expect(d20_10[4].rawName, equals('Ingrid'));

      // Unresolved deduplication and smart close-match suggestions
      expect(draft.unresolvedByKey.keys, containsAll(<String>['ingrid', 'darling', 'deysi']));
      expect(draft.unresolvedByKey['ingrid']!.occurrencesCount, equals(2));
      expect(draft.unresolvedByKey['ingrid']!.closestMatch, isNull);
      expect(draft.unresolvedByKey['deysi']!.closestMatch?.server.name, equals('Daisy'));
      expect(draft.unresolvedByKey['darling']!.closestMatch?.server.name, equals('Darly'));
    });

    test('suggests matching month when pasted days are not Sundays in target month', () {
      final draft = parser.parse(
        rawText: sampleWhatsappText,
        targetYear: 2026,
        targetMonth: 10, // Oct 2026 Sundays are 4, 11, 18, 25
        existingServers: servers,
        settings: settings,
      );

      expect(draft.sundays.every((s) => !s.isValidSundayInMonth), isTrue);
      expect(draft.suggestedMonth, equals((year: 2026, month: 9)));
    });

    test('supports pastor-led and general fasting special modes', () {
      const text = '''
*15*
EN AMBOS ALABANZA A CARGO DEL PASTOR

*29*
(8:00am)
Equipo de Alabanza General
Yamileth
Yolima
''';
      final draft = parser.parse(
        rawText: text,
        targetYear: 2026,
        targetMonth: 11,
        existingServers: servers,
        settings: settings,
      );

      expect(draft.sundays[0].service8am.mode, equals(ServiceMode.pastorLed));
      expect(draft.sundays[0].service10am.mode, equals(ServiceMode.pastorLed));
      expect(draft.sundays[1].service8am.mode, equals(ServiceMode.generalFasting));
      expect(
        draft.sundays[1].service8am.entries.every(
          (e) => e.assignedRole == RoleCategory.backingVocal,
        ),
        isTrue,
      );
    });
  });
}

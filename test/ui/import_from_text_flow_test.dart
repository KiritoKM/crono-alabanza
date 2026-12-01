import 'package:crono_alabanza/app.dart';
import 'package:crono_alabanza/data/repositories/schedule_repository.dart';
import 'package:crono_alabanza/data/repositories/server_repository.dart';
import 'package:crono_alabanza/data/repositories/settings_repository.dart';
import 'package:crono_alabanza/data/services/local_storage_service.dart';
import 'package:crono_alabanza/data/services/sample_data_seeder.dart';
import 'package:crono_alabanza/domain/models/service_slot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const sampleText = '''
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
''';

  testWidgets('Import from text resolves new/linked servers and updates schedule', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final settingsRepo = SettingsRepository(storage);
    final serverRepo = ServerRepository(storage);
    final scheduleRepo = ScheduleRepository(storage);
    await settingsRepo.load();
    await serverRepo.replaceAll(SampleDataSeeder.buildSampleServers());
    await scheduleRepo.load();

    await tester.pumpWidget(
      CronoAlabanzaApp(
        storageService: storage,
        settingsRepository: settingsRepo,
        serverRepository: serverRepo,
        scheduleRepository: scheduleRepo,
        initialDate: DateTime(2026, 9, 1),
      ),
    );
    await tester.pumpAndSettle();

    // Open ImportFromTextPage
    await tester.tap(find.text('Importar'));
    await tester.pumpAndSettle();

    // Paste text and analyze
    await tester.enterText(find.byType(TextField), sampleText);
    await tester.scrollUntilVisible(
      find.text('Analizar y organizar'),
      200,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ).first,
    );
    await tester.tap(find.text('Analizar y organizar'));
    await tester.pumpAndSettle();

    // Verify unresolved names & smart link suggestions
    expect(find.text('Servidores nuevos o por confirmar'), findsOneWidget);

    final reviewScrollable = find.descendant(
      of: find.byKey(const ValueKey<String>('review_step_list')),
      matching: find.byType(Scrollable),
    );

    // Configure Ingrid as Voces de Apoyo (first card)
    final ingridVocesChip = find.text('Voces de Apoyo').first;
    await tester.ensureVisible(ingridVocesChip);
    await tester.tap(ingridVocesChip);
    await tester.pumpAndSettle();

    // Link Darling -> Darly
    await tester.scrollUntilVisible(
      find.text('Vincular con Darly'),
      200,
      scrollable: reviewScrollable,
    );
    expect(find.text('Vincular con Darly'), findsOneWidget);
    await tester.tap(find.text('Vincular con Darly'));
    await tester.pumpAndSettle();

    // Link Deysi -> Daisy
    await tester.scrollUntilVisible(
      find.text('Vincular con Daisy'),
      200,
      scrollable: reviewScrollable,
    );
    expect(find.text('Vincular con Daisy'), findsOneWidget);
    await tester.tap(find.text('Vincular con Daisy'));
    await tester.pumpAndSettle();

    // Apply import
    await tester.tap(find.text('Aplicar al cronograma'));
    await tester.pumpAndSettle();

    // Verify Ingrid was created in ServerRepository
    expect(
      serverRepo.servers.any((s) => s.name == 'Ingrid' && s.canBackingVocal),
      isTrue,
    );

    // Verify Sept 2026 schedule updated
    final sept = scheduleRepo.getOrCreateMonth(2026, 9);
    expect(sept.sundays[0].service8am.mode, equals(ServiceMode.youthMinistry));
    expect(sept.sundays[0].service10am.mode, equals(ServiceMode.youthMinistry));
    expect(sept.sundays[1].service8am.musicians.length, equals(2));
    expect(sept.sundays[1].service8am.backingVocalIds.length, equals(3));
    expect(sept.sundays[2].service8am.leadVocalIds, contains('srv_daisy'));
  });
}

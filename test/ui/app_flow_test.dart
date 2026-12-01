import 'package:crono_alabanza/app.dart';
import 'package:crono_alabanza/data/repositories/schedule_repository.dart';
import 'package:crono_alabanza/data/repositories/server_repository.dart';
import 'package:crono_alabanza/data/repositories/settings_repository.dart';
import 'package:crono_alabanza/data/services/local_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<CronoAlabanzaApp> buildTestApp() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService(prefs);
    final settingsRepo = SettingsRepository(storage);
    final serverRepo = ServerRepository(storage);
    final scheduleRepo = ScheduleRepository(storage);
    await settingsRepo.load();
    await serverRepo.load();
    await scheduleRepo.load();

    return CronoAlabanzaApp(
      storageService: storage,
      settingsRepository: settingsRepo,
      serverRepository: serverRepo,
      scheduleRepository: scheduleRepo,
      initialDate: DateTime(2026, 9, 1),
    );
  }

  testWidgets('Full app flow: tabs, sample data, Sunday editor, overload stats', (
    tester,
  ) async {
    final app = await buildTestApp();
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();

    // Verify initial Schedule screen (Septiembre 2026)
    expect(find.text('Cronograma'), findsWidgets);
    expect(find.text('Septiembre 2026'), findsOneWidget);

    // Load sample data from empty state
    await tester.tap(find.text('Cargar datos de ejemplo'));
    await tester.pumpAndSettle();

    // Sample data populates Emanuel, Daisy, etc. and all 4 Sundays
    expect(find.text('Domingo 06'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Domingo 27'), 200);
    expect(find.text('Domingo 27'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Domingo 06'), -200);
    expect(find.textContaining('Emanuel'), findsWidgets);
    expect(find.text('PDF'), findsOneWidget);
    expect(find.text('Importar'), findsOneWidget);

    // Open Domingo 06 8:00 AM editor
    final firstSlot = find.text('8:00 AM').first;
    await tester.ensureVisible(firstSlot);
    await tester.pumpAndSettle();
    await tester.tap(firstSlot);
    await tester.pumpAndSettle();
    expect(find.text('Modalidad del culto'), findsOneWidget);
    expect(find.text('Emanuel · Pianista'), findsOneWidget);

    // Return to main shell
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Switch to Servidores tab
    await tester.tap(find.text('Servidores').last);
    await tester.pumpAndSettle();
    expect(find.text('Nuevo servidor'), findsOneWidget);
    expect(find.text('Julián'), findsOneWidget);

    // Switch to Estadísticas tab
    await tester.tap(find.text('Estadísticas').last);
    await tester.pumpAndSettle();
    expect(find.text('Recomendaciones anti-sobrecarga'), findsOneWidget);
    expect(find.textContaining('culto'), findsWidgets);

    // Switch to Ajustes tab
    await tester.tap(find.text('Ajustes').last);
    await tester.pumpAndSettle();
    expect(find.text('Encabezado del PDF (NOTA:)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Reglas anti-sobrecarga'),
      200,
      scrollable: find.descendant(
        of: find.byType(Scaffold).last,
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Reglas anti-sobrecarga'), findsOneWidget);
  });
}

import 'package:crono_alabanza/data/services/local_storage_service.dart';
import 'package:crono_alabanza/domain/models/app_settings.dart';
import 'package:crono_alabanza/domain/models/monthly_schedule.dart';
import 'package:crono_alabanza/domain/models/service_slot.dart';
import 'package:crono_alabanza/domain/models/worship_server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Domain models JSON serialization', () {
    test('WorshipServer round-trip preserves multi-role fields', () {
      const server = WorshipServer(
        id: 's1',
        name: 'Diana',
        instruments: <String>['Guitarrista', 'Pianista'],
        canLeadVocal: false,
        canBackingVocal: true,
        isActive: true,
        maxServicesPerMonth: 5,
        notes: 'Prefiere 10 AM',
      );

      final decoded = WorshipServer.fromJson(server.toJson());
      expect(decoded, equals(server));
    });

    test('MonthlySchedule round-trip preserves all 5 ServiceModes', () {
      final schedule = MonthlySchedule(
        year: 2026,
        month: 11,
        sundays: <SundaySchedule>[
          SundaySchedule(
            date: DateTime(2026, 11, 1),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.regular,
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 's1', instrument: 'Pianista'),
              ],
              leadVocalIds: <String>['s2'],
              backingVocalIds: <String>['s3'],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.youthMinistry,
            ),
          ),
          SundaySchedule(
            date: DateTime(2026, 11, 8),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.pastorLed,
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.generalFasting,
              includeBackingVocalsInSpecial: true,
              backingVocalIds: <String>['s3'],
            ),
          ),
          SundaySchedule(
            date: DateTime(2026, 11, 15),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.customSpecial,
              customLabel: 'CULTO MISIONERO',
              includeBackingVocalsInSpecial: true,
              backingVocalIds: <String>['s3'],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.customSpecial,
              customLabel: 'SANTA CENA',
            ),
          ),
        ],
      );

      final decoded = MonthlySchedule.fromJson(schedule.toJson());
      expect(decoded, equals(schedule));
    });

    test('LocalStorageService backup export and parse round-trip', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      const settings = AppSettings(overloadServicesThreshold: 5);
      const servers = <WorshipServer>[
        WorshipServer(id: 's1', name: 'Emanuel', instruments: <String>['Pianista']),
      ];
      final schedules = <MonthlySchedule>[
        MonthlySchedule(
          year: 2026,
          month: 9,
          sundays: <SundaySchedule>[
            SundaySchedule(date: DateTime(2026, 9, 6)),
          ],
        ),
      ];

      final raw = storage.exportBackupPayload(
        settings: settings,
        servers: servers,
        schedules: schedules,
      );
      final parsed = storage.parseBackupPayload(raw);

      expect(parsed.settings, equals(settings));
      expect(parsed.servers, equals(servers));
      expect(parsed.schedules, equals(schedules));
      expect(
        () => storage.parseBackupPayload('not-json'),
        throwsFormatException,
      );
    });
  });
}

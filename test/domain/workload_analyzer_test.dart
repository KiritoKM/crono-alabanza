import 'package:crono_alabanza/domain/models/app_settings.dart';
import 'package:crono_alabanza/domain/models/monthly_schedule.dart';
import 'package:crono_alabanza/domain/models/server_role.dart';
import 'package:crono_alabanza/domain/models/service_slot.dart';
import 'package:crono_alabanza/domain/models/workload_stats.dart';
import 'package:crono_alabanza/domain/models/worship_server.dart';
import 'package:crono_alabanza/domain/use_cases/workload_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const analyzer = WorkloadAnalyzer();
  const settings = AppSettings(
    overloadServicesThreshold: 4,
    maxConsecutiveSundays: 2,
    historyMonthsWindow: 2,
  );

  const emanuel = WorshipServer(
    id: 'emanuel',
    name: 'Emanuel',
    instruments: <String>['Pianista'],
  );
  const daniel = WorshipServer(
    id: 'daniel',
    name: 'Daniel',
    instruments: <String>['Pianista'],
  );
  const danny = WorshipServer(
    id: 'danny',
    name: 'Danny',
    instruments: <String>['Baterista'],
  );
  const daisy = WorshipServer(
    id: 'daisy',
    name: 'Daisy',
    canLeadVocal: true,
  );
  const julian = WorshipServer(
    id: 'julian',
    name: 'Julián',
    canLeadVocal: true,
  );
  const diana = WorshipServer(
    id: 'diana',
    name: 'Diana',
    instruments: <String>['Guitarrista'],
    canBackingVocal: true,
  );
  const yolima = WorshipServer(
    id: 'yolima',
    name: 'Yolima',
    canBackingVocal: true,
  );

  final team = <WorshipServer>[
    emanuel,
    daniel,
    danny,
    daisy,
    julian,
    diana,
    yolima,
  ];

  group('WorkloadAnalyzer', () {
    test('counts 8AM + 10AM as 2 services and 1 Sunday, and deduplicates same-slot dual roles', () {
      final schedule = MonthlySchedule(
        year: 2026,
        month: 9,
        sundays: <SundaySchedule>[
          SundaySchedule(
            date: DateTime(2026, 9, 6),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'emanuel', instrument: 'Pianista'),
              ],
              leadVocalIds: <String>['daisy'],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'emanuel', instrument: 'Pianista'),
                MusicianAssignment(serverId: 'diana', instrument: 'Guitarrista'),
              ],
              backingVocalIds: <String>['diana'],
            ),
          ),
        ],
      );

      final result = analyzer.analyzeMonth(
        year: 2026,
        month: 9,
        servers: team,
        allSchedules: <MonthlySchedule>[schedule],
        settings: settings,
      );

      expect(result['emanuel']!.servicesThisMonth, equals(2));
      expect(result['emanuel']!.sundaysThisMonth, equals(1));

      // Diana served both Guitarrista and Backing Vocal in the SAME 10AM slot -> 1 service!
      expect(result['diana']!.servicesThisMonth, equals(1));
      expect(result['diana']!.sundaysThisMonth, equals(1));
      expect(result['diana']!.musicianServicesThisMonth, equals(1));
      expect(result['diana']!.backingVocalServicesThisMonth, equals(1));
    });

    test('detects consecutive Sunday streaks across month boundary', () {
      final nov = MonthlySchedule(
        year: 2026,
        month: 11,
        sundays: <SundaySchedule>[
          SundaySchedule(
            date: DateTime(2026, 11, 22),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'emanuel', instrument: 'Pianista'),
              ],
            ),
          ),
          SundaySchedule(
            date: DateTime(2026, 11, 29),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'emanuel', instrument: 'Pianista'),
              ],
            ),
          ),
        ],
      );

      final dec = MonthlySchedule(
        year: 2026,
        month: 12,
        sundays: <SundaySchedule>[
          SundaySchedule(
            date: DateTime(2026, 12, 6),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'emanuel', instrument: 'Pianista'),
              ],
            ),
          ),
        ],
      );

      final result = analyzer.analyzeMonth(
        year: 2026,
        month: 12,
        servers: team,
        allSchedules: <MonthlySchedule>[nov, dec],
        settings: settings,
      );

      expect(result['emanuel']!.maxConsecutiveSundaysInMonth, equals(3));
      expect(result['emanuel']!.level, equals(WorkloadLevel.overloaded));
    });

    test('recommends rested peer of the SAME instrument or vocal role', () {
      final oct = MonthlySchedule(
        year: 2026,
        month: 10,
        sundays: <SundaySchedule>[
          SundaySchedule(
            date: DateTime(2026, 10, 4),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'emanuel', instrument: 'Pianista'),
              ],
              leadVocalIds: <String>['daisy'],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'emanuel', instrument: 'Pianista'),
              ],
              leadVocalIds: <String>['daisy'],
            ),
          ),
          SundaySchedule(
            date: DateTime(2026, 10, 11),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'emanuel', instrument: 'Pianista'),
              ],
              leadVocalIds: <String>['daisy'],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'emanuel', instrument: 'Pianista'),
              ],
              leadVocalIds: <String>['daisy'],
            ),
          ),
        ],
      );

      final warning = analyzer.evaluateAssignmentWarning(
        server: emanuel,
        targetSunday: DateTime(2026, 10, 18),
        timeLabel: '8:00AM',
        role: RoleCategory.musician,
        instrument: 'Pianista',
        currentSundaySchedule: SundaySchedule(date: DateTime(2026, 10, 18)),
        servers: team,
        allSchedules: <MonthlySchedule>[oct],
        settings: settings,
      );

      expect(warning, isNotNull);
      expect(warning!.suggestedAlternatives.map((s) => s.id), contains('daniel'));
      expect(
        warning.suggestedAlternatives.map((s) => s.id),
        isNot(contains('danny')),
      );

      final alerts = analyzer.generateMonthlyAlerts(
        year: 2026,
        month: 10,
        servers: team,
        allSchedules: <MonthlySchedule>[oct],
        settings: settings,
      );

      expect(alerts.any((a) => a.overloadedServer.id == 'emanuel'), isTrue);
      expect(alerts.any((a) => a.overloadedServer.id == 'daisy'), isTrue);
      final daisyAlert = alerts.firstWhere(
        (a) => a.overloadedServer.id == 'daisy',
      );
      expect(
        daisyAlert.suggestedAlternatives.map((s) => s.id),
        contains('julian'),
      );
    });

    test('youthMinistry and pastorLed add zero load, while generalFasting counts backing vocals', () {
      final nov = MonthlySchedule(
        year: 2026,
        month: 11,
        sundays: <SundaySchedule>[
          SundaySchedule(
            date: DateTime(2026, 11, 15),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.pastorLed,
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'emanuel', instrument: 'Pianista'),
              ],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.youthMinistry,
            ),
          ),
          SundaySchedule(
            date: DateTime(2026, 11, 29),
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.generalFasting,
              includeBackingVocalsInSpecial: true,
              backingVocalIds: <String>['yolima'],
            ),
          ),
        ],
      );

      final result = analyzer.analyzeMonth(
        year: 2026,
        month: 11,
        servers: team,
        allSchedules: <MonthlySchedule>[nov],
        settings: settings,
      );

      expect(result['emanuel']!.servicesThisMonth, equals(0));
      expect(result['yolima']!.servicesThisMonth, equals(1));
    });

    test('suggestBalancedSlot builds a non-empty team preferring rested members', () {
      final slot = analyzer.suggestBalancedSlot(
        targetSunday: DateTime(2026, 9, 6),
        timeLabel: '8:00AM',
        currentSundaySchedule: SundaySchedule(date: DateTime(2026, 9, 6)),
        servers: team,
        allSchedules: const <MonthlySchedule>[],
        settings: settings,
      );

      expect(slot.musicians, isNotEmpty);
      expect(slot.leadVocalIds, isNotEmpty);
      expect(slot.backingVocalIds, isNotEmpty);
    });
  });
}

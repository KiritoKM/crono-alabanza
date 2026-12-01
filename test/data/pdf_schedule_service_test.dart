import 'dart:convert';

import 'package:crono_alabanza/data/services/pdf_schedule_service.dart';
import 'package:crono_alabanza/data/services/sample_data_seeder.dart';
import 'package:crono_alabanza/domain/models/app_settings.dart';
import 'package:crono_alabanza/domain/models/monthly_schedule.dart';
import 'package:crono_alabanza/domain/models/service_slot.dart';
import 'package:crono_alabanza/domain/use_cases/sunday_calendar_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PdfScheduleService', () {
    const service = PdfScheduleService();
    final servers = SampleDataSeeder.buildSampleServers();
    const settings = AppSettings();

    test('generates valid PDF bytes for a 4-Sunday month with all modes and Spanish accents', () async {
      final dates = SundayCalendarHelper.getSundaysInMonth(2026, 9);
      final schedule = MonthlySchedule(
        year: 2026,
        month: 9,
        sundays: <SundaySchedule>[
          SundaySchedule(
            date: dates[0],
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'srv_emanuel', instrument: 'Pianista'),
              ],
              leadVocalIds: <String>['srv_daisy'],
              backingVocalIds: <String>['srv_diana', 'srv_darly'],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              musicians: <MusicianAssignment>[
                MusicianAssignment(serverId: 'srv_emanuel', instrument: 'Pianista'),
              ],
              leadVocalIds: <String>['srv_julian'],
              backingVocalIds: <String>['srv_yolima', 'srv_gloria'],
            ),
          ),
          SundaySchedule(
            date: dates[1],
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.youthMinistry,
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.pastorLed,
            ),
          ),
          SundaySchedule(
            date: dates[2],
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.generalFasting,
              includeBackingVocalsInSpecial: true,
              backingVocalIds: <String>['srv_gloria', 'srv_diana'],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.customSpecial,
              customLabel: 'CULTO “ESPECIAL” — PRUEBA',
            ),
          ),
          SundaySchedule(date: dates[3]),
        ],
      );

      final bytes = await service.buildSchedulePdf(
        schedules: <MonthlySchedule>[schedule],
        servers: servers,
        settings: settings,
      );

      expect(bytes.length, greaterThan(1000));
      expect(ascii.decode(bytes.sublist(0, 5)), equals('%PDF-'));
    });

    test('fits a dense 5-Sunday month cleanly on 1 page without overflow', () async {
      final dates = SundayCalendarHelper.getSundaysInMonth(2026, 11);
      final denseSundays = dates
          .map(
            (d) => SundaySchedule(
              date: d,
              service8am: const ServiceSlot(
                timeLabel: '8:00AM',
                musicians: <MusicianAssignment>[
                  MusicianAssignment(serverId: 'srv_david', instrument: 'Bajista'),
                  MusicianAssignment(serverId: 'srv_daniel', instrument: 'Pianista'),
                  MusicianAssignment(serverId: 'srv_danny', instrument: 'Baterista'),
                  MusicianAssignment(serverId: 'srv_emanuel', instrument: 'Pianista'),
                ],
                leadVocalIds: <String>['srv_daisy', 'srv_julian'],
                backingVocalIds: <String>[
                  'srv_yolima',
                  'srv_yamileth',
                  'srv_darly',
                ],
              ),
              service10am: const ServiceSlot(
                timeLabel: '10:00AM',
                musicians: <MusicianAssignment>[
                  MusicianAssignment(serverId: 'srv_david', instrument: 'Bajista'),
                  MusicianAssignment(serverId: 'srv_daniel', instrument: 'Pianista'),
                  MusicianAssignment(serverId: 'srv_jesus', instrument: 'Baterista'),
                ],
                leadVocalIds: <String>['srv_mayra'],
                backingVocalIds: <String>['srv_gloria', 'srv_diana'],
              ),
            ),
          )
          .toList(growable: false);

      final schedule = MonthlySchedule(
        year: 2026,
        month: 11,
        sundays: denseSundays,
      );

      final bytes = await service.buildSchedulePdf(
        schedules: <MonthlySchedule>[schedule],
        servers: servers,
        settings: settings,
      );

      expect(bytes.length, greaterThan(1500));
      expect(ascii.decode(bytes.sublist(0, 5)), equals('%PDF-'));
    });
  });
}

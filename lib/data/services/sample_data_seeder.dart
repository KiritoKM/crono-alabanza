import '../../domain/models/monthly_schedule.dart';
import '../../domain/models/service_slot.dart';
import '../../domain/models/worship_server.dart';
import '../../domain/use_cases/sunday_calendar_helper.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/server_repository.dart';

/// Optional seeder triggered only when the user explicitly requests sample data.
class SampleDataSeeder {
  const SampleDataSeeder._();

  static List<WorshipServer> buildSampleServers() {
    return const <WorshipServer>[
      WorshipServer(
        id: 'srv_emanuel',
        name: 'Emanuel',
        instruments: <String>['Pianista'],
      ),
      WorshipServer(
        id: 'srv_daniel',
        name: 'Daniel',
        instruments: <String>['Pianista', 'Guitarrista'],
      ),
      WorshipServer(
        id: 'srv_david',
        name: 'David',
        instruments: <String>['Bajista'],
        canLeadVocal: true,
        canBackingVocal: true,
      ),
      WorshipServer(
        id: 'srv_danny',
        name: 'Danny',
        instruments: <String>['Baterista'],
      ),
      WorshipServer(
        id: 'srv_jesus',
        name: 'Jesús',
        instruments: <String>['Baterista'],
      ),
      WorshipServer(
        id: 'srv_diana',
        name: 'Diana',
        instruments: <String>['Guitarrista'],
        canBackingVocal: true,
      ),
      WorshipServer(
        id: 'srv_daisy',
        name: 'Daisy',
        canLeadVocal: true,
      ),
      WorshipServer(
        id: 'srv_julian',
        name: 'Julián',
        canLeadVocal: true,
      ),
      WorshipServer(
        id: 'srv_mayra',
        name: 'Mayra',
        canLeadVocal: true,
        canBackingVocal: true,
      ),
      WorshipServer(
        id: 'srv_yolima',
        name: 'Yolima',
        canBackingVocal: true,
      ),
      WorshipServer(
        id: 'srv_darly',
        name: 'Darly',
        canBackingVocal: true,
      ),
      WorshipServer(
        id: 'srv_gloria',
        name: 'Gloria',
        canBackingVocal: true,
      ),
      WorshipServer(
        id: 'srv_yamileth',
        name: 'Yamileth',
        canBackingVocal: true,
      ),
    ];
  }

  static Future<void> seed({
    required ServerRepository serverRepository,
    required ScheduleRepository scheduleRepository,
    required int targetYear,
    required int targetMonth,
  }) async {
    final servers = buildSampleServers();
    await serverRepository.replaceAll(servers);

    final dates = SundayCalendarHelper.getSundaysInMonth(
      targetYear,
      targetMonth,
    );
    final sundays = <SundaySchedule>[];

    for (var i = 0; i < dates.length; i++) {
      final date = dates[i];
      if (i == 0) {
        sundays.add(
          SundaySchedule(
            date: date,
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.regular,
              musicians: <MusicianAssignment>[
                MusicianAssignment(
                  serverId: 'srv_emanuel',
                  instrument: 'Pianista',
                ),
                MusicianAssignment(
                  serverId: 'srv_danny',
                  instrument: 'Baterista',
                ),
              ],
              leadVocalIds: <String>['srv_daisy'],
              backingVocalIds: <String>['srv_diana', 'srv_darly'],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.regular,
              musicians: <MusicianAssignment>[
                MusicianAssignment(
                  serverId: 'srv_emanuel',
                  instrument: 'Pianista',
                ),
                MusicianAssignment(
                  serverId: 'srv_danny',
                  instrument: 'Baterista',
                ),
              ],
              leadVocalIds: <String>['srv_julian'],
              backingVocalIds: <String>['srv_yolima', 'srv_gloria'],
            ),
          ),
        );
      } else if (i == 1) {
        sundays.add(
          SundaySchedule(
            date: date,
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.regular,
              musicians: <MusicianAssignment>[
                MusicianAssignment(
                  serverId: 'srv_david',
                  instrument: 'Bajista',
                ),
                MusicianAssignment(
                  serverId: 'srv_daniel',
                  instrument: 'Pianista',
                ),
              ],
              leadVocalIds: <String>['srv_mayra'],
              backingVocalIds: <String>['srv_yamileth', 'srv_yolima'],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.regular,
              musicians: <MusicianAssignment>[
                MusicianAssignment(
                  serverId: 'srv_david',
                  instrument: 'Bajista',
                ),
                MusicianAssignment(
                  serverId: 'srv_daniel',
                  instrument: 'Pianista',
                ),
              ],
              leadVocalIds: <String>['srv_mayra'],
              backingVocalIds: <String>['srv_darly', 'srv_diana'],
            ),
          ),
        );
      } else if (i == 2) {
        sundays.add(
          SundaySchedule(
            date: date,
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.youthMinistry,
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.youthMinistry,
            ),
          ),
        );
      } else if (i == 3 && dates.length == 5) {
        sundays.add(
          SundaySchedule(
            date: date,
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.pastorLed,
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.pastorLed,
            ),
          ),
        );
      } else {
        sundays.add(
          SundaySchedule(
            date: date,
            service8am: const ServiceSlot(
              timeLabel: '8:00AM',
              mode: ServiceMode.generalFasting,
              includeBackingVocalsInSpecial: true,
              backingVocalIds: <String>['srv_gloria', 'srv_diana'],
            ),
            service10am: const ServiceSlot(
              timeLabel: '10:00AM',
              mode: ServiceMode.generalFasting,
              includeBackingVocalsInSpecial: true,
              backingVocalIds: <String>['srv_yamileth', 'srv_yolima'],
            ),
          ),
        );
      }
    }

    await scheduleRepository.saveMonth(
      MonthlySchedule(
        year: targetYear,
        month: targetMonth,
        sundays: sundays,
      ),
    );
  }
}

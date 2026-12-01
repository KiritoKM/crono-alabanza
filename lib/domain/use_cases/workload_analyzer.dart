import '../models/app_settings.dart';
import '../models/monthly_schedule.dart';
import '../models/server_role.dart';
import '../models/service_slot.dart';
import '../models/workload_stats.dart';
import '../models/worship_server.dart';
import 'sunday_calendar_helper.dart';

/// Stateless domain analyzer for workload metrics, consecutive-Sunday detection,
/// and role/instrument-aware anti-overload recommendations.
class WorkloadAnalyzer {
  const WorkloadAnalyzer();

  Map<String, ServerWorkloadSummary> analyzeMonth({
    required int year,
    required int month,
    required List<WorshipServer> servers,
    required List<MonthlySchedule> allSchedules,
    required AppSettings settings,
  }) {
    final windowMonths = SundayCalendarHelper.getRecentWindowMonths(
      year,
      month,
      settings.historyMonthsWindow,
    );
    final windowKeys = <String>{
      for (final m in windowMonths)
        SundayCalendarHelper.monthKey(m.year, m.month),
    };
    final targetMonthKey = SundayCalendarHelper.monthKey(year, month);

    final schedulesByKey = <String, MonthlySchedule>{
      for (final s in allSchedules) s.monthKey: s,
    };

    // Distinct service keys per server: 'YYYY-MM-DD|8:00AM'
    final monthSlotKeys = <String, Set<String>>{};
    final recentSlotKeys = <String, Set<String>>{};
    final monthSundayKeys = <String, Set<String>>{};
    final recentSundayKeys = <String, Set<String>>{};
    final monthDistinctDates = <String, Set<DateTime>>{};
    final recentDistinctDates = <String, Set<DateTime>>{};

    final musicianCountMonth = <String, int>{};
    final leadCountMonth = <String, int>{};
    final backingCountMonth = <String, int>{};
    final instrumentMonth = <String, Map<String, int>>{};
    final instrumentRecent = <String, Map<String, int>>{};
    final monthRecords = <String, List<ServerAssignmentRecord>>{};
    final recentRecords = <String, List<ServerAssignmentRecord>>{};

    void recordRole({
      required String serverId,
      required DateTime date,
      required String timeLabel,
      required RoleCategory role,
      required bool isTargetMonth,
      String? instrument,
    }) {
      final dateKey =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final slotKey = '$dateKey|$timeLabel';
      final normalizedDate = DateTime(date.year, date.month, date.day);

      recentSlotKeys.putIfAbsent(serverId, () => <String>{}).add(slotKey);
      recentSundayKeys.putIfAbsent(serverId, () => <String>{}).add(dateKey);
      recentDistinctDates
          .putIfAbsent(serverId, () => <DateTime>{})
          .add(normalizedDate);

      final record = ServerAssignmentRecord(
        date: normalizedDate,
        timeLabel: timeLabel,
        role: role,
        instrument: instrument,
      );
      recentRecords.putIfAbsent(serverId, () => <ServerAssignmentRecord>[]).add(
        record,
      );

      if (role == RoleCategory.musician &&
          instrument != null &&
          instrument.isNotEmpty) {
        final map = instrumentRecent.putIfAbsent(
          serverId,
          () => <String, int>{},
        );
        map[instrument] = (map[instrument] ?? 0) + 1;
      }

      if (isTargetMonth) {
        monthSlotKeys.putIfAbsent(serverId, () => <String>{}).add(slotKey);
        monthSundayKeys.putIfAbsent(serverId, () => <String>{}).add(dateKey);
        monthDistinctDates
            .putIfAbsent(serverId, () => <DateTime>{})
            .add(normalizedDate);
        monthRecords
            .putIfAbsent(serverId, () => <ServerAssignmentRecord>[])
            .add(record);

        switch (role) {
          case RoleCategory.musician:
            musicianCountMonth[serverId] =
                (musicianCountMonth[serverId] ?? 0) + 1;
            if (instrument != null && instrument.isNotEmpty) {
              final map = instrumentMonth.putIfAbsent(
                serverId,
                () => <String, int>{},
              );
              map[instrument] = (map[instrument] ?? 0) + 1;
            }
          case RoleCategory.leadVocal:
            leadCountMonth[serverId] = (leadCountMonth[serverId] ?? 0) + 1;
          case RoleCategory.backingVocal:
            backingCountMonth[serverId] =
                (backingCountMonth[serverId] ?? 0) + 1;
        }
      }
    }

    for (final key in windowKeys) {
      final schedule = schedulesByKey[key];
      if (schedule == null) continue;
      final isTarget = key == targetMonthKey;

      for (final sunday in schedule.sundays) {
        for (final slot in <ServiceSlot>[
          sunday.service8am,
          sunday.service10am,
        ]) {
          if (slot.showsMusiciansAndLead) {
            for (final m in slot.musicians) {
              if (m.serverId.isEmpty) continue;
              recordRole(
                serverId: m.serverId,
                date: sunday.date,
                timeLabel: slot.timeLabel,
                role: RoleCategory.musician,
                instrument: m.instrument,
                isTargetMonth: isTarget,
              );
            }
            for (final id in slot.leadVocalIds) {
              if (id.isEmpty) continue;
              recordRole(
                serverId: id,
                date: sunday.date,
                timeLabel: slot.timeLabel,
                role: RoleCategory.leadVocal,
                isTargetMonth: isTarget,
              );
            }
          }
          if (slot.showsBackingVocals) {
            for (final id in slot.backingVocalIds) {
              if (id.isEmpty) continue;
              recordRole(
                serverId: id,
                date: sunday.date,
                timeLabel: slot.timeLabel,
                role: RoleCategory.backingVocal,
                isTargetMonth: isTarget,
              );
            }
          }
        }
      }
    }

    final targetSundays = SundayCalendarHelper.getSundaysInMonth(year, month);
    final referenceSunday = targetSundays.isNotEmpty
        ? targetSundays.last
        : DateTime(year, month, 1);

    final result = <String, ServerWorkloadSummary>{};
    for (final server in servers) {
      final servicesMonth = monthSlotKeys[server.id]?.length ?? 0;
      final sundaysMonth = monthSundayKeys[server.id]?.length ?? 0;
      final servicesRecent = recentSlotKeys[server.id]?.length ?? 0;
      final sundaysRecent = recentSundayKeys[server.id]?.length ?? 0;

      final sortedDates =
          (recentDistinctDates[server.id] ?? const <DateTime>{}).toList()
            ..sort();

      // Calculate streaks across the recent window, tracking max streak that
      // touches the target month.
      var maxStreakInMonth = 0;
      var currentRun = 0;
      var runTouchesTargetMonth = false;
      DateTime? prevDate;

      for (final d in sortedDates) {
        final isConsecutive =
            prevDate != null &&
            SundayCalendarHelper.daysBetweenUtc(prevDate, d) == 7;
        if (isConsecutive) {
          currentRun += 1;
        } else {
          currentRun = 1;
          runTouchesTargetMonth = false;
        }
        if (d.year == year && d.month == month) {
          runTouchesTargetMonth = true;
        }
        if (runTouchesTargetMonth && currentRun > maxStreakInMonth) {
          maxStreakInMonth = currentRun;
        }
        prevDate = d;
      }

      int? weeksSinceLast;
      if (sortedDates.isNotEmpty) {
        final lastDate = sortedDates.last;
        final diffDays = SundayCalendarHelper.daysBetweenUtc(
          lastDate,
          referenceSunday,
        );
        weeksSinceLast = diffDays <= 0 ? 0 : (diffDays / 7).floor();
      }

      final limit =
          server.maxServicesPerMonth ?? settings.overloadServicesThreshold;

      final WorkloadLevel level;
      if (servicesMonth >= limit ||
          maxStreakInMonth > settings.maxConsecutiveSundays) {
        level = WorkloadLevel.overloaded;
      } else if ((limit >= 2 && servicesMonth == limit - 1) ||
          maxStreakInMonth == settings.maxConsecutiveSundays) {
        level = WorkloadLevel.moderate;
      } else {
        level = WorkloadLevel.fresh;
      }

      final mRecords = List<ServerAssignmentRecord>.unmodifiable(
        (monthRecords[server.id] ?? <ServerAssignmentRecord>[])
          ..sort((a, b) => a.date.compareTo(b.date)),
      );
      final rRecords = List<ServerAssignmentRecord>.unmodifiable(
        (recentRecords[server.id] ?? <ServerAssignmentRecord>[])
          ..sort((a, b) => a.date.compareTo(b.date)),
      );

      result[server.id] = ServerWorkloadSummary(
        server: server,
        servicesThisMonth: servicesMonth,
        sundaysThisMonth: sundaysMonth,
        recentServicesTotal: servicesRecent,
        recentSundaysTotal: sundaysRecent,
        musicianServicesThisMonth: musicianCountMonth[server.id] ?? 0,
        leadVocalServicesThisMonth: leadCountMonth[server.id] ?? 0,
        backingVocalServicesThisMonth: backingCountMonth[server.id] ?? 0,
        instrumentCountsThisMonth: Map<String, int>.unmodifiable(
          instrumentMonth[server.id] ?? const <String, int>{},
        ),
        instrumentCountsRecent: Map<String, int>.unmodifiable(
          instrumentRecent[server.id] ?? const <String, int>{},
        ),
        maxConsecutiveSundaysInMonth: maxStreakInMonth,
        currentStreakUpToLastServed: currentRun,
        weeksSinceLastServed: weeksSinceLast,
        level: level,
        effectiveMonthlyLimit: limit,
        monthRecords: mRecords,
        recentRecords: rRecords,
      );
    }

    return result;
  }

  /// Computes how many consecutive Sundays [serverId] would serve if placed on [targetSunday].
  int computeProjectedStreak({
    required String serverId,
    required DateTime targetSunday,
    required List<MonthlySchedule> allSchedules,
  }) {
    final normalizedTarget = DateTime(
      targetSunday.year,
      targetSunday.month,
      targetSunday.day,
    );
    final servedDates = <DateTime>{normalizedTarget};

    for (final schedule in allSchedules) {
      for (final sunday in schedule.sundays) {
        final in8 = sunday.service8am.distinctAssignedServerIds.contains(
          serverId,
        );
        final in10 = sunday.service10am.distinctAssignedServerIds.contains(
          serverId,
        );
        if (in8 || in10) {
          servedDates.add(
            DateTime(sunday.date.year, sunday.date.month, sunday.date.day),
          );
        }
      }
    }

    var streak = 1;
    var cursor = normalizedTarget;
    while (true) {
      final prev = DateTime(cursor.year, cursor.month, cursor.day - 7);
      if (servedDates.contains(prev)) {
        streak += 1;
        cursor = prev;
      } else {
        break;
      }
    }
    cursor = normalizedTarget;
    while (true) {
      final next = DateTime(cursor.year, cursor.month, cursor.day + 7);
      if (servedDates.contains(next)) {
        streak += 1;
        cursor = next;
      } else {
        break;
      }
    }
    return streak;
  }

  /// Ranks active servers for a specific slot/role/instrument from most rested to most loaded.
  List<CandidateRecommendation> rankCandidatesForSlot({
    required DateTime targetSunday,
    required String timeLabel,
    required RoleCategory role,
    String? instrument,
    required SundaySchedule currentSundaySchedule,
    required List<WorshipServer> servers,
    required List<MonthlySchedule> allSchedules,
    required AppSettings settings,
    bool includeNonSpecialists = false,
  }) {
    final summaries = analyzeMonth(
      year: targetSunday.year,
      month: targetSunday.month,
      servers: servers,
      allSchedules: allSchedules,
      settings: settings,
    );

    final targetSlot = timeLabel == '8:00AM'
        ? currentSundaySchedule.service8am
        : currentSundaySchedule.service10am;
    final otherSlot = timeLabel == '8:00AM'
        ? currentSundaySchedule.service10am
        : currentSundaySchedule.service8am;

    final otherSlotIds = otherSlot.distinctAssignedServerIds;
    final thisSlotIds = targetSlot.distinctAssignedServerIds;

    final normalizedTarget = DateTime(
      targetSunday.year,
      targetSunday.month,
      targetSunday.day,
    );

    final candidates = <CandidateRecommendation>[];
    for (final server in servers) {
      if (!server.isActive) continue;
      final isSpecialist = server.canServeAs(role, instrument: instrument);
      if (!includeNonSpecialists && !isSpecialist) continue;

      final summary = summaries[server.id]!;
      final projectedStreak = computeProjectedStreak(
        serverId: server.id,
        targetSunday: normalizedTarget,
        allSchedules: allSchedules,
      );

      // Weeks rested strictly prior to targetSunday
      var weeksRested = 6;
      final priorDates = summary.recentRecords
          .map((r) => r.date)
          .where(
            (d) =>
                SundayCalendarHelper.daysBetweenUtc(d, normalizedTarget) > 0,
          )
          .toList()
        ..sort();
      if (priorDates.isNotEmpty) {
        final days = SundayCalendarHelper.daysBetweenUtc(
          priorDates.last,
          normalizedTarget,
        );
        weeksRested = (days / 7).floor();
      }

      final roleSpecificRecent = switch (role) {
        RoleCategory.musician when instrument != null =>
          summary.instrumentCountsRecent[instrument] ?? 0,
        RoleCategory.musician => summary.musicianServicesThisMonth,
        RoleCategory.leadVocal => summary.leadVocalServicesThisMonth,
        RoleCategory.backingVocal => summary.backingVocalServicesThisMonth,
      };

      final score =
          (summary.servicesThisMonth * 3.0) +
          (summary.recentServicesTotal * 1.1) +
          (roleSpecificRecent * 1.5) +
          (projectedStreak > settings.maxConsecutiveSundays
              ? 10.0
              : projectedStreak * 2.5) -
          (weeksRested.clamp(0, 6) * 0.9) +
          (isSpecialist ? 0.0 : 12.0);

      final projectedLevel =
          (summary.servicesThisMonth >= summary.effectiveMonthlyLimit ||
              projectedStreak > settings.maxConsecutiveSundays)
          ? WorkloadLevel.overloaded
          : ((summary.effectiveMonthlyLimit >= 2 &&
                    summary.servicesThisMonth ==
                        summary.effectiveMonthlyLimit - 1) ||
                projectedStreak == settings.maxConsecutiveSundays)
          ? WorkloadLevel.moderate
          : WorkloadLevel.fresh;

      final String reasonTag;
      if (!isSpecialist) {
        reasonTag = 'Otro rol';
      } else if (summary.servicesThisMonth >= summary.effectiveMonthlyLimit) {
        reasonTag = 'Sobrecargado (${summary.servicesThisMonth} cultos)';
      } else if (projectedStreak > settings.maxConsecutiveSundays) {
        reasonTag = '$projectedStreak domingos seguidos';
      } else if (summary.servicesThisMonth == 0 &&
          summary.recentServicesTotal <= 1) {
        reasonTag = 'Muy descansado';
      } else if (projectedLevel == WorkloadLevel.fresh) {
        reasonTag = 'Recomendado';
      } else {
        reasonTag = 'Carga moderada';
      }

      candidates.add(
        CandidateRecommendation(
          server: server,
          summary: summary,
          priorityScore: score,
          projectedConsecutiveSundays: projectedStreak,
          alreadyInOtherSlotSameDay: otherSlotIds.contains(server.id),
          alreadyInThisSlotDifferentRole: thisSlotIds.contains(server.id),
          projectedLevel: projectedLevel,
          reasonTag: reasonTag,
        ),
      );
    }

    candidates.sort((a, b) {
      final scoreCmp = a.priorityScore.compareTo(b.priorityScore);
      if (scoreCmp != 0) return scoreCmp;
      final monthCmp = a.summary.servicesThisMonth.compareTo(
        b.summary.servicesThisMonth,
      );
      if (monthCmp != 0) return monthCmp;
      final recentCmp = a.summary.recentServicesTotal.compareTo(
        b.summary.recentServicesTotal,
      );
      if (recentCmp != 0) return recentCmp;
      return a.server.name.compareTo(b.server.name);
    });

    return List<CandidateRecommendation>.unmodifiable(candidates);
  }

  /// Evaluates if assigning/keeping [server] in this slot triggers an overload warning,
  /// and suggests rested peers of the exact same instrument or vocal role.
  OverloadRecommendationAlert? evaluateAssignmentWarning({
    required WorshipServer server,
    required DateTime targetSunday,
    required String timeLabel,
    required RoleCategory role,
    String? instrument,
    required SundaySchedule currentSundaySchedule,
    required List<WorshipServer> servers,
    required List<MonthlySchedule> allSchedules,
    required AppSettings settings,
  }) {
    final summaries = analyzeMonth(
      year: targetSunday.year,
      month: targetSunday.month,
      servers: servers,
      allSchedules: allSchedules,
      settings: settings,
    );
    final summary = summaries[server.id];
    if (summary == null) return null;

    final projectedStreak = computeProjectedStreak(
      serverId: server.id,
      targetSunday: targetSunday,
      allSchedules: allSchedules,
    );

    final peers = servers
        .where(
          (s) =>
              s.isActive &&
              s.id != server.id &&
              s.canServeAs(role, instrument: instrument),
        )
        .toList();

    var peerAverage = 0.0;
    if (peers.isNotEmpty) {
      final totalPeerServices = peers.fold<int>(
        0,
        (sum, p) => sum + (summaries[p.id]?.servicesThisMonth ?? 0),
      );
      peerAverage = totalPeerServices / peers.length;
    }

    final hitsLimit = summary.servicesThisMonth >= summary.effectiveMonthlyLimit;
    final hitsStreak = projectedStreak > settings.maxConsecutiveSundays;
    final farAbovePeers =
        peers.isNotEmpty && summary.servicesThisMonth >= (peerAverage + 2.0);

    if (!hitsLimit && !hitsStreak && !farAbovePeers) {
      return null;
    }

    final targetSlot = timeLabel == '8:00AM'
        ? currentSundaySchedule.service8am
        : currentSundaySchedule.service10am;
    final alreadyInSlot = targetSlot.distinctAssignedServerIds;

    final rankedPeers = rankCandidatesForSlot(
      targetSunday: targetSunday,
      timeLabel: timeLabel,
      role: role,
      instrument: instrument,
      currentSundaySchedule: currentSundaySchedule,
      servers: servers,
      allSchedules: allSchedules,
      settings: settings,
    ).where((c) {
      return c.server.id != server.id &&
          !alreadyInSlot.contains(c.server.id) &&
          c.summary.servicesThisMonth < summary.servicesThisMonth;
    }).take(2).toList();

    final roleDisplay = (role == RoleCategory.musician && instrument != null)
        ? instrument
        : role.singularLabel;

    final reasonParts = <String>[
      '${summary.servicesThisMonth} ${summary.servicesThisMonth == 1 ? 'culto' : 'cultos'} este mes',
      if (hitsStreak) '$projectedStreak domingos seguidos',
    ];

    final String message;
    if (rankedPeers.isNotEmpty) {
      final suggestionsText = rankedPeers
          .map(
            (c) =>
                '${c.server.name} (${c.summary.servicesThisMonth} ${c.summary.servicesThisMonth == 1 ? 'culto' : 'cultos'})',
          )
          .join(' o ');
      message =
          '${server.name} ya lleva ${reasonParts.join(' y ')} como $roleDisplay. Deberías colocar a $suggestionsText en su lugar.';
    } else {
      message =
          '${server.name} lleva ${reasonParts.join(' y ')} como $roleDisplay (sobrecarga detectada).';
    }

    return OverloadRecommendationAlert(
      overloadedServer: server,
      roleLabel: roleDisplay,
      message: message,
      suggestedAlternatives:
          rankedPeers.map((c) => c.server).toList(growable: false),
      isStreakAlert: hitsStreak,
    );
  }

  /// Generates prioritized monthly overload alerts grouped by instrument / vocal role.
  List<OverloadRecommendationAlert> generateMonthlyAlerts({
    required int year,
    required int month,
    required List<WorshipServer> servers,
    required List<MonthlySchedule> allSchedules,
    required AppSettings settings,
  }) {
    final summaries = analyzeMonth(
      year: year,
      month: month,
      servers: servers,
      allSchedules: allSchedules,
      settings: settings,
    );

    final alerts = <OverloadRecommendationAlert>[];
    final seenKeys = <String>{};

    for (final server in servers) {
      if (!server.isActive) continue;
      final summary = summaries[server.id];
      if (summary == null || summary.servicesThisMonth == 0) continue;

      final isOverloaded = summary.level == WorkloadLevel.overloaded;
      if (!isOverloaded) continue;

      // Determine primary overloaded role/instrument for actionable peer comparison
      final candidates = <({RoleCategory role, String? instrument, String label})>[
        for (final entry in summary.instrumentCountsThisMonth.entries)
          (
            role: RoleCategory.musician,
            instrument: entry.key,
            label: entry.key,
          ),
        if (summary.leadVocalServicesThisMonth > 0)
          (
            role: RoleCategory.leadVocal,
            instrument: null,
            label: 'Voz Principal',
          ),
        if (summary.backingVocalServicesThisMonth > 0)
          (
            role: RoleCategory.backingVocal,
            instrument: null,
            label: 'Voces de Apoyo',
          ),
      ];

      if (candidates.isEmpty) continue;

      for (final item in candidates) {
        final dedupeKey = '${server.id}|${item.label}';
        if (!seenKeys.add(dedupeKey)) continue;

        final restedPeers = servers.where((p) {
          if (!p.isActive || p.id == server.id) return false;
          if (!p.canServeAs(item.role, instrument: item.instrument)) {
            return false;
          }
          final pSummary = summaries[p.id];
          return pSummary != null &&
              pSummary.servicesThisMonth < summary.servicesThisMonth;
        }).toList()
          ..sort((a, b) {
            final sa = summaries[a.id]!;
            final sb = summaries[b.id]!;
            final mCmp = sa.servicesThisMonth.compareTo(sb.servicesThisMonth);
            if (mCmp != 0) return mCmp;
            return sa.recentServicesTotal.compareTo(sb.recentServicesTotal);
          });

        final topPeers = restedPeers.take(2).toList(growable: false);
        final isStreak =
            summary.maxConsecutiveSundaysInMonth >
            settings.maxConsecutiveSundays;

        final details = <String>[
          '${summary.servicesThisMonth} cultos (${summary.sundaysThisMonth} ${summary.sundaysThisMonth == 1 ? 'domingo' : 'domingos'})',
          if (isStreak)
            '${summary.maxConsecutiveSundaysInMonth} domingos seguidos',
        ];

        final String message;
        if (topPeers.isNotEmpty) {
          final peersText = topPeers
              .map(
                (p) =>
                    '${p.name} (${summaries[p.id]!.servicesThisMonth} cultos)',
              )
              .join(' o ');
          message =
              '${server.name} acumula ${details.join(' y ')} en ${item.label}. Deberías colocar a $peersText para equilibrar el equipo.';
        } else {
          message =
              '${server.name} acumula ${details.join(' y ')} en ${item.label}.';
        }

        alerts.add(
          OverloadRecommendationAlert(
            overloadedServer: server,
            roleLabel: item.label,
            message: message,
            suggestedAlternatives: topPeers,
            isStreakAlert: isStreak,
          ),
        );
      }
    }

    return List<OverloadRecommendationAlert>.unmodifiable(alerts);
  }

  /// Auto-suggests a balanced regular team for [timeLabel] on [targetSunday].
  ServiceSlot suggestBalancedSlot({
    required DateTime targetSunday,
    required String timeLabel,
    required SundaySchedule currentSundaySchedule,
    required List<WorshipServer> servers,
    required List<MonthlySchedule> allSchedules,
    required AppSettings settings,
  }) {
    final activeServers = servers.where((s) => s.isActive).toList();
    final musicians = <MusicianAssignment>[];
    final usedServerIds = <String>{};

    // Pick 1 rested musician per distinct instrument present in the active roster (up to 3).
    final availableInstruments = <String>[
      for (final inst in settings.availableInstruments)
        if (activeServers.any((s) => s.instruments.contains(inst))) inst,
    ];

    for (final inst in availableInstruments) {
      if (musicians.length >= 3) break;
      final ranked = rankCandidatesForSlot(
        targetSunday: targetSunday,
        timeLabel: timeLabel,
        role: RoleCategory.musician,
        instrument: inst,
        currentSundaySchedule: currentSundaySchedule,
        servers: activeServers,
        allSchedules: allSchedules,
        settings: settings,
      );
      final chosen = ranked.where((c) => !usedServerIds.contains(c.server.id));
      if (chosen.isNotEmpty) {
        final pick = chosen.first.server;
        musicians.add(MusicianAssignment(serverId: pick.id, instrument: inst));
        usedServerIds.add(pick.id);
      }
    }

    // Pick 1 rested Lead Vocalist.
    final leadIds = <String>[];
    final rankedLeads = rankCandidatesForSlot(
      targetSunday: targetSunday,
      timeLabel: timeLabel,
      role: RoleCategory.leadVocal,
      currentSundaySchedule: currentSundaySchedule,
      servers: activeServers,
      allSchedules: allSchedules,
      settings: settings,
    );
    final preferredLead = rankedLeads.where(
      (c) => !usedServerIds.contains(c.server.id),
    );
    if (preferredLead.isNotEmpty) {
      final pick = preferredLead.first.server;
      leadIds.add(pick.id);
      usedServerIds.add(pick.id);
    } else if (rankedLeads.isNotEmpty) {
      final pick = rankedLeads.first.server;
      leadIds.add(pick.id);
      usedServerIds.add(pick.id);
    }

    // Pick up to 2 rested Backing Vocalists.
    final backingIds = <String>[];
    final rankedBacking = rankCandidatesForSlot(
      targetSunday: targetSunday,
      timeLabel: timeLabel,
      role: RoleCategory.backingVocal,
      currentSundaySchedule: currentSundaySchedule,
      servers: activeServers,
      allSchedules: allSchedules,
      settings: settings,
    );
    for (final c in rankedBacking) {
      if (backingIds.length >= 2) break;
      if (!usedServerIds.contains(c.server.id)) {
        backingIds.add(c.server.id);
        usedServerIds.add(c.server.id);
      }
    }

    return ServiceSlot(
      timeLabel: timeLabel,
      mode: ServiceMode.regular,
      musicians: List<MusicianAssignment>.unmodifiable(musicians),
      leadVocalIds: List<String>.unmodifiable(leadIds),
      backingVocalIds: List<String>.unmodifiable(backingIds),
    );
  }
}

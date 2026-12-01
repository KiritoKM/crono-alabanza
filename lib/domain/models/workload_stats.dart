import 'package:flutter/foundation.dart';

import 'server_role.dart';
import 'worship_server.dart';

enum WorkloadLevel {
  fresh,
  moderate,
  overloaded;

  String get label => switch (this) {
    WorkloadLevel.fresh => 'Descansado',
    WorkloadLevel.moderate => 'Moderado',
    WorkloadLevel.overloaded => 'Sobrecargado',
  };
}

@immutable
class ServerAssignmentRecord {
  const ServerAssignmentRecord({
    required this.date,
    required this.timeLabel,
    required this.role,
    this.instrument,
  });

  final DateTime date;
  final String timeLabel;
  final RoleCategory role;
  final String? instrument;
}

@immutable
class ServerWorkloadSummary {
  const ServerWorkloadSummary({
    required this.server,
    required this.servicesThisMonth,
    required this.sundaysThisMonth,
    required this.recentServicesTotal,
    required this.recentSundaysTotal,
    required this.musicianServicesThisMonth,
    required this.leadVocalServicesThisMonth,
    required this.backingVocalServicesThisMonth,
    required this.instrumentCountsThisMonth,
    required this.instrumentCountsRecent,
    required this.maxConsecutiveSundaysInMonth,
    required this.currentStreakUpToLastServed,
    required this.weeksSinceLastServed,
    required this.level,
    required this.effectiveMonthlyLimit,
    required this.monthRecords,
    required this.recentRecords,
  });

  final WorshipServer server;
  final int servicesThisMonth;
  final int sundaysThisMonth;
  final int recentServicesTotal;
  final int recentSundaysTotal;
  final int musicianServicesThisMonth;
  final int leadVocalServicesThisMonth;
  final int backingVocalServicesThisMonth;
  final Map<String, int> instrumentCountsThisMonth;
  final Map<String, int> instrumentCountsRecent;
  final int maxConsecutiveSundaysInMonth;
  final int currentStreakUpToLastServed;
  final int? weeksSinceLastServed;
  final WorkloadLevel level;
  final int effectiveMonthlyLimit;
  final List<ServerAssignmentRecord> monthRecords;
  final List<ServerAssignmentRecord> recentRecords;
}

@immutable
class CandidateRecommendation {
  const CandidateRecommendation({
    required this.server,
    required this.summary,
    required this.priorityScore,
    required this.projectedConsecutiveSundays,
    required this.alreadyInOtherSlotSameDay,
    required this.alreadyInThisSlotDifferentRole,
    required this.projectedLevel,
    required this.reasonTag,
  });

  final WorshipServer server;
  final ServerWorkloadSummary summary;
  final double priorityScore;
  final int projectedConsecutiveSundays;
  final bool alreadyInOtherSlotSameDay;
  final bool alreadyInThisSlotDifferentRole;
  final WorkloadLevel projectedLevel;
  final String reasonTag;
}

@immutable
class OverloadRecommendationAlert {
  const OverloadRecommendationAlert({
    required this.overloadedServer,
    required this.roleLabel,
    required this.message,
    required this.suggestedAlternatives,
    required this.isStreakAlert,
  });

  final WorshipServer overloadedServer;
  final String roleLabel;
  final String message;
  final List<WorshipServer> suggestedAlternatives;
  final bool isStreakAlert;
}

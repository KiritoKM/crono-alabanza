import 'package:flutter/foundation.dart';

import '../../../../data/repositories/schedule_repository.dart';
import '../../../../data/repositories/server_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../domain/models/app_settings.dart';
import '../../../../domain/models/server_role.dart';
import '../../../../domain/models/workload_stats.dart';
import '../../../../domain/use_cases/sunday_calendar_helper.dart';
import '../../../../domain/use_cases/workload_analyzer.dart';

enum StatsSortOrder {
  mostLoaded,
  mostRested,
  alphabetical;

  String get label => switch (this) {
    StatsSortOrder.mostLoaded => 'Más cargados',
    StatsSortOrder.mostRested => 'Más descansados',
    StatsSortOrder.alphabetical => 'A–Z',
  };
}

class StatsViewModel extends ChangeNotifier {
  StatsViewModel({
    required ScheduleRepository scheduleRepository,
    required ServerRepository serverRepository,
    required SettingsRepository settingsRepository,
    required this._analyzer,
    DateTime? initialDate,
  }) : _scheduleRepo = scheduleRepository,
       _serverRepo = serverRepository,
       _settingsRepo = settingsRepository {
    final base = initialDate ?? DateTime.now();
    _selectedYear = base.year;
    _selectedMonth = base.month;

    _scheduleRepo.addListener(_onDependencyChanged);
    _serverRepo.addListener(_onDependencyChanged);
    _settingsRepo.addListener(_onDependencyChanged);
  }

  final ScheduleRepository _scheduleRepo;
  final ServerRepository _serverRepo;
  final SettingsRepository _settingsRepo;
  final WorkloadAnalyzer _analyzer;

  late int _selectedYear;
  late int _selectedMonth;
  RoleCategory? _roleFilter;
  String? _instrumentFilter;
  StatsSortOrder _sortOrder = StatsSortOrder.mostLoaded;

  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;
  RoleCategory? get roleFilter => _roleFilter;
  String? get instrumentFilter => _instrumentFilter;
  StatsSortOrder get sortOrder => _sortOrder;

  AppSettings get settings => _settingsRepo.settings;
  String get selectedMonthTitle =>
      SundayCalendarHelper.monthTitle(_selectedYear, _selectedMonth);

  void _onDependencyChanged() {
    notifyListeners();
  }

  @override
  void dispose() {
    _scheduleRepo.removeListener(_onDependencyChanged);
    _serverRepo.removeListener(_onDependencyChanged);
    _settingsRepo.removeListener(_onDependencyChanged);
    super.dispose();
  }

  void prevMonth() {
    final next = SundayCalendarHelper.addMonths(
      _selectedYear,
      _selectedMonth,
      -1,
    );
    _selectedYear = next.year;
    _selectedMonth = next.month;
    notifyListeners();
  }

  void nextMonth() {
    final next = SundayCalendarHelper.addMonths(
      _selectedYear,
      _selectedMonth,
      1,
    );
    _selectedYear = next.year;
    _selectedMonth = next.month;
    notifyListeners();
  }

  void setRoleFilter(RoleCategory? role) {
    _roleFilter = role;
    _instrumentFilter = null;
    notifyListeners();
  }

  void setInstrumentFilter(String? instrument) {
    _instrumentFilter = instrument;
    _roleFilter = instrument == null ? null : RoleCategory.musician;
    notifyListeners();
  }

  void setSortOrder(StatsSortOrder order) {
    _sortOrder = order;
    notifyListeners();
  }

  List<ServerWorkloadSummary> get filteredSummaries {
    final map = _analyzer.analyzeMonth(
      year: _selectedYear,
      month: _selectedMonth,
      servers: _serverRepo.servers,
      allSchedules: _scheduleRepo.allSchedules,
      settings: _settingsRepo.settings,
    );

    final list = map.values.where((summary) {
      if (!summary.server.isActive && summary.servicesThisMonth == 0) {
        return false;
      }
      if (_instrumentFilter != null) {
        return summary.server.instruments.contains(_instrumentFilter);
      }
      if (_roleFilter != null) {
        return summary.server.canServeAs(_roleFilter!);
      }
      return true;
    }).toList();

    list.sort((a, b) {
      switch (_sortOrder) {
        case StatsSortOrder.mostLoaded:
          final mCmp = b.servicesThisMonth.compareTo(a.servicesThisMonth);
          if (mCmp != 0) return mCmp;
          final rCmp = b.recentServicesTotal.compareTo(a.recentServicesTotal);
          if (rCmp != 0) return rCmp;
          return a.server.name.compareTo(b.server.name);
        case StatsSortOrder.mostRested:
          final mCmp = a.servicesThisMonth.compareTo(b.servicesThisMonth);
          if (mCmp != 0) return mCmp;
          final rCmp = a.recentServicesTotal.compareTo(b.recentServicesTotal);
          if (rCmp != 0) return rCmp;
          return a.server.name.compareTo(b.server.name);
        case StatsSortOrder.alphabetical:
          return a.server.name.toLowerCase().compareTo(
            b.server.name.toLowerCase(),
          );
      }
    });

    return List<ServerWorkloadSummary>.unmodifiable(list);
  }

  List<OverloadRecommendationAlert> get monthlyAlerts {
    return _analyzer.generateMonthlyAlerts(
      year: _selectedYear,
      month: _selectedMonth,
      servers: _serverRepo.servers,
      allSchedules: _scheduleRepo.allSchedules,
      settings: _settingsRepo.settings,
    );
  }

  int get totalAssignmentsInMonth {
    final map = _analyzer.analyzeMonth(
      year: _selectedYear,
      month: _selectedMonth,
      servers: _serverRepo.servers,
      allSchedules: _scheduleRepo.allSchedules,
      settings: _settingsRepo.settings,
    );
    return map.values.fold<int>(0, (sum, s) => sum + s.servicesThisMonth);
  }

  int get serversServedCount {
    final map = _analyzer.analyzeMonth(
      year: _selectedYear,
      month: _selectedMonth,
      servers: _serverRepo.servers,
      allSchedules: _scheduleRepo.allSchedules,
      settings: _settingsRepo.settings,
    );
    return map.values.where((s) => s.servicesThisMonth > 0).length;
  }
}

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/schedule_repository.dart';
import '../../../../data/repositories/server_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/services/pdf_schedule_service.dart';
import '../../../../data/services/sample_data_seeder.dart';
import '../../../../domain/models/app_settings.dart';
import '../../../../domain/models/monthly_schedule.dart';
import '../../../../domain/models/server_role.dart';
import '../../../../domain/models/service_slot.dart';
import '../../../../domain/models/workload_stats.dart';
import '../../../../domain/models/worship_server.dart';
import '../../../../domain/use_cases/schedule_text_parser.dart';
import '../../../../domain/use_cases/sunday_calendar_helper.dart';
import '../../../../domain/use_cases/workload_analyzer.dart';
import 'import_text_view_model.dart';

class ScheduleViewModel extends ChangeNotifier {
  ScheduleViewModel({
    required ScheduleRepository scheduleRepository,
    required ServerRepository serverRepository,
    required SettingsRepository settingsRepository,
    required this._analyzer,
    required this._pdfService,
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
  final PdfScheduleService _pdfService;

  late int _selectedYear;
  late int _selectedMonth;

  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;

  String get selectedMonthTitle =>
      SundayCalendarHelper.monthTitle(_selectedYear, _selectedMonth);

  AppSettings get settings => _settingsRepo.settings;
  List<WorshipServer> get allServers => _serverRepo.servers;
  bool get hasAnyServers => _serverRepo.servers.isNotEmpty;

  PdfScheduleService get pdfService => _pdfService;

  MonthlySchedule get currentSchedule =>
      _scheduleRepo.getOrCreateMonth(_selectedYear, _selectedMonth);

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

  void goToMonth(int year, int month) {
    _selectedYear = year;
    _selectedMonth = month;
    notifyListeners();
  }

  WorshipServer? findServer(String id) => _serverRepo.findById(id);

  Map<String, ServerWorkloadSummary> get workloadByServerId {
    return _analyzer.analyzeMonth(
      year: _selectedYear,
      month: _selectedMonth,
      servers: _serverRepo.servers,
      allSchedules: _scheduleRepo.allSchedules,
      settings: _settingsRepo.settings,
    );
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

  List<CandidateRecommendation> rankCandidates({
    required SundaySchedule sunday,
    required String timeLabel,
    required RoleCategory role,
    String? instrument,
    bool includeNonSpecialists = false,
  }) {
    return _analyzer.rankCandidatesForSlot(
      targetSunday: sunday.date,
      timeLabel: timeLabel,
      role: role,
      instrument: instrument,
      currentSundaySchedule: sunday,
      servers: _serverRepo.servers,
      allSchedules: _scheduleRepo.allSchedules,
      settings: _settingsRepo.settings,
      includeNonSpecialists: includeNonSpecialists,
    );
  }

  OverloadRecommendationAlert? evaluateSlotServerWarning({
    required WorshipServer server,
    required SundaySchedule sunday,
    required String timeLabel,
    required RoleCategory role,
    String? instrument,
  }) {
    return _analyzer.evaluateAssignmentWarning(
      server: server,
      targetSunday: sunday.date,
      timeLabel: timeLabel,
      role: role,
      instrument: instrument,
      currentSundaySchedule: sunday,
      servers: _serverRepo.servers,
      allSchedules: _scheduleRepo.allSchedules,
      settings: _settingsRepo.settings,
    );
  }

  ServiceSlot suggestBalancedSlot({
    required SundaySchedule sunday,
    required String timeLabel,
  }) {
    return _analyzer.suggestBalancedSlot(
      targetSunday: sunday.date,
      timeLabel: timeLabel,
      currentSundaySchedule: sunday,
      servers: _serverRepo.servers,
      allSchedules: _scheduleRepo.allSchedules,
      settings: _settingsRepo.settings,
    );
  }

  Future<void> updateSunday(SundaySchedule updated) {
    return _scheduleRepo.updateSunday(
      updated.date.year,
      updated.date.month,
      updated,
    );
  }

  Future<void> copy8amTo10am(SundaySchedule sunday) {
    final copied = sunday.service8am.copyWith(timeLabel: '10:00AM');
    return updateSunday(sunday.copyWith(service10am: copied));
  }

  Future<void> clearSunday(SundaySchedule sunday) {
    return updateSunday(
      sunday.copyWith(
        service8am: sunday.service8am.cleared(),
        service10am: sunday.service10am.cleared(),
      ),
    );
  }

  List<MonthlySchedule> getQuarterSchedulesForExport() {
    return _scheduleRepo.getSchedulesInWindow(
      _selectedYear,
      _selectedMonth,
      2,
    );
  }

  Future<void> loadSampleData() {
    return SampleDataSeeder.seed(
      serverRepository: _serverRepo,
      scheduleRepository: _scheduleRepo,
      targetYear: _selectedYear,
      targetMonth: _selectedMonth,
    );
  }

  ImportTextViewModel createImportViewModel() {
    return ImportTextViewModel(
      scheduleRepository: _scheduleRepo,
      serverRepository: _serverRepo,
      settingsRepository: _settingsRepo,
      parser: const ScheduleTextParser(),
      initialYear: _selectedYear,
      initialMonth: _selectedMonth,
    );
  }
}

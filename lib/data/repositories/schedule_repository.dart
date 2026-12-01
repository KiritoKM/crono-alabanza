import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../domain/models/monthly_schedule.dart';
import '../../domain/models/service_slot.dart';
import '../../domain/use_cases/sunday_calendar_helper.dart';
import '../services/local_storage_service.dart';

class ScheduleRepository extends ChangeNotifier {
  ScheduleRepository(this._storage);

  final LocalStorageService _storage;
  final Map<String, MonthlySchedule> _schedules = <String, MonthlySchedule>{};

  List<MonthlySchedule> get allSchedules =>
      List<MonthlySchedule>.unmodifiable(_schedules.values);

  Future<void> load() async {
    _schedules.clear();
    final raw = _storage.loadSchedulesJson();
    if (raw == null || raw.trim().isEmpty) {
      notifyListeners();
      return;
    }

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      for (final item in list.whereType<Map>()) {
        final schedule = MonthlySchedule.fromJson(
          Map<String, dynamic>.from(item),
        );
        _schedules[schedule.monthKey] = schedule;
      }
    } catch (_) {
      _schedules.clear();
    }
    notifyListeners();
  }

  /// Returns an existing [MonthlySchedule] or builds a fresh one with all
  /// real Sundays for ([year], [month]). Does not write empty months to disk.
  MonthlySchedule getOrCreateMonth(int year, int month) {
    final key = SundayCalendarHelper.monthKey(year, month);
    final existing = _schedules[key];
    if (existing != null && existing.sundays.isNotEmpty) {
      return existing;
    }

    final sundayDates = SundayCalendarHelper.getSundaysInMonth(year, month);
    final sundays = sundayDates
        .map(
          (date) => SundaySchedule(
            date: date,
            service8am: const ServiceSlot(timeLabel: '8:00AM'),
            service10am: const ServiceSlot(timeLabel: '10:00AM'),
          ),
        )
        .toList(growable: false);

    return MonthlySchedule(year: year, month: month, sundays: sundays);
  }

  Future<void> saveMonth(MonthlySchedule schedule) async {
    _schedules[schedule.monthKey] = schedule;
    await _persist();
    notifyListeners();
  }

  Future<void> updateSunday(
    int year,
    int month,
    SundaySchedule updatedSunday,
  ) async {
    final current = getOrCreateMonth(year, month);
    final updatedSundays = current.sundays
        .map((s) => s.dateKey == updatedSunday.dateKey ? updatedSunday : s)
        .toList(growable: false);
    await saveMonth(current.copyWith(sundays: updatedSundays));
  }

  Future<void> updateMonthNotes(
    int year,
    int month,
    List<String>? customNotes,
  ) async {
    final current = getOrCreateMonth(year, month);
    await saveMonth(
      current.copyWith(
        customNotes: customNotes,
        clearCustomNotes: customNotes == null,
      ),
    );
  }

  List<MonthlySchedule> getSchedulesInWindow(
    int year,
    int month,
    int previousMonths,
  ) {
    final months = SundayCalendarHelper.getRecentWindowMonths(
      year,
      month,
      previousMonths,
    );
    return months
        .map((m) => getOrCreateMonth(m.year, m.month))
        .toList(growable: false);
  }

  Future<void> replaceAll(List<MonthlySchedule> schedules) async {
    _schedules.clear();
    for (final s in schedules) {
      _schedules[s.monthKey] = s;
    }
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final list = _schedules.values.map((m) => m.toJson()).toList(growable: false);
    await _storage.saveSchedulesJson(jsonEncode(list));
  }
}

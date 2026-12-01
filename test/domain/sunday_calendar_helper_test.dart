import 'package:crono_alabanza/domain/use_cases/sunday_calendar_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SundayCalendarHelper', () {
    test('returns 4 exact Sundays for September 2026', () {
      final sundays = SundayCalendarHelper.getSundaysInMonth(2026, 9);
      expect(sundays.map((d) => d.day).toList(), <int>[6, 13, 20, 27]);
    });

    test('returns 4 exact Sundays for October 2026', () {
      final sundays = SundayCalendarHelper.getSundaysInMonth(2026, 10);
      expect(sundays.map((d) => d.day).toList(), <int>[4, 11, 18, 25]);
    });

    test('returns 5 exact Sundays for November 2026', () {
      final sundays = SundayCalendarHelper.getSundaysInMonth(2026, 11);
      expect(sundays.map((d) => d.day).toList(), <int>[1, 8, 15, 22, 29]);
    });

    test('daysBetweenUtc is immune to DST transitions', () {
      final nov1 = DateTime(2026, 11, 1);
      final nov8 = DateTime(2026, 11, 8);
      expect(SundayCalendarHelper.daysBetweenUtc(nov1, nov8), equals(7));
    });

    test('formats Spanish PDF header title in uppercase', () {
      expect(
        SundayCalendarHelper.pdfHeaderTitle(9),
        equals('PROGRAMACIÓN SEPTIEMBRE'),
      );
      expect(
        SundayCalendarHelper.pdfHeaderTitle(11),
        equals('PROGRAMACIÓN NOVIEMBRE'),
      );
    });

    test('recent window months wraps across year boundary', () {
      final window = SundayCalendarHelper.getRecentWindowMonths(2026, 1, 2);
      expect(window, equals(<({int year, int month})>[
        (year: 2025, month: 11),
        (year: 2025, month: 12),
        (year: 2026, month: 1),
      ]));
    });
  });
}

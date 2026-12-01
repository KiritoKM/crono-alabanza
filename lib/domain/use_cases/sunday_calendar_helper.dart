/// Pure Dart calendar utilities for Spanish Sunday scheduling.
class SundayCalendarHelper {
  const SundayCalendarHelper._();

  static const List<String> monthNamesUpper = <String>[
    'ENERO',
    'FEBRERO',
    'MARZO',
    'ABRIL',
    'MAYO',
    'JUNIO',
    'JULIO',
    'AGOSTO',
    'SEPTIEMBRE',
    'OCTUBRE',
    'NOVIEMBRE',
    'DICIEMBRE',
  ];

  static const List<String> monthNamesTitle = <String>[
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  /// Returns all Sunday dates in [year]/[month] in chronological order.
  static List<DateTime> getSundaysInMonth(int year, int month) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final sundays = <DateTime>[];
    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      if (date.weekday == DateTime.sunday) {
        sundays.add(date);
      }
    }
    return List<DateTime>.unmodifiable(sundays);
  }

  /// Computes exact calendar days between [a] and [b] using UTC to avoid DST drift.
  static int daysBetweenUtc(DateTime a, DateTime b) {
    final utcA = DateTime.utc(a.year, a.month, a.day);
    final utcB = DateTime.utc(b.year, b.month, b.day);
    return utcB.difference(utcA).inDays;
  }

  /// Adds [delta] months to ([year], [month]).
  static ({int year, int month}) addMonths(int year, int month, int delta) {
    final zeroBased = (year * 12 + (month - 1)) + delta;
    final newYear = zeroBased ~/ 12;
    final newMonth = (zeroBased % 12) + 1;
    return (year: newYear, month: newMonth);
  }

  /// Returns chronological list of months ending at ([year], [month]),
  /// including [previousMonthsCount] preceding months.
  static List<({int year, int month})> getRecentWindowMonths(
    int year,
    int month,
    int previousMonthsCount,
  ) {
    final months = <({int year, int month})>[];
    for (var i = previousMonthsCount; i >= 0; i--) {
      months.add(addMonths(year, month, -i));
    }
    return List<({int year, int month})>.unmodifiable(months);
  }

  static String monthKey(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';

  static String monthTitle(int year, int month) =>
      '${monthNamesTitle[month - 1]} $year';

  static String monthNameOnly(int month) => monthNamesTitle[month - 1];

  static String pdfHeaderTitle(int month) =>
      'PROGRAMACIÓN ${monthNamesUpper[month - 1]}';

  static String formatShortDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')} ${monthNamesTitle[date.month - 1].substring(0, 3)}';
}

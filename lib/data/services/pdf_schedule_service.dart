import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/models/app_settings.dart';
import '../../domain/models/monthly_schedule.dart';
import '../../domain/models/service_slot.dart';
import '../../domain/models/worship_server.dart';
import '../../domain/use_cases/sunday_calendar_helper.dart';

/// Generates PDF schedules matching the church's official layout:
/// centered `NOTA:` block + numbered rules + bordered `PROGRAMACIÓN [MES]`
/// two-column table (8:00AM | 10:00AM), fitted to 1 Letter page per month.
class PdfScheduleService {
  const PdfScheduleService();

  Future<Uint8List> buildSchedulePdf({
    required List<MonthlySchedule> schedules,
    required List<WorshipServer> servers,
    required AppSettings settings,
  }) async {
    final doc = pw.Document(
      title: 'Programación de Alabanza',
      author: 'CronoAlabanza',
    );

    final serverById = <String, WorshipServer>{
      for (final s in servers) s.id: s,
    };

    for (final schedule in schedules) {
      doc.addPage(_buildMonthPage(schedule, serverById, settings));
    }

    return doc.save();
  }

  pw.Page _buildMonthPage(
    MonthlySchedule schedule,
    Map<String, WorshipServer> serverById,
    AppSettings settings,
  ) {
    final notes = (schedule.customNotes != null &&
            schedule.customNotes!.isNotEmpty)
        ? schedule.customNotes!
        : settings.pdfNotes;

    final totalEstimatedLines = _estimateTableLines(schedule);
    final isFiveSundays = schedule.sundays.length >= 5;

    final double baseFontSize;
    final double headingFontSize;
    final double noteFontSize;
    final double cellVerticalPad;
    final double verticalMargin;
    final double specialSpace;

    if (!isFiveSundays && totalEstimatedLines <= 42) {
      baseFontSize = 10.0;
      headingFontSize = 10.5;
      noteFontSize = 9.8;
      cellVerticalPad = 6.0;
      verticalMargin = 28.0;
      specialSpace = 14.0;
    } else if (totalEstimatedLines <= 56) {
      baseFontSize = 8.9;
      headingFontSize = 9.4;
      noteFontSize = 8.9;
      cellVerticalPad = 3.8;
      verticalMargin = 22.0;
      specialSpace = 9.0;
    } else {
      baseFontSize = 7.9;
      headingFontSize = 8.4;
      noteFontSize = 8.2;
      cellVerticalPad = 2.6;
      verticalMargin = 18.0;
      specialSpace = 6.0;
    }

    final regularFont = pw.Font.helvetica();
    final boldFont = pw.Font.helveticaBold();

    final regularStyle = pw.TextStyle(
      font: regularFont,
      fontSize: baseFontSize,
      color: PdfColors.black,
    );
    final boldStyle = pw.TextStyle(
      font: boldFont,
      fontSize: baseFontSize,
      color: PdfColors.black,
    );
    final headerTitleStyle = pw.TextStyle(
      font: boldFont,
      fontSize: headingFontSize,
      color: PdfColors.black,
    );
    final noteStyle = pw.TextStyle(
      font: regularFont,
      fontSize: noteFontSize,
      lineSpacing: 1.2,
      color: PdfColors.black,
    );

    const borderSide = pw.BorderSide(color: PdfColors.black, width: 0.8);

    return pw.Page(
      pageFormat: PdfPageFormat.letter,
      margin: pw.EdgeInsets.symmetric(
        horizontal: 42,
        vertical: verticalMargin,
      ),
      build: (context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: <pw.Widget>[
            pw.Center(
              child: pw.Text(
                'NOTA:',
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: noteFontSize + 0.5,
                  color: PdfColors.black,
                ),
              ),
            ),
            pw.SizedBox(height: 5),
            for (var i = 0; i < notes.length; i++)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 2.5),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: <pw.Widget>[
                    pw.SizedBox(
                      width: 20,
                      child: pw.Text('${i + 1}.', style: noteStyle),
                    ),
                    pw.Expanded(
                      child: pw.Text(
                        _sanitizePdfText(notes[i]),
                        style: noteStyle,
                      ),
                    ),
                  ],
                ),
              ),
            pw.SizedBox(height: 8),
            // Merged month header row
            pw.Container(
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  top: borderSide,
                  left: borderSide,
                  right: borderSide,
                  bottom: borderSide,
                ),
              ),
              padding: pw.EdgeInsets.symmetric(
                vertical: math.max(3.0, cellVerticalPad - 1.5),
                horizontal: 8,
              ),
              child: pw.Center(
                child: pw.Text(
                  _sanitizePdfText(
                    SundayCalendarHelper.pdfHeaderTitle(schedule.month),
                  ),
                  style: headerTitleStyle,
                ),
              ),
            ),
            // Two-column Sunday rows
            pw.Table(
              border: const pw.TableBorder(
                left: borderSide,
                right: borderSide,
                bottom: borderSide,
                horizontalInside: borderSide,
                verticalInside: borderSide,
              ),
              columnWidths: const <int, pw.TableColumnWidth>{
                0: pw.FlexColumnWidth(1),
                1: pw.FlexColumnWidth(1),
              },
              children: <pw.TableRow>[
                for (final sunday in schedule.sundays)
                  pw.TableRow(
                    verticalAlignment: pw.TableCellVerticalAlignment.middle,
                    children: <pw.Widget>[
                      _buildServiceCell(
                        sunday: sunday,
                        slot: sunday.service8am,
                        serverById: serverById,
                        settings: settings,
                        regularStyle: regularStyle,
                        boldStyle: boldStyle,
                        cellVerticalPad: cellVerticalPad,
                        specialSpace: specialSpace,
                      ),
                      _buildServiceCell(
                        sunday: sunday,
                        slot: sunday.service10am,
                        serverById: serverById,
                        settings: settings,
                        regularStyle: regularStyle,
                        boldStyle: boldStyle,
                        cellVerticalPad: cellVerticalPad,
                        specialSpace: specialSpace,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  pw.Widget _buildServiceCell({
    required SundaySchedule sunday,
    required ServiceSlot slot,
    required Map<String, WorshipServer> serverById,
    required AppSettings settings,
    required pw.TextStyle regularStyle,
    required pw.TextStyle boldStyle,
    required double cellVerticalPad,
    required double specialSpace,
  }) {
    final children = <pw.Widget>[
      pw.Text(
        _sanitizePdfText(sunday.pdfSundayHeader),
        style: boldStyle,
        textAlign: pw.TextAlign.center,
      ),
      pw.Text(
        _sanitizePdfText(slot.timeLabel),
        style: boldStyle,
        textAlign: pw.TextAlign.center,
      ),
    ];

    switch (slot.mode) {
      case ServiceMode.regular:
        final musicianNames = slot.musicians
            .map((m) => serverById[m.serverId]?.name)
            .whereType<String>()
            .map((n) => n.trim())
            .where((n) => n.isNotEmpty)
            .toList(growable: false);
        final leadNames = slot.leadVocalIds
            .map((id) => serverById[id]?.name)
            .whereType<String>()
            .map((n) => n.trim())
            .where((n) => n.isNotEmpty)
            .toList(growable: false);
        final backingNames = slot.backingVocalIds
            .map((id) => serverById[id]?.name)
            .whereType<String>()
            .map((n) => n.trim())
            .where((n) => n.isNotEmpty)
            .toList(growable: false);

        children.addAll(_buildRoleSection('MUSICOS', musicianNames, boldStyle, regularStyle));
        children.addAll(_buildRoleSection('VOZ PRINCIPAL', leadNames, boldStyle, regularStyle));
        children.addAll(_buildRoleSection('VOCES DE APOYO', backingNames, boldStyle, regularStyle));

      case ServiceMode.youthMinistry:
        children.add(pw.SizedBox(height: specialSpace));
        children.add(
          pw.Text(
            _sanitizePdfText(settings.youthLabel),
            style: boldStyle,
            textAlign: pw.TextAlign.center,
          ),
        );
        children.add(pw.SizedBox(height: specialSpace));

      case ServiceMode.pastorLed:
        children.add(pw.SizedBox(height: specialSpace));
        children.add(
          pw.Text(
            _sanitizePdfText(settings.pastorLabel),
            style: boldStyle,
            textAlign: pw.TextAlign.center,
          ),
        );
        children.add(pw.SizedBox(height: specialSpace));

      case ServiceMode.generalFasting:
        final backingNames = slot.backingVocalIds
            .map((id) => serverById[id]?.name)
            .whereType<String>()
            .map((n) => n.trim())
            .where((n) => n.isNotEmpty)
            .toList(growable: false);

        children.add(pw.SizedBox(height: specialSpace * 0.6));
        children.add(
          pw.Text(
            _sanitizePdfText(settings.generalTeamLabel),
            style: regularStyle,
            textAlign: pw.TextAlign.center,
          ),
        );
        children.add(pw.SizedBox(height: specialSpace * 0.7));
        children.addAll(
          _buildRoleSection(
            'VOCES DE APOYO',
            backingNames,
            boldStyle,
            regularStyle,
          ),
        );

      case ServiceMode.customSpecial:
        final customText = (slot.customLabel ?? '').trim().isEmpty
            ? 'EVENTO ESPECIAL'
            : slot.customLabel!.trim();
        children.add(pw.SizedBox(height: specialSpace * 0.7));
        children.add(
          pw.Text(
            _sanitizePdfText(customText),
            style: boldStyle,
            textAlign: pw.TextAlign.center,
          ),
        );
        if (slot.includeBackingVocalsInSpecial) {
          final backingNames = slot.backingVocalIds
              .map((id) => serverById[id]?.name)
              .whereType<String>()
              .map((n) => n.trim())
              .where((n) => n.isNotEmpty)
              .toList(growable: false);
          children.add(pw.SizedBox(height: specialSpace * 0.5));
          children.addAll(
            _buildRoleSection(
              'VOCES DE APOYO',
              backingNames,
              boldStyle,
              regularStyle,
            ),
          );
        } else {
          children.add(pw.SizedBox(height: specialSpace * 0.7));
        }
    }

    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(
        vertical: cellVerticalPad,
        horizontal: 8,
      ),
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: children,
      ),
    );
  }

  List<pw.Widget> _buildRoleSection(
    String heading,
    List<String> names,
    pw.TextStyle boldStyle,
    pw.TextStyle regularStyle,
  ) {
    return <pw.Widget>[
      pw.Text(
        _sanitizePdfText(heading),
        style: boldStyle,
        textAlign: pw.TextAlign.center,
      ),
      if (names.isEmpty)
        pw.Text('-', style: regularStyle, textAlign: pw.TextAlign.center)
      else
        for (final name in names)
          pw.Text(
            _sanitizePdfText(name),
            style: regularStyle,
            textAlign: pw.TextAlign.center,
          ),
    ];
  }

  int _estimateTableLines(MonthlySchedule schedule) {
    var total = 0;
    for (final sunday in schedule.sundays) {
      final lines8 = _estimateSlotLines(sunday.service8am);
      final lines10 = _estimateSlotLines(sunday.service10am);
      total += math.max(lines8, lines10);
    }
    return total;
  }

  int _estimateSlotLines(ServiceSlot slot) {
    return switch (slot.mode) {
      ServiceMode.regular =>
        5 +
            math.max<int>(1, slot.musicians.length) +
            math.max<int>(1, slot.leadVocalIds.length) +
            math.max<int>(1, slot.backingVocalIds.length),
      ServiceMode.youthMinistry || ServiceMode.pastorLed => 5,
      ServiceMode.generalFasting =>
        5 + math.max<int>(1, slot.backingVocalIds.length),
      ServiceMode.customSpecial =>
        slot.includeBackingVocalsInSpecial
            ? 5 + math.max<int>(1, slot.backingVocalIds.length)
            : 5,
    };
  }

  /// Replaces smart punctuation and strips runes outside WinAnsi/Latin-1
  /// so Helvetica PDF rendering never throws encoding errors.
  String _sanitizePdfText(String input) {
    final replaced = input
        .replaceAll('\u201C', '"')
        .replaceAll('\u201D', '"')
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll('\u2013', '-')
        .replaceAll('\u2014', '-')
        .replaceAll('\u00A0', ' ')
        .replaceAll('\u2026', '...');

    final buffer = StringBuffer();
    for (final rune in replaced.runes) {
      if (rune <= 0xFF) {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }
}

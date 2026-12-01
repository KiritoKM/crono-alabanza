import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../../domain/models/monthly_schedule.dart';
import '../../../../domain/use_cases/sunday_calendar_helper.dart';
import '../view_models/schedule_view_model.dart';

class PdfPreviewView extends StatefulWidget {
  const PdfPreviewView({super.key, required this.viewModel});

  final ScheduleViewModel viewModel;

  @override
  State<PdfPreviewView> createState() => _PdfPreviewViewState();
}

class _PdfPreviewViewState extends State<PdfPreviewView> {
  bool _includeQuarter = false;

  @override
  Widget build(BuildContext context) {
    final monthName = SundayCalendarHelper.monthNameOnly(
      widget.viewModel.selectedMonth,
    );
    final fileName = _includeQuarter
        ? 'Programacion_Trimestre_${monthName}_${widget.viewModel.selectedYear}.pdf'
        : 'Programacion_${monthName}_${widget.viewModel.selectedYear}.pdf';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exportar PDF'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  ChoiceChip(
                    label: Text('Solo $monthName'),
                    selected: !_includeQuarter,
                    onSelected: (_) => setState(() => _includeQuarter = false),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Últimos 3 meses (multipágina)'),
                    selected: _includeQuarter,
                    onSelected: (_) => setState(() => _includeQuarter = true),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: PdfPreview(
              key: ValueKey<bool>(_includeQuarter),
              pdfFileName: fileName,
              initialPageFormat: PdfPageFormat.letter,
              canChangeOrientation: false,
              canChangePageFormat: false,
              canDebug: false,
              build: (_) {
                final List<MonthlySchedule> schedules = _includeQuarter
                    ? widget.viewModel.getQuarterSchedulesForExport()
                    : <MonthlySchedule>[widget.viewModel.currentSchedule];
                return widget.viewModel.pdfService.buildSchedulePdf(
                  schedules: schedules,
                  servers: widget.viewModel.allServers,
                  settings: widget.viewModel.settings,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

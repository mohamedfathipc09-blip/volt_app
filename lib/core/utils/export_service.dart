import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../engineering_engine/calculators/phase_balancing_engine.dart';
import '../../engineering_engine/models/project_load_models.dart';

class ExportService {
  ExportService._();

  // 1. توليد وفتح معاينة/طباعة/حفظ تقرير Load Schedule بصيغة PDF
  static Future<void> exportLoadSchedulePdf({
    required DistributionPanelModel panel,
    required PhaseBalanceReport balanceReport,
    required String standardUsed,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'VOLT - ELECTRICAL ENGINEERING LOAD SCHEDULE',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Panel Name: ${panel.name} (${panel.typeCode}) | Voltage: ${panel.lineToLineVoltage.toInt()}/${panel.lineToNeutralVoltage.toInt()} V | Standard: $standardUsed',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.blueGrey),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  'Phase Unbalance: ${balanceReport.unbalancePercent.toStringAsFixed(2)}%\n'
                  'Status: ${balanceReport.isCompliant ? "COMPLIANT (<10%)" : "REBALANCE REQUIRED"}',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),

          // جدول الدوائر والأحمال
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 9,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey900),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            cellAlignment: pw.Alignment.center,
            headers: [
              'Ckt',
              'Circuit Description',
              'Qty',
              'Unit (W)',
              'Conn. (kW)',
              'DF / Div',
              'Demand (kW)',
              'PF',
              'Phase',
              'R (kW)',
              'Y (kW)',
              'B (kW)',
              'Current (A)',
            ],
            data: panel.circuits.map((c) {
              final rLoad = c.phase == PhaseAllocation.threePhase
                  ? c.diversifiedKw / 3
                  : (c.phase == PhaseAllocation.R ? c.diversifiedKw : 0.0);
              final yLoad = c.phase == PhaseAllocation.threePhase
                  ? c.diversifiedKw / 3
                  : (c.phase == PhaseAllocation.Y ? c.diversifiedKw : 0.0);
              final bLoad = c.phase == PhaseAllocation.threePhase
                  ? c.diversifiedKw / 3
                  : (c.phase == PhaseAllocation.B ? c.diversifiedKw : 0.0);

              return [
                c.circuitId,
                c.title,
                c.qty.toString(),
                c.ratedPowerW.toStringAsFixed(0),
                c.connectedLoadKw.toStringAsFixed(2),
                '${c.demandFactor}/${c.diversityFactor}',
                c.diversifiedKw.toStringAsFixed(2),
                c.pf.toStringAsFixed(2),
                c.phase == PhaseAllocation.threePhase ? 'R-Y-B' : c.phase.name,
                rLoad.toStringAsFixed(2),
                yLoad.toStringAsFixed(2),
                bLoad.toStringAsFixed(2),
                c.estimatedCurrentA.toStringAsFixed(1),
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 16),

          // ملخص تيارات الفازات
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              border: pw.Border.all(color: PdfColors.grey400),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                pw.Text(
                    'Phase R: ${balanceReport.loadRKw.toStringAsFixed(2)} kW (${balanceReport.currentRAmps.toStringAsFixed(1)} A)'),
                pw.Text(
                    'Phase Y: ${balanceReport.loadYKw.toStringAsFixed(2)} kW (${balanceReport.currentYAmps.toStringAsFixed(1)} A)'),
                pw.Text(
                    'Phase B: ${balanceReport.loadBKw.toStringAsFixed(2)} kW (${balanceReport.currentBAmps.toStringAsFixed(1)} A)'),
                pw.Text(
                    'Neutral (In): ${balanceReport.neutralCurrentAmps.toStringAsFixed(1)} A'),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Engineering Disclaimer: Generated by VOLT Engineering Engine. Final design must be verified and stamped by a licensed electrical engineer.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => doc.save(),
      name: '${panel.name}_Load_Schedule.pdf',
    );
  }

  // 2. توليد ومشاركة ملف Excel لجدول الأحمال
  static Future<void> exportLoadScheduleExcel({
    required DistributionPanelModel panel,
    required PhaseBalanceReport balanceReport,
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['Load_Schedule'];
    excel.setDefaultSheet('Load_Schedule');

    // رؤوس الأعمدة
    sheet.appendRow([
      TextCellValue('Circuit ID'),
      TextCellValue('Description'),
      TextCellValue('Qty'),
      TextCellValue('Unit Power (W)'),
      TextCellValue('Connected (kW)'),
      TextCellValue('Diversified (kW)'),
      TextCellValue('PF'),
      TextCellValue('Phase'),
      TextCellValue('R (kW)'),
      TextCellValue('Y (kW)'),
      TextCellValue('B (kW)'),
      TextCellValue('Current (A)'),
    ]);

    for (final c in panel.circuits) {
      final rLoad = c.phase == PhaseAllocation.threePhase
          ? c.diversifiedKw / 3
          : (c.phase == PhaseAllocation.R ? c.diversifiedKw : 0.0);
      final yLoad = c.phase == PhaseAllocation.threePhase
          ? c.diversifiedKw / 3
          : (c.phase == PhaseAllocation.Y ? c.diversifiedKw : 0.0);
      final bLoad = c.phase == PhaseAllocation.threePhase
          ? c.diversifiedKw / 3
          : (c.phase == PhaseAllocation.B ? c.diversifiedKw : 0.0);

      sheet.appendRow([
        TextCellValue(c.circuitId),
        TextCellValue(c.title),
        IntCellValue(c.qty),
        DoubleCellValue(c.ratedPowerW),
        DoubleCellValue(double.parse(c.connectedLoadKw.toStringAsFixed(3))),
        DoubleCellValue(double.parse(c.diversifiedKw.toStringAsFixed(3))),
        DoubleCellValue(c.pf),
        TextCellValue(c.phase == PhaseAllocation.threePhase ? '3-Phase' : c.phase.name),
        DoubleCellValue(double.parse(rLoad.toStringAsFixed(3))),
        DoubleCellValue(double.parse(yLoad.toStringAsFixed(3))),
        DoubleCellValue(double.parse(bLoad.toStringAsFixed(3))),
        DoubleCellValue(double.parse(c.estimatedCurrentA.toStringAsFixed(2))),
      ]);
    }

    // صف الإجماليات
    sheet.appendRow([
      TextCellValue('TOTAL'),
      TextCellValue(panel.name),
      TextCellValue('-'),
      TextCellValue('-'),
      TextCellValue('-'),
      DoubleCellValue(double.parse(
          (balanceReport.loadRKw + balanceReport.loadYKw + balanceReport.loadBKw)
              .toStringAsFixed(2))),
      TextCellValue('-'),
      TextCellValue('Unbalance: ${balanceReport.unbalancePercent.toStringAsFixed(1)}%'),
      DoubleCellValue(double.parse(balanceReport.loadRKw.toStringAsFixed(2))),
      DoubleCellValue(double.parse(balanceReport.loadYKw.toStringAsFixed(2))),
      DoubleCellValue(double.parse(balanceReport.loadBKw.toStringAsFixed(2))),
      DoubleCellValue(double.parse(balanceReport.averagePhaseCurrentAmps.toStringAsFixed(1))),
    ]);

    final fileBytes = excel.save();
    if (fileBytes != null) {
      await Printing.sharePdf(
        bytes: Uint8List.fromList(fileBytes),
        filename: '${panel.name}_Load_Schedule.xlsx',
      );
    }
  }
}
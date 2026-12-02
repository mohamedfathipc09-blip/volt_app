import 'dart:typed_data';
import 'package:excel/excel.dart' as ex;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';

class EngineeringProjectModel {
  final String id;
  final String name;
  final String client;
  final String location;
  final String standard;
  final double totalLoadKw;
  final String mainCableSpec;
  final String mainBreakerSpec;
  final String motorsSummary;
  final String transformerSpec;
  final String panelsSummary;
  final String notes;
  final String updatedAt;

  const EngineeringProjectModel({
    required this.id,
    required this.name,
    required this.client,
    required this.location,
    required this.standard,
    required this.totalLoadKw,
    required this.mainCableSpec,
    required this.mainBreakerSpec,
    required this.motorsSummary,
    required this.transformerSpec,
    required this.panelsSummary,
    required this.notes,
    required this.updatedAt,
  });

  EngineeringProjectModel copyWith({
    String? id,
    String? name,
    String? client,
    String? location,
    String? standard,
    double? totalLoadKw,
    String? mainCableSpec,
    String? mainBreakerSpec,
    String? motorsSummary,
    String? transformerSpec,
    String? panelsSummary,
    String? notes,
    String? updatedAt,
  }) {
    return EngineeringProjectModel(
      id: id ?? this.id,
      name: name ?? this.name,
      client: client ?? this.client,
      location: location ?? this.location,
      standard: standard ?? this.standard,
      totalLoadKw: totalLoadKw ?? this.totalLoadKw,
      mainCableSpec: mainCableSpec ?? this.mainCableSpec,
      mainBreakerSpec: mainBreakerSpec ?? this.mainBreakerSpec,
      motorsSummary: motorsSummary ?? this.motorsSummary,
      transformerSpec: transformerSpec ?? this.transformerSpec,
      panelsSummary: panelsSummary ?? this.panelsSummary,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  final List<EngineeringProjectModel> _projects = [];

  void _duplicateProject(EngineeringProjectModel p, bool isAr) {
    setState(() {
      _projects.insert(
        0,
        p.copyWith(
          id: 'PRJ-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}',
          name: '${p.name} (${AppStrings.tr(isAr, "نسخة", "Copy")})',
          updatedAt: DateTime.now().toString().substring(0, 10),
        ),
      );
    });
  }

  void _deleteProject(String id) {
    setState(() => _projects.removeWhere((p) => p.id == id));
  }

  Future<void> _exportProjectPdfReport(EngineeringProjectModel p) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'VOLT - COMPREHENSIVE ELECTRICAL ENGINEERING PROJECT REPORT',
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue900,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              'Project ID: ${p.id}  |  Standard: ${p.standard}  |  Date: ${p.updatedAt}',
            ),
            pw.Divider(height: 20),
            pw.TableHelper.fromTextArray(
              headers: [
                'Engineering Section',
                'Approved Specification / Calculation Summary',
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.blueGrey900,
              ),
              cellAlignment: pw.Alignment.centerLeft,
              data: [
                ['Project Name', p.name],
                ['Client & Location', '${p.client} - ${p.location}'],
                ['Total Diversified Load', '${p.totalLoadKw.toStringAsFixed(1)} kW'],
                ['Transformer Sizing', p.transformerSpec],
                ['Main Cables & PE', p.mainCableSpec],
                ['Main & Feeder Breakers', p.mainBreakerSpec],
                ['Motors & Starters', p.motorsSummary],
                ['Distribution Panels', p.panelsSummary],
                ['Engineering Notes', p.notes],
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Disclaimer: Generated by VOLT Engineering Platform. Subject to site verification and approval by a licensed professional electrical engineer.',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) async => doc.save(),
      name: '${p.id}_Engineering_Report.pdf',
    );
  }

  Future<void> _exportProjectExcel(EngineeringProjectModel p) async {
    final excel = ex.Excel.createExcel();
    final sheet = excel['Project_Summary'];
    excel.setDefaultSheet('Project_Summary');

    sheet.appendRow([ex.TextCellValue('Parameter'), ex.TextCellValue('Value')]);
    sheet.appendRow([ex.TextCellValue('Project ID'), ex.TextCellValue(p.id)]);
    sheet.appendRow([ex.TextCellValue('Project Name'), ex.TextCellValue(p.name)]);
    sheet.appendRow([ex.TextCellValue('Client'), ex.TextCellValue(p.client)]);
    sheet.appendRow([ex.TextCellValue('Location'), ex.TextCellValue(p.location)]);
    sheet.appendRow([ex.TextCellValue('Standard'), ex.TextCellValue(p.standard)]);
    sheet.appendRow([
      ex.TextCellValue('Total Load (kW)'),
      ex.DoubleCellValue(p.totalLoadKw),
    ]);
    sheet.appendRow([
      ex.TextCellValue('Main Cable'),
      ex.TextCellValue(p.mainCableSpec),
    ]);
    sheet.appendRow([
      ex.TextCellValue('Protection Breakers'),
      ex.TextCellValue(p.mainBreakerSpec),
    ]);
    sheet.appendRow([ex.TextCellValue('Motors'), ex.TextCellValue(p.motorsSummary)]);
    sheet.appendRow([
      ex.TextCellValue('Transformer'),
      ex.TextCellValue(p.transformerSpec),
    ]);
    sheet.appendRow([ex.TextCellValue('Panels'), ex.TextCellValue(p.panelsSummary)]);
    sheet.appendRow([ex.TextCellValue('Notes'), ex.TextCellValue(p.notes)]);

    final bytes = excel.save();
    if (bytes != null) {
      await Printing.sharePdf(
        bytes: Uint8List.fromList(bytes),
        filename: '${p.id}_Engineering_Data.xlsx',
      );
    }
  }

  void _openProjectEditorDialog({
    EngineeringProjectModel? existing,
    required bool isAr,
  }) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final clientCtrl = TextEditingController(text: existing?.client ?? '');
    final locCtrl = TextEditingController(text: existing?.location ?? '');
    final loadCtrl = TextEditingController(
      text: existing != null && existing.totalLoadKw > 0
          ? existing.totalLoadKw.toString()
          : '',
    );
    final cableCtrl = TextEditingController(text: existing?.mainCableSpec ?? '');
    final breakerCtrl = TextEditingController(
      text: existing?.mainBreakerSpec ?? '',
    );
    final motorsCtrl = TextEditingController(
      text: existing?.motorsSummary ?? '',
    );
    final trCtrl = TextEditingController(text: existing?.transformerSpec ?? '');
    final panelsCtrl = TextEditingController(
      text: existing?.panelsSummary ?? '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null
              ? AppStrings.tr(isAr, 'إنشاء مشروع هندسي جديد', 'Create New Project')
              : AppStrings.tr(isAr, 'تعديل بيانات المشروع', 'Edit Project'),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(isAr, 'اسم المشروع', 'Project Name'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: clientCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(isAr, 'العميل / المالك', 'Client'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: locCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(isAr, 'الموقع', 'Location'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: loadCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: AppStrings.tr(
                    isAr,
                    'إجمالي الأحمال (kW)',
                    'Total Load (kW)',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: cableCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(
                    isAr,
                    'الكابلات الرئيسية',
                    'Main Cables',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: breakerCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(
                    isAr,
                    'القواطع والحمايات',
                    'Breakers',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: motorsCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(isAr, 'المحركات', 'Motors'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: trCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(isAr, 'المحولات', 'Transformer'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: panelsCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(
                    isAr,
                    'لوحات التوزيع',
                    'Distribution Panels',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(
                    isAr,
                    'ملاحظات هندسية',
                    'Engineering Notes',
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppStrings.tr(isAr, 'إلغاء', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              final std = ref.read(appSettingsProvider).activeStandard;
              final newProj = EngineeringProjectModel(
                id: existing?.id ??
                    'PRJ-${DateTime.now().millisecondsSinceEpoch.toString().substring(9)}',
                name: nameCtrl.text.trim(),
                client: clientCtrl.text.trim(),
                location: locCtrl.text.trim(),
                standard: std,
                totalLoadKw: double.tryParse(loadCtrl.text.trim()) ?? 0.0,
                mainCableSpec: cableCtrl.text.trim(),
                mainBreakerSpec: breakerCtrl.text.trim(),
                motorsSummary: motorsCtrl.text.trim(),
                transformerSpec: trCtrl.text.trim(),
                panelsSummary: panelsCtrl.text.trim(),
                notes: notesCtrl.text.trim(),
                updatedAt: DateTime.now().toString().substring(0, 10),
              );

              setState(() {
                if (existing == null) {
                  _projects.insert(0, newProj);
                } else {
                  final idx = _projects.indexWhere(
                    (element) => element.id == existing.id,
                  );
                  if (idx != -1) _projects[idx] = newProj;
                }
              });
              Navigator.pop(ctx);
            },
            child: Text(AppStrings.tr(isAr, 'حفظ المشروع', 'Save Project')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'مشاريعي والتقارير الهندسية (${_projects.length})',
            'My Engineering Projects & Reports (${_projects.length})',
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.electricCyan,
        foregroundColor: AppColors.carbonBlack,
        onPressed: () => _openProjectEditorDialog(isAr: isAr),
        icon: const Icon(Icons.add),
        label: Text(
          AppStrings.tr(isAr, 'مشروع جديد', 'New Project'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _projects.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.folder_open_outlined,
                      size: 56,
                      color: AppColors.textSecondaryDark,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      AppStrings.tr(
                        isAr,
                        'لا توجد مشاريع مسجلة حالياً.',
                        'No projects saved yet.',
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.tr(
                        isAr,
                        'اضغط على "مشروع جديد" لإنشاء أول مشروع هندسي.',
                        'Tap "New Project" to create your first engineering project.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 85),
              itemCount: _projects.length,
              itemBuilder: (context, index) {
                final p = _projects[index];
                final subtitleParts = [
                  if (p.client.isNotEmpty) p.client,
                  if (p.location.isNotEmpty) p.location,
                ];

                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.electricCyan.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${p.id} • ${p.standard}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.electricCyan,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  tooltip: AppStrings.tr(isAr, 'تعديل', 'Edit'),
                                  icon: const Icon(Icons.edit_outlined, size: 20),
                                  onPressed: () => _openProjectEditorDialog(
                                    existing: p,
                                    isAr: isAr,
                                  ),
                                ),
                                IconButton(
                                  tooltip: AppStrings.tr(
                                    isAr,
                                    'نسخ المشروع',
                                    'Duplicate',
                                  ),
                                  icon: const Icon(Icons.copy_outlined, size: 20),
                                  onPressed: () => _duplicateProject(p, isAr),
                                ),
                                IconButton(
                                  tooltip: AppStrings.tr(isAr, 'حذف', 'Delete'),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.statusDanger,
                                    size: 20,
                                  ),
                                  onPressed: () => _deleteProject(p.id),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          p.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (subtitleParts.isNotEmpty)
                          Text(
                            subtitleParts.join(' | '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondaryDark,
                            ),
                          ),
                        const Divider(height: 20),
                        if (p.totalLoadKw > 0)
                          _specLine(
                            AppStrings.tr(isAr, 'الأحمال الكلية:', 'Total Load:'),
                            '${p.totalLoadKw.toStringAsFixed(1)} kW',
                          ),
                        if (p.transformerSpec.isNotEmpty)
                          _specLine(
                            AppStrings.tr(isAr, 'المحول:', 'Transformer:'),
                            p.transformerSpec,
                          ),
                        if (p.mainCableSpec.isNotEmpty)
                          _specLine(
                            AppStrings.tr(isAr, 'الكابلات:', 'Cables:'),
                            p.mainCableSpec,
                          ),
                        if (p.mainBreakerSpec.isNotEmpty)
                          _specLine(
                            AppStrings.tr(isAr, 'القواطع:', 'Breakers:'),
                            p.mainBreakerSpec,
                          ),
                        if (p.motorsSummary.isNotEmpty)
                          _specLine(
                            AppStrings.tr(isAr, 'المحركات:', 'Motors:'),
                            p.motorsSummary,
                          ),
                        if (p.panelsSummary.isNotEmpty)
                          _specLine(
                            AppStrings.tr(isAr, 'لوحات التوزيع:', 'Panels:'),
                            p.panelsSummary,
                          ),
                        if (p.notes.isNotEmpty)
                          _specLine(
                            AppStrings.tr(isAr, 'ملاحظات:', 'Notes:'),
                            p.notes,
                          ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _exportProjectPdfReport(p),
                                icon: const Icon(
                                  Icons.picture_as_pdf_outlined,
                                  color: AppColors.electricCyan,
                                ),
                                label: Text(
                                  AppStrings.tr(isAr, 'تقرير PDF', 'PDF Report'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _exportProjectExcel(p),
                                icon: const Icon(
                                  Icons.table_view_outlined,
                                  color: AppColors.statusSafe,
                                ),
                                label: Text(
                                  AppStrings.tr(
                                    isAr,
                                    'تصدير Excel',
                                    'Export Excel',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _specLine(String label, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondaryDark,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(val, style: const TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}
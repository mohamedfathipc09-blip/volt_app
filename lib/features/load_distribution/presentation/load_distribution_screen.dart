import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/export_service.dart';
import '../../../engineering_engine/calculators/phase_balancing_engine.dart';
import '../../../engineering_engine/models/project_load_models.dart';

class LoadDistributionScreen extends ConsumerStatefulWidget {
  const LoadDistributionScreen({super.key});

  @override
  ConsumerState<LoadDistributionScreen> createState() =>
      _LoadDistributionScreenState();
}

class _LoadDistributionScreenState
    extends ConsumerState<LoadDistributionScreen> {
  late List<DistributionPanelModel> _panels;
  int _selectedPanelIndex = 0;

  @override
  void initState() {
    super.initState();
    _panels = [
      const DistributionPanelModel(
        id: 'panel_mdb_1',
        projectId: 'proj_1',
        type: PanelType.mdb,
        name: 'MDB-01 (اللوحة الرئيسية)',
        circuits: [],
      ),
    ];
  }

  DistributionPanelModel get _currentPanel => _panels[_selectedPanelIndex];

  void _updateCurrentPanelCircuits(List<LoadItemModel> updatedCircuits) {
    setState(() {
      _panels[_selectedPanelIndex] = DistributionPanelModel(
        id: _currentPanel.id,
        projectId: _currentPanel.projectId,
        parentPanelId: _currentPanel.parentPanelId,
        type: _currentPanel.type,
        name: _currentPanel.name,
        lineToLineVoltage: _currentPanel.lineToLineVoltage,
        lineToNeutralVoltage: _currentPanel.lineToNeutralVoltage,
        panelDiversityFactor: _currentPanel.panelDiversityFactor,
        circuits: updatedCircuits,
      );
    });
  }

  void _changeCircuitPhase(String id, PhaseAllocation newPhase) {
    final updated = _currentPanel.circuits.map((c) {
      if (c.id == id) {
        return c.copyWith(phase: newPhase);
      }
      return c;
    }).toList();
    _updateCurrentPanelCircuits(updated);
  }

  void _applyAutoBalance(PhaseBalanceReport report, bool isAr) {
    _updateCurrentPanelCircuits(report.optimizedCircuits);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.statusSafe,
        content: Text(
          AppStrings.tr(
            isAr,
            'تم إعادة توزيع الأحمال تلقائياً وتخفيض عدم الاتزان إلى ${report.optimizedUnbalancePercent.toStringAsFixed(1)}%',
            'Loads auto-balanced! Unbalance reduced to ${report.optimizedUnbalancePercent.toStringAsFixed(1)}%',
          ),
          style: const TextStyle(
            color: AppColors.carbonBlack,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _showAddPanelDialog(bool isAr) {
    final nameCtrl = TextEditingController();
    PanelType selectedType = PanelType.db;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            AppStrings.tr(
                isAr, 'إنشاء لوحة توزيع جديدة', 'Create Distribution Panel'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<PanelType>(
                initialValue: selectedType,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(isAr, 'نوع اللوحة', 'Panel Category'),
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: const [
                  DropdownMenuItem(value: PanelType.mdb, child: Text('MDB - Main Distribution Board')),
                  DropdownMenuItem(value: PanelType.smdb, child: Text('SMDB - Sub-Main Board')),
                  DropdownMenuItem(value: PanelType.db, child: Text('Lighting DB - لوحة إنارة')),
                  DropdownMenuItem(value: PanelType.powerDb, child: Text('Power DB - لوحة قوى')),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedType = v);
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.tr(isAr, 'اسم اللوحة (مثال: DB-1F)', 'Panel Name (e.g. DB-1F)'),
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppStrings.tr(isAr, 'إلغاء', 'Cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                setState(() {
                  _panels.add(
                    DistributionPanelModel(
                      id: 'panel_${DateTime.now().millisecondsSinceEpoch}',
                      projectId: 'proj_1',
                      parentPanelId: _currentPanel.id,
                      type: selectedType,
                      name: nameCtrl.text.trim(),
                      circuits: const [],
                    ),
                  );
                  _selectedPanelIndex = _panels.length - 1;
                });
                Navigator.pop(ctx);
              },
              child: Text(AppStrings.tr(isAr, 'إنشاء اللوحة', 'Create')),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCircuitDialog(bool isAr) {
    final titleCtrl = TextEditingController();
    final powerWCtrl = TextEditingController(text: '2000');
    final qtyCtrl = TextEditingController(text: '1');
    final pfCtrl = TextEditingController(text: '0.85');
    PhaseAllocation selectedPhase = PhaseAllocation.R;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            AppStrings.tr(isAr, 'إضافة دائرة كهربائية للوحة', 'Add Circuit to Current Panel'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: AppStrings.tr(isAr, 'وصف الدائرة الكهربائية', 'Circuit Description'),
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: powerWCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: AppStrings.tr(isAr, 'القدرة (W)', 'Unit Power (W)'),
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: AppStrings.tr(isAr, 'العدد', 'Qty'),
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: pfCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'PF (cos φ)',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<PhaseAllocation>(
                        initialValue: selectedPhase,
                        decoration: InputDecoration(
                          labelText: AppStrings.tr(isAr, 'الفازة', 'Phase'),
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        items: const [
                          DropdownMenuItem(value: PhaseAllocation.R, child: Text('Phase R')),
                          DropdownMenuItem(value: PhaseAllocation.Y, child: Text('Phase Y')),
                          DropdownMenuItem(value: PhaseAllocation.B, child: Text('Phase B')),
                          DropdownMenuItem(value: PhaseAllocation.threePhase, child: Text('3-Phase (R-Y-B)')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => selectedPhase = v);
                          }
                        },
                      ),
                    ),
                  ],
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
                final pW = double.tryParse(powerWCtrl.text.trim()) ?? 1000.0;
                final q = int.tryParse(qtyCtrl.text.trim()) ?? 1;
                final pf = (double.tryParse(pfCtrl.text.trim()) ?? 0.85).clamp(0.1, 1.0);
                final nextNum = _currentPanel.circuits.length + 1;

                final newCircuit = LoadItemModel(
                  id: 'ckt_${DateTime.now().millisecondsSinceEpoch}',
                  circuitId: 'C$nextNum',
                  deviceTypeId: 'custom',
                  title: titleCtrl.text.trim().isEmpty ? 'Circuit C$nextNum' : titleCtrl.text.trim(),
                  qty: q,
                  ratedPowerW: pW,
                  voltage: selectedPhase == PhaseAllocation.threePhase ? 400 : 230,
                  pf: pf,
                  demandFactor: 1.0,
                  diversityFactor: 1.0,
                  loadFactor: 0.8,
                  hoursPerDay: 8,
                  phase: selectedPhase,
                );

                _updateCurrentPanelCircuits([..._currentPanel.circuits, newCircuit]);
                Navigator.pop(ctx);
              },
              child: Text(AppStrings.tr(isAr, 'إضافة الدائرة', 'Add Circuit')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;
    final balanceReport = PhaseBalancingEngine.analyzeAndOptimize(_currentPanel);
    final bool hasCircuits = _currentPanel.circuits.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'توزيع الأحمال وموازنة الفازات',
            'Electrical Distribution & Phase Balancing',
          ),
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.tr(isAr, 'تصدير PDF', 'Export PDF'),
            icon: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.electricCyan),
            onPressed: hasCircuits ? () => ExportService.exportLoadSchedulePdf(
              panel: _currentPanel,
              balanceReport: balanceReport,
              standardUsed: settings.activeStandard,
            ) : null,
          ),
          IconButton(
            tooltip: AppStrings.tr(isAr, 'تصدير Excel', 'Export Excel'),
            icon: const Icon(Icons.table_view_outlined, color: AppColors.statusSafe),
            onPressed: hasCircuits ? () => ExportService.exportLoadScheduleExcel(
              panel: _currentPanel,
              balanceReport: balanceReport,
            ) : null,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. شريط اختيار وإدارة اللوحات
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          AppStrings.tr(
                            isAr,
                            'المخطط الشجري للوحات التوزيع:',
                            'Distribution Boards Hierarchy:',
                          ),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.electricCyan,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _showAddPanelDialog(isAr),
                        icon: const Icon(Icons.add_box_outlined, size: 18),
                        label: Text(AppStrings.tr(isAr, 'لوحة جديدة', 'New Panel')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _panels.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final p = entry.value;
                      final isSelected = idx == _selectedPanelIndex;
                      return ChoiceChip(
                        selected: isSelected,
                        selectedColor: AppColors.electricCyan.withValues(alpha: 0.25),
                        label: Text(
                          '${p.typeCode}: ${p.name}',
                          style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                        ),
                        onSelected: (_) => setState(() => _selectedPanelIndex = idx),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // عرض رسالة "لا توجد أحمال" عند عدم وجود دوائر
          if (!hasCircuits)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 60, color: AppColors.electricCyan.withValues(alpha: 0.5)),
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.tr(isAr, 'لا توجد أحمال مسجلة في هذه اللوحة حالياً', 'No loads registered in this panel yet'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.tr(isAr, 'أضف دوائر جديدة لعرض تحليل الفازات والاتزان', 'Add new circuits to view phase analysis'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondaryLight),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            _buildPhaseBalanceCard(balanceReport, isAr),
            const SizedBox(height: 12),
            if (balanceReport.suggestions.isNotEmpty &&
                balanceReport.optimizedUnbalancePercent < balanceReport.unbalancePercent)
              _buildOptimizationSuggestionCard(balanceReport, isAr),
          ],

          // 4. جدول الأحمال التفاعلي
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          AppStrings.tr(
                            isAr,
                            'جدول الدوائر وتوزيع الفازات:',
                            'Interactive Circuit Load Schedule:',
                          ),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.electricCyan,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.electricCyan,
                          foregroundColor: AppColors.carbonBlack,
                        ),
                        onPressed: () => _showAddCircuitDialog(isAr),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(
                          AppStrings.tr(isAr, 'إضافة دائرة', 'Add Circuit'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  if (hasCircuits)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(AppColors.surfaceNavy),
                        columnSpacing: 20,
                        columns: [
                          DataColumn(label: Text(AppStrings.tr(isAr, 'رقم', 'Ckt'), style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text(AppStrings.tr(isAr, 'وصف الدائرة', 'Circuit'), style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text(AppStrings.tr(isAr, 'الحمل (kW)', 'Load (kW)'), style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text(AppStrings.tr(isAr, 'التيار (A)', 'Current (A)'), style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text(AppStrings.tr(isAr, 'الفازة', 'Phase'), style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text(AppStrings.tr(isAr, 'حذف', 'Remove'), style: const TextStyle(fontWeight: FontWeight.bold))),
                        ],
                        rows: _currentPanel.circuits.map((c) {
                          return DataRow(
                            cells: [
                              DataCell(Text(c.circuitId, style: const TextStyle(fontWeight: FontWeight.bold))),
                              DataCell(Text('${c.title} (×${c.qty})')),
                              DataCell(Text('${c.diversifiedKw.toStringAsFixed(2)} kW')),
                              DataCell(Text('${c.estimatedCurrentA.toStringAsFixed(1)} A')),
                              DataCell(
                                DropdownButton<PhaseAllocation>(
                                  value: c.phase,
                                  underline: const SizedBox.shrink(),
                                  items: const [
                                    DropdownMenuItem(value: PhaseAllocation.R, child: Text('Phase R', style: TextStyle(color: AppColors.phaseRed, fontWeight: FontWeight.bold))),
                                    DropdownMenuItem(value: PhaseAllocation.Y, child: Text('Phase Y', style: TextStyle(color: AppColors.phaseYellow, fontWeight: FontWeight.bold))),
                                    DropdownMenuItem(value: PhaseAllocation.B, child: Text('Phase B', style: TextStyle(color: AppColors.phaseBlue, fontWeight: FontWeight.bold))),
                                    DropdownMenuItem(value: PhaseAllocation.threePhase, child: Text('3Φ', style: TextStyle(color: AppColors.electricCyan, fontWeight: FontWeight.bold))),
                                  ],
                                  onChanged: (newPhase) {
                                    if (newPhase != null) {
                                      _changeCircuitPhase(c.id, newPhase);
                                    }
                                  },
                                ),
                              ),
                              DataCell(
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AppColors.statusDanger, size: 20),
                                  onPressed: () {
                                    final filtered = _currentPanel.circuits.where((item) => item.id != c.id).toList();
                                    _updateCurrentPanelCircuits(filtered);
                                  },
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    )
                  else
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          AppStrings.tr(isAr, 'لا توجد دوائر مسجلة بعد', 'No circuits registered yet'),
                          style: const TextStyle(color: AppColors.textSecondaryLight),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseBalanceCard(PhaseBalanceReport r, bool isAr) {
    final maxCurrent = [r.currentRAmps, r.currentYAmps, r.currentBAmps, 1.0].reduce((a, b) => a > b ? a : b);
    final statusColor = r.isCompliant ? AppColors.statusSafe : AppColors.statusDanger;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    AppStrings.tr(isAr, 'تحليل أحمال وتيارات الفازات (R / Y / B):', 'Phase Loads & Currents Analysis (R / Y / B):'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor),
                  ),
                  child: Text(
                    '${AppStrings.tr(isAr, 'عدم الاتزان:', 'Unbalance:')} ${r.unbalancePercent.toStringAsFixed(1)}%',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: statusColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _phaseBarRow(label: 'Phase R (L1)', kw: r.loadRKw, amps: r.currentRAmps, ratio: r.currentRAmps / maxCurrent, color: AppColors.phaseRed),
            const SizedBox(height: 10),
            _phaseBarRow(label: 'Phase Y (L2)', kw: r.loadYKw, amps: r.currentYAmps, ratio: r.currentYAmps / maxCurrent, color: AppColors.phaseYellow),
            const SizedBox(height: 10),
            _phaseBarRow(label: 'Phase B (L3)', kw: r.loadBKw, amps: r.currentBAmps, ratio: r.currentBAmps / maxCurrent, color: AppColors.phaseBlue),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${AppStrings.tr(isAr, 'متوسط تيار الفازة:', 'Avg Phase Current:')} ${r.averagePhaseCurrentAmps.toStringAsFixed(1)} A',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondaryDark),
                ),
                Text(
                  '${AppStrings.tr(isAr, 'تيار خط التعادل (Neutral IN):', 'Neutral Current (IN):')} ${r.neutralCurrentAmps.toStringAsFixed(1)} A',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.electricCyan),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _phaseBarRow({required String label, required double kw, required double amps, required double ratio, required Color color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
            Text('${kw.toStringAsFixed(2)} kW  |  ${amps.toStringAsFixed(1)} A', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 10,
            backgroundColor: AppColors.surfaceNavy,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildOptimizationSuggestionCard(PhaseBalanceReport r, bool isAr) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.statusWarning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.statusWarning),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_fix_high, color: AppColors.statusWarning),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.tr(
                    isAr,
                    'اقتراح المحرك الهندسي لموازنة الفازات (يخفض عدم الاتزان من ${r.unbalancePercent.toStringAsFixed(1)}% إلى ${r.optimizedUnbalancePercent.toStringAsFixed(1)}%):',
                    'Auto-Balance Suggestion (Reduces unbalance from ${r.unbalancePercent.toStringAsFixed(1)}% to ${r.optimizedUnbalancePercent.toStringAsFixed(1)}%):',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.statusWarning),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...r.suggestions.map(
            (s) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                '• ${s.circuitId} (${s.circuitTitle}): ${s.fromPhase.name} ➔ ${s.toPhase.name} (${s.loadKw.toStringAsFixed(2)} kW)',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.statusSafe,
                foregroundColor: AppColors.carbonBlack,
              ),
              onPressed: () => _applyAutoBalance(r, isAr),
              icon: const Icon(Icons.balance),
              label: Text(
                AppStrings.tr(isAr, 'تطبيق إعادة توزيع الفازات تلقائياً الآن', 'Apply Optimal Phase Redistribution Now'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
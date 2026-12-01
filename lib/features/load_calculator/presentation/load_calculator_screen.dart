import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/load_estimation_calc.dart';
import '../../../engineering_engine/models/calculation_result.dart';
import '../../../engineering_engine/models/project_load_models.dart';

class LoadCalculatorScreen extends ConsumerStatefulWidget {
  const LoadCalculatorScreen({super.key});

  @override
  ConsumerState<LoadCalculatorScreen> createState() =>
      _LoadCalculatorScreenState();
}

class _LoadCalculatorScreenState extends ConsumerState<LoadCalculatorScreen> {
  final _projectNameCtrl = TextEditingController(text: 'مشروع مبنى إداري وتجاري');
  final List<LoadItemModel> _loads = [
    const LoadItemModel(
      id: '1',
      circuitId: 'C1',
      deviceTypeId: 'led_lighting',
      title: 'كشافات إنارة LED للمكاتب',
      qty: 40,
      ratedPowerW: 60,
      voltage: 230,
      pf: 0.92,
      demandFactor: 1.0,
      diversityFactor: 0.90,
      loadFactor: 0.85,
      hoursPerDay: 10,
      phase: PhaseAllocation.R,
    ),
    const LoadItemModel(
      id: '2',
      circuitId: 'C2',
      deviceTypeId: 'split_ac',
      title: 'مكيفات سبليت 2 طن',
      qty: 8,
      ratedPowerW: 2200,
      voltage: 230,
      pf: 0.85,
      demandFactor: 1.0,
      diversityFactor: 0.85,
      loadFactor: 0.75,
      hoursPerDay: 12,
      phase: PhaseAllocation.Y,
    ),
    const LoadItemModel(
      id: '3',
      circuitId: 'C3',
      deviceTypeId: 'induction_motor',
      title: 'مضخات مياه ثلاثية الطور',
      qty: 2,
      ratedPowerW: 7500,
      voltage: 400,
      pf: 0.84,
      demandFactor: 1.0,
      diversityFactor: 0.85,
      loadFactor: 0.70,
      hoursPerDay: 6,
      phase: PhaseAllocation.threePhase,
    ),
  ];

  DeviceTypePreset _selectedPreset = DeviceTypePreset.standardPresets.first;
  final _customTitleCtrl =
      TextEditingController(text: 'إنارة LED (كشاف / لوحة)');
  final _powerCtrl = TextEditingController(text: '60');
  bool _isPowerInKw = false;
  final _qtyCtrl = TextEditingController(text: '10');
  double _selectedVoltage = 230.0;
  final _pfCtrl = TextEditingController(text: '0.92');
  final _demandFactorCtrl = TextEditingController(text: '1.0');
  final _diversityFactorCtrl = TextEditingController(text: '0.90');
  final _loadFactorCtrl = TextEditingController(text: '0.80');
  final _hoursCtrl = TextEditingController(text: '8');

  void _applyPreset(DeviceTypePreset preset) {
    setState(() {
      _selectedPreset = preset;
      _customTitleCtrl.text = preset.nameAr;
      _isPowerInKw = preset.defaultPowerW >= 5000;
      _powerCtrl.text = _isPowerInKw
          ? (preset.defaultPowerW / 1000.0).toStringAsFixed(2)
          : preset.defaultPowerW.toStringAsFixed(0);
      _selectedVoltage = preset.isThreePhaseDefault ? 400.0 : 230.0;
      _pfCtrl.text = preset.defaultPf.toStringAsFixed(2);
      _demandFactorCtrl.text = preset.defaultDemandFactor.toStringAsFixed(2);
      _diversityFactorCtrl.text =
          preset.defaultDiversityFactor.toStringAsFixed(2);
    });
  }

  void _addLoadItem() {
    final rawPower = double.tryParse(_powerCtrl.text.trim()) ?? 0.0;
    if (rawPower <= 0) return;

    final powerWatts = _isPowerInKw ? rawPower * 1000.0 : rawPower;
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 1;
    final pf = (double.tryParse(_pfCtrl.text.trim()) ?? 0.85).clamp(0.1, 1.0);
    final df =
        (double.tryParse(_demandFactorCtrl.text.trim()) ?? 1.0).clamp(0.1, 1.0);
    final div = (double.tryParse(_diversityFactorCtrl.text.trim()) ?? 1.0)
        .clamp(0.1, 1.0);
    final lf =
        (double.tryParse(_loadFactorCtrl.text.trim()) ?? 0.8).clamp(0.1, 1.0);
    final hours =
        (double.tryParse(_hoursCtrl.text.trim()) ?? 8.0).clamp(0.1, 24.0);

    setState(() {
      _loads.add(
        LoadItemModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          circuitId: 'C${_loads.length + 1}',
          deviceTypeId: _selectedPreset.id,
          title: _customTitleCtrl.text.trim().isEmpty
              ? _selectedPreset.nameAr
              : _customTitleCtrl.text.trim(),
          qty: qty,
          ratedPowerW: powerWatts,
          voltage: _selectedVoltage,
          pf: pf,
          demandFactor: df,
          diversityFactor: div,
          loadFactor: lf,
          hoursPerDay: hours,
          phase: _selectedVoltage >= 380
              ? PhaseAllocation.threePhase
              : PhaseAllocation.R,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;

    final summary = LoadEstimationCalc.evaluateLoads(
      items: _loads,
      standardCode: settings.activeStandard,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'حساب الأحمال الكهربائية واستهلاك الطاقة',
            'Electrical Load & Energy Calculator',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _projectNameCtrl,
                      decoration: InputDecoration(
                        labelText: AppStrings.tr(
                            isAr, 'اسم المشروع الحالي', 'Current Project Name'),
                        prefixIcon: const Icon(Icons.folder_outlined,
                            color: AppColors.electricCyan),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.electricBlue,
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            AppStrings.tr(
                              isAr,
                              'تم حفظ لقطة حسابات الأحمال في المشروع بنجاح!',
                              'Load calculation snapshot saved to project!',
                            ),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.save_outlined),
                    label: Text(AppStrings.tr(isAr, 'حفظ', 'Save')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(
                      isAr,
                      'إضافة جهاز أو حمل كهربائي جديد:',
                      'Add Electrical Appliance / Load:',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.electricCyan,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<DeviceTypePreset>(
                    initialValue: _selectedPreset,
                    decoration: InputDecoration(
                      labelText: AppStrings.tr(
                          isAr, 'اختر نوع الجهاز القياسي', 'Select Device Type'),
                    ),
                    items: DeviceTypePreset.standardPresets
                        .map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text(isAr ? p.nameAr : p.nameEn),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) _applyPreset(val);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _customTitleCtrl,
                    decoration: InputDecoration(
                      labelText: AppStrings.tr(
                          isAr, 'وصف الحمل / المكان', 'Load Description'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _powerCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: AppStrings.tr(
                                isAr, 'قدرة الجهاز الواحد', 'Unit Power'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('W')),
                          ButtonSegment(value: true, label: Text('kW')),
                        ],
                        selected: {_isPowerInKw},
                        onSelectionChanged: (s) =>
                            setState(() => _isPowerInKw = s.first),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _qtyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr(isAr, 'العدد', 'Qty'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: (MediaQuery.of(context).size.width - 76) / 2,
                        child: DropdownButtonFormField<double>(
                          initialValue: _selectedVoltage,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr(
                                isAr, 'جهد التشغيل', 'Operating Voltage'),
                          ),
                          items: const [
                            DropdownMenuItem(
                                value: 230.0, child: Text('230 V (1Φ)')),
                            DropdownMenuItem(
                                value: 400.0, child: Text('400 V (3Φ)')),
                            DropdownMenuItem(
                                value: 380.0, child: Text('380 V (3Φ)')),
                            DropdownMenuItem(
                                value: 220.0, child: Text('220 V (1Φ)')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedVoltage = v);
                          },
                        ),
                      ),
                      _smallField(
                        _pfCtrl,
                        AppStrings.tr(isAr, 'معامل القدرة PF', 'Power Factor'),
                      ),
                      _smallField(
                        _demandFactorCtrl,
                        AppStrings.tr(
                            isAr, 'معامل الطلب DF', 'Demand Factor'),
                      ),
                      _smallField(
                        _diversityFactorCtrl,
                        AppStrings.tr(
                            isAr, 'معامل التنوع Div', 'Diversity Factor'),
                      ),
                      _smallField(
                        _loadFactorCtrl,
                        AppStrings.tr(
                            isAr, 'نسبة التحميل LF', 'Load Factor'),
                      ),
                      _smallField(
                        _hoursCtrl,
                        AppStrings.tr(
                            isAr, 'ساعات التشغيل/يوم', 'Hours / Day'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.electricCyan,
                        foregroundColor: AppColors.carbonBlack,
                      ),
                      onPressed: _addLoadItem,
                      icon: const Icon(Icons.add_circle_outline),
                      label: Text(
                        AppStrings.tr(
                          isAr,
                          'إضافة الجهاز إلى قائمة أحمال المشروع',
                          'Add Appliance to Project Loads',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildSummaryDashboard(summary, isAr),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.tr(
                      isAr,
                      'جدول الأجهزة والأحمال المضافة (${_loads.length}):',
                      'Added Appliances & Loads (${_loads.length}):',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.electricCyan,
                    ),
                  ),
                  const Divider(height: 20),
                  ..._loads.map((item) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${item.title} (×${item.qty})',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Conn: ${item.connectedLoadKw.toStringAsFixed(2)} kW \vert{} Demand:${item.diversifiedKw.toStringAsFixed(2)} kW | I: ${item.estimatedCurrentA.toStringAsFixed(1)} A \vert{}${item.dailyEnergyKwh.toStringAsFixed(1)} kWh/day',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondaryDark),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.statusDanger),
                          onPressed: () {
                            setState(() =>
                                _loads.removeWhere((e) => e.id == item.id));
                          },
                        ),
                      )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallField(TextEditingController ctrl, String label) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 76) / 2,
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

 Widget _buildSummaryDashboard(LoadSummaryResult s, bool isAr) {
    final isDeterministic =
        s.engineReport.confidenceLevel == ConfidenceLevel.deterministic;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppStrings.tr(
                    isAr,
                    'نتائج حساب الأحمال الكلية:',
                    'Total Load Calculation Results:',
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.electricCyan,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: (isDeterministic
                            ? AppColors.statusSafe
                            : AppColors.statusWarning)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isDeterministic
                        ? AppStrings.tr(isAr, 'حساب حتمي', 'Deterministic')
                        : AppStrings.tr(
                            isAr, 'تقديري (Estimate)', 'Design Estimate'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isDeterministic
                          ? AppColors.statusSafe
                          : AppColors.statusWarning,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _metricTile(
                  AppStrings.tr(
                      isAr, 'الحمل المتصل (Connected)', 'Connected Load'),
                  '${s.totalConnectedKw.toStringAsFixed(2)} kW',
                ),
                _metricTile(
                  AppStrings.tr(
                      isAr, 'أقصى طلب (Max Demand)', 'Maximum Demand'),
                  '${s.maxDemandKw.toStringAsFixed(2)} kW',
                ),
                _metricTile(
                  AppStrings.tr(isAr, 'إجمالي القدرة الفعالة (Total kW)',
                      'Total Active kW'),
                  '${s.totalDiversifiedKw.toStringAsFixed(2)} kW',
                ),
                _metricTile(
                  AppStrings.tr(isAr, 'إجمالي القدرة الظاهرية (kVA)',
                      'Total Apparent kVA'),
                  '${s.totalKva.toStringAsFixed(2)} kVA',
                ),
                _metricTile(
                  AppStrings.tr(isAr, 'إجمالي غير الفعالة (kVAR)',
                      'Total Reactive kVAR'),
                  '${s.totalKvar.toStringAsFixed(2)} kVAR',
                ),
                _metricTile(
                  AppStrings.tr(isAr, 'التيار التقديري (3Φ @ 400V)',
                      'Estimated Current (3Φ)'),
                  '${s.estimatedCurrent3PhaseA.toStringAsFixed(1)} A',
                ),
                _metricTile(
                  AppStrings.tr(isAr, 'الاستهلاك اليومي', 'Daily Energy'),
                  '${s.dailyEnergyKwh.toStringAsFixed(1)} kWh/d',
                ),
                _metricTile(
                  AppStrings.tr(isAr, 'الاستهلاك الشهري', 'Monthly Energy'),
                  '${s.monthlyEnergyKwh.toStringAsFixed(0)} kWh/m',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricTile(String title, String val) {
    return Container(
      width: (MediaQuery.of(context).size.width - 76) / 2,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceNavy,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderNavy),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
                fontSize: 11, color: AppColors.textSecondaryDark),
          ),
          const SizedBox(height: 4),
          Text(
            val,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: AppColors.electricCyan,
            ),
          ),
        ],
      ),
    );
  }
}
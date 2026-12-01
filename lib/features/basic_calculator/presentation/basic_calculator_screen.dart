import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/unit_converter_util.dart';
import '../../../engineering_engine/calculators/general_electrical_calc.dart';
import '../../../engineering_engine/models/calculation_result.dart';

class BasicCalculatorScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const BasicCalculatorScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<BasicCalculatorScreen> createState() =>
      _BasicCalculatorScreenState();
}

class _BasicCalculatorScreenState extends ConsumerState<BasicCalculatorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // حالة الحاسبة الكهربائية الشاملة
  CircuitSystemType _systemType = CircuitSystemType.threePhaseAc;
  final _vCtrl = TextEditingController();
  final _iCtrl = TextEditingController();
  final _rCtrl = TextEditingController();
  final _pKwCtrl = TextEditingController();
  final _sKvaCtrl = TextEditingController();
  final _qKvarCtrl = TextEditingController();
  final _pfCtrl = TextEditingController(text: '0.85');
  final _freqCtrl = TextEditingController(text: '50');
  final _lMhCtrl = TextEditingController();
  final _cUfCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController(text: '8');

  CalculationResult? _calcResult;

  // حالة محول الوحدات
  String _selectedCategory = 'POWER';
  String _fromUnit = 'kW';
  String _toUnit = 'HP (Mechanical)';
  final _unitInputCtrl = TextEditingController(text: '30');
  double _convertedValue = 40.23;
  final _mm2SearchCtrl = TextEditingController(text: '16');

  static const Map<String, List<String>> _categoryUnits = {
    'POWER': ['kW', 'W', 'HP (Mechanical)', 'HP (Metric)', 'MW'],
    'VOLTAGE': ['V', 'kV', 'mV'],
    'CURRENT': ['A', 'mA', 'kA'],
    'RESISTANCE': ['Ω', 'kΩ', 'MΩ', 'mΩ'],
    'ENERGY': ['kWh', 'Wh', 'MWh', 'Joule (J)'],
    'FREQUENCY': ['Hz', 'kHz', 'MHz'],
    'LENGTH': ['m', 'mm', 'cm', 'km', 'ft (قدم)'],
    'TEMPERATURE': ['°C', '°F', 'K'],
  };

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    _recalculateUnit();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _vCtrl.dispose();
    _iCtrl.dispose();
    _rCtrl.dispose();
    _pKwCtrl.dispose();
    _sKvaCtrl.dispose();
    _qKvarCtrl.dispose();
    _pfCtrl.dispose();
    _freqCtrl.dispose();
    _lMhCtrl.dispose();
    _cUfCtrl.dispose();
    _hoursCtrl.dispose();
    _unitInputCtrl.dispose();
    _mm2SearchCtrl.dispose();
    super.dispose();
  }

  double? _parse(TextEditingController c) {
    final txt = c.text.trim();
    if (txt.isEmpty) return null;
    return double.tryParse(txt);
  }

  void _runElectricalCalculation() {
    FocusScope.of(context).unfocus();
    final input = ElectricalCalcInput(
      systemType: _systemType,
      voltageV: _parse(_vCtrl),
      currentA: _parse(_iCtrl),
      resistanceOhm: _parse(_rCtrl),
      activePowerKw: _parse(_pKwCtrl),
      apparentPowerKva: _parse(_sKvaCtrl),
      reactivePowerKvar: _parse(_qKvarCtrl),
      powerFactor: _parse(_pfCtrl),
      frequencyHz: _parse(_freqCtrl),
      inductanceMh: _parse(_lMhCtrl),
      capacitanceUf: _parse(_cUfCtrl),
      operatingHours: _parse(_hoursCtrl),
    );

    setState(() {
      _calcResult = GeneralElectricalCalc.solve(input);
    });
  }

  void _clearFields() {
    _vCtrl.clear();
    _iCtrl.clear();
    _rCtrl.clear();
    _pKwCtrl.clear();
    _sKvaCtrl.clear();
    _qKvarCtrl.clear();
    _lMhCtrl.clear();
    _cUfCtrl.clear();
    setState(() => _calcResult = null);
  }

  void _recalculateUnit() {
    final val = double.tryParse(_unitInputCtrl.text.trim()) ?? 0.0;
    setState(() {
      _convertedValue = UnitConverterUtil.convert(
        category: _selectedCategory,
        value: val,
        fromUnit: _fromUnit,
        toUnit: _toUnit,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'الحاسبة الكهربائية الشاملة',
            'Comprehensive Calculator',
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.electricCyan,
          labelColor: AppColors.electricCyan,
          tabs: [
            Tab(
              icon: const Icon(Icons.calculate_outlined),
              text: AppStrings.tr(isAr, 'الحاسبة', 'Solver'),
            ),
            Tab(
              icon: const Icon(Icons.swap_horiz_outlined),
              text: AppStrings.tr(isAr, 'محول الوحدات', 'Units'),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildElectricalSolverTab(isAr),
          _buildUnitConverterTab(isAr),
        ],
      ),
    );
  }

  // =========================================================================
  // التبويب الأول: الحاسبة الكهربائية الشاملة
  // =========================================================================
  Widget _buildElectricalSolverTab(bool isAr) {
    final isDc = _systemType == CircuitSystemType.dc;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // اختيار نوع الدائرة
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.tr(isAr, 'نظام الدائرة:', 'Circuit System:'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 10),
                SegmentedButton<CircuitSystemType>(
                  segments: [
                    ButtonSegment(
                      value: CircuitSystemType.threePhaseAc,
                      label: Text(AppStrings.tr(isAr, '3Φ AC', '3Φ AC')),
                      icon: const Icon(Icons.electric_meter_outlined, size: 18),
                    ),
                    ButtonSegment(
                      value: CircuitSystemType.singlePhaseAc,
                      label: Text(AppStrings.tr(isAr, '1Φ AC', '1Φ AC')),
                      icon: const Icon(Icons.power_outlined, size: 18),
                    ),
                    ButtonSegment(
                      value: CircuitSystemType.dc,
                      label: Text(AppStrings.tr(isAr, 'DC', 'DC')),
                      icon: const Icon(Icons.battery_charging_full, size: 18),
                    ),
                  ],
                  selected: {_systemType},
                  onSelectionChanged: (s) {
                    setState(() {
                      _systemType = s.first;
                      if (_systemType == CircuitSystemType.threePhaseAc && _vCtrl.text.isEmpty) {
                        _vCtrl.text = '400';
                      } else if (_systemType == CircuitSystemType.singlePhaseAc && _vCtrl.text == '400') {
                        _vCtrl.text = '230';
                      }
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // بطاقة إدخال المعطيات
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
                        AppStrings.tr(isAr, 'أدخل المعطيات المتاحة (قيمتين أو أكثر):', 'Enter known parameters (any 2+):'),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.electricCyan),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _clearFields,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(AppStrings.tr(isAr, 'تفريغ', 'Reset')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // ✅ استخدام LayoutBuilder لضبط عرض الحقول
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                    final itemWidth = (constraints.maxWidth - (12 * (crossAxisCount - 1))) / crossAxisCount;

                    final specs = [
                      _InputFieldSpec(controller: _vCtrl, label: AppStrings.tr(isAr, 'الجهد (V)', 'Voltage (V)'), unit: 'V', hint: '400'),
                      _InputFieldSpec(controller: _iCtrl, label: AppStrings.tr(isAr, 'التيار (I)', 'Current (I)'), unit: 'A', hint: '50'),
                      _InputFieldSpec(controller: _pKwCtrl, label: AppStrings.tr(isAr, 'القدرة (P)', 'Power (P)'), unit: 'kW', hint: '30'),
                      _InputFieldSpec(controller: _rCtrl, label: AppStrings.tr(isAr, 'المقاومة (R)', 'Resistance (R)'), unit: 'Ω', hint: 'Optional'),
                      if (!isDc) ...[
                        _InputFieldSpec(controller: _pfCtrl, label: AppStrings.tr(isAr, 'معامل القدرة (PF)', 'PF'), unit: 'cos φ', hint: '0.85'),
                        _InputFieldSpec(controller: _sKvaCtrl, label: AppStrings.tr(isAr, 'القدرة الظاهرية (S)', 'Apparent Power (S)'), unit: 'kVA', hint: 'Optional'),
                        _InputFieldSpec(controller: _qKvarCtrl, label: AppStrings.tr(isAr, 'القدرة غير الفعالة (Q)', 'Reactive Power (Q)'), unit: 'kVAR', hint: 'Optional'),
                        _InputFieldSpec(controller: _freqCtrl, label: AppStrings.tr(isAr, 'التردد (f)', 'Frequency (f)'), unit: 'Hz', hint: '50'),
                        _InputFieldSpec(controller: _lMhCtrl, label: AppStrings.tr(isAr, 'الحث (L)', 'Inductance (L)'), unit: 'mH', hint: 'Optional'),
                        _InputFieldSpec(controller: _cUfCtrl, label: AppStrings.tr(isAr, 'السعة (C)', 'Capacitance (C)'), unit: 'µF', hint: 'Optional'),
                      ],
                      _InputFieldSpec(controller: _hoursCtrl, label: AppStrings.tr(isAr, 'ساعات التشغيل (t)', 'Hours (t)'), unit: 'h', hint: '8'),
                    ];

                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: specs.map((spec) {
                        return SizedBox(
                          width: itemWidth,
                          child: TextField(
                            controller: spec.controller,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: spec.label,
                              hintText: spec.hint,
                              suffixText: spec.unit,
                              suffixStyle: const TextStyle(color: AppColors.electricCyan, fontWeight: FontWeight.bold),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.electricCyan, foregroundColor: AppColors.carbonBlack),
                    onPressed: _runElectricalCalculation,
                    icon: const Icon(Icons.bolt),
                    label: Text(
                      AppStrings.tr(isAr, 'احسب النتائج', 'Calculate Results'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (_calcResult != null) ...[
          const SizedBox(height: 16),
          _buildCalculationResultView(_calcResult!, isAr),
        ],
      ],
    );
  }

  Widget _buildCalculationResultView(CalculationResult res, bool isAr) {
    if (!res.isSuccess) {
      return Card(
        color: AppColors.statusDanger.withValues(alpha: 0.15),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.error_outline, color: AppColors.statusDanger),
              const SizedBox(width: 12),
              Expanded(child: Text(isAr ? (res.errorMessageAr ?? '') : (res.errorMessageEn ?? ''), style: const TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
        ),
      );
    }

    final warnings = isAr ? res.warningsAr : res.warningsEn;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (warnings.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.statusWarning.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.statusWarning),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: warnings.map((w) => Row(
                children: [
                  const Icon(Icons.info_outline, color: AppColors.statusWarning, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(w, style: const TextStyle(fontSize: 12))),
                ],
              )).toList(),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(AppStrings.tr(isAr, 'النتائج المحسوبة:', 'Results:'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.electricCyan)),
                    Text(res.standardRef, style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryDark)),
                  ],
                ),
                const Divider(height: 24),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                    final itemWidth = (constraints.maxWidth - (10 * (crossAxisCount - 1))) / crossAxisCount;

                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: res.metrics.map((m) {
                        return SizedBox(
                          width: itemWidth,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceNavy,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.borderNavy.withValues(alpha: 0.8)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${isAr ? m.labelAr : m.labelEn} (${m.symbol})', style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryDark)),
                                const SizedBox(height: 6),
                                Text('${m.value.toStringAsFixed(2)} ${m.unit}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.electricCyan)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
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
                Row(
                  children: [
                    const Icon(Icons.functions, color: AppColors.electricCyan),
                    const SizedBox(width: 8),
                    Text(AppStrings.tr(isAr, 'خطوات الحل:', 'Solution Steps:'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                const Divider(height: 24),
                ...res.steps.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final step = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.carbonBlack.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderNavy),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$idx. ${isAr ? step.titleAr : step.titleEn}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.statusSafe)),
                        const SizedBox(height: 6),
                        Text('${AppStrings.tr(isAr, 'القانون:', 'Formula:')}  ${step.formulaUsed}', style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
                        Text('${AppStrings.tr(isAr, 'التعويض:', 'Substitution:')}  ${step.substitution}', style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: AppColors.textSecondaryDark)),
                        const SizedBox(height: 4),
                        Text('${AppStrings.tr(isAr, 'النتيجة:', 'Result:')}  ${step.resultWithUnit}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.electricCyan)),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // التبويب الثاني: محول الوحدات
  // =========================================================================
  Widget _buildUnitConverterTab(bool isAr) {
    final units = _categoryUnits[_selectedCategory]!;
    final searchMm2 = double.tryParse(_mm2SearchCtrl.text.trim()) ?? 16.0;
    final closestAwg = UnitConverterUtil.findClosestAwgForMm2(searchMm2);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.tr(isAr, 'محول الوحدات', 'Unit Converter'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.electricCyan)),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'فئة القياس', 'Category')),
                  items: [
                    DropdownMenuItem(value: 'POWER', child: Text(AppStrings.tr(isAr, 'القدرة', 'Power'))),
                    DropdownMenuItem(value: 'VOLTAGE', child: Text(AppStrings.tr(isAr, 'الجهد', 'Voltage'))),
                    DropdownMenuItem(value: 'CURRENT', child: Text(AppStrings.tr(isAr, 'التيار', 'Current'))),
                    DropdownMenuItem(value: 'RESISTANCE', child: Text(AppStrings.tr(isAr, 'المقاومة', 'Resistance'))),
                    DropdownMenuItem(value: 'ENERGY', child: Text(AppStrings.tr(isAr, 'الطاقة', 'Energy'))),
                    DropdownMenuItem(value: 'FREQUENCY', child: Text(AppStrings.tr(isAr, 'التردد', 'Frequency'))),
                    DropdownMenuItem(value: 'LENGTH', child: Text(AppStrings.tr(isAr, 'الطول', 'Length'))),
                    DropdownMenuItem(value: 'TEMPERATURE', child: Text(AppStrings.tr(isAr, 'الحرارة', 'Temperature'))),
                  ],
                  onChanged: (cat) {
                    if (cat == null) return;
                    final list = _categoryUnits[cat]!;
                    setState(() {
                      _selectedCategory = cat;
                      _fromUnit = list.first;
                      _toUnit = list.length > 1 ? list[1] : list.first;
                    });
                    _recalculateUnit();
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _fromUnit,
                        decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'من', 'From')),
                        items: units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() => _fromUnit = val);
                          _recalculateUnit();
                        },
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          final tmp = _fromUnit;
                          _fromUnit = _toUnit;
                          _toUnit = tmp;
                        });
                        _recalculateUnit();
                      },
                      icon: const Icon(Icons.swap_horiz, color: AppColors.electricCyan),
                    ),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _toUnit,
                        decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'إلى', 'To')),
                        items: units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() => _toUnit = val);
                          _recalculateUnit();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _unitInputCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'القيمة', 'Value'), suffixText: _fromUnit),
                  onChanged: (_) => _recalculateUnit(),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceNavy,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.electricCyan),
                  ),
                  child: Column(
                    children: [
                      Text('${_unitInputCtrl.text} $_fromUnit =', style: const TextStyle(color: AppColors.textSecondaryDark)),
                      const SizedBox(height: 4),
                      Text('${_convertedValue.toStringAsFixed(4)} $_toUnit', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.electricCyan)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.tr(isAr, 'محول مقاطع الكابلات (mm² ↔ AWG)', 'Cable Cross-Section (mm² ↔ AWG)'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.electricCyan)),
                const SizedBox(height: 12),
                TextField(
                  controller: _mm2SearchCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: AppStrings.tr(isAr, 'المقطع (mm²)', 'Area (mm²)'), suffixText: 'mm²'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.statusSafe.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.statusSafe),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(AppStrings.tr(isAr, 'أقرب AWG:', 'Closest AWG:'), style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('${closestAwg.awg} (${closestAwg.mm2} mm²)', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.statusSafe)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(AppColors.surfaceNavy),
                    columns: [
                      const DataColumn(label: Text('AWG')),
                      DataColumn(label: Text(AppStrings.tr(isAr, 'المقطع (mm²)', 'Area (mm²)'))),
                      DataColumn(label: Text(AppStrings.tr(isAr, 'القطر (mm)', 'Diameter (mm)'))),
                    ],
                    rows: UnitConverterUtil.awgTable.map((e) => DataRow(
                      cells: [
                        DataCell(Text(e.awg, style: const TextStyle(fontWeight: FontWeight.bold))),
                        DataCell(Text('${e.mm2} mm²')),
                        DataCell(Text('${e.diameterMm} mm')),
                      ],
                    )).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InputFieldSpec {
  final TextEditingController controller;
  final String label;
  final String unit;
  final String hint;

  const _InputFieldSpec({
    required this.controller,
    required this.label,
    required this.unit,
    required this.hint,
  });
}
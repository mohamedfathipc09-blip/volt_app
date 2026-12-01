import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/general_electrical_calc.dart';
import '../../../engineering_engine/calculators/voltage_drop_calc.dart';

class VoltageDropScreen extends ConsumerStatefulWidget {
  const VoltageDropScreen({super.key});

  @override
  ConsumerState<VoltageDropScreen> createState() => _VoltageDropScreenState();
}

class _VoltageDropScreenState extends ConsumerState<VoltageDropScreen> {
  CircuitSystemType _systemType = CircuitSystemType.threePhaseAc;
  ConductorMaterial _material = ConductorMaterial.copper;
  double _cableSizeMm2 = 16.0;
  double _maxAllowedDropPct = 3.0;

  final _voltageCtrl = TextEditingController(text: '400');
  final _currentCtrl = TextEditingController(text: '60');
  final _lengthCtrl = TextEditingController(text: '85');
  final _pfCtrl = TextEditingController(text: '0.85');
  final _freqCtrl = TextEditingController(text: '50');

  @override
  void dispose() {
    _voltageCtrl.dispose();
    _currentCtrl.dispose();
    _lengthCtrl.dispose();
    _pfCtrl.dispose();
    _freqCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;

    final out = VoltageDropCalc.calculate(
      VoltageDropInput(
        systemType: _systemType,
        sourceVoltageV: double.tryParse(_voltageCtrl.text.trim()) ?? 400.0,
        loadCurrentA: double.tryParse(_currentCtrl.text.trim()) ?? 50.0,
        cableLengthM: double.tryParse(_lengthCtrl.text.trim()) ?? 50.0,
        cableSizeMm2: _cableSizeMm2,
        material: _material,
        powerFactor: double.tryParse(_pfCtrl.text.trim()) ?? 0.85,
        frequencyHz: double.tryParse(_freqCtrl.text.trim()) ?? 50.0,
        maxAllowedDropPercent: _maxAllowedDropPct,
      ),
      standardCode: settings.activeStandard,
    );

    final statusColor =
        out.isCompliant ? AppColors.statusSafe : AppColors.statusDanger;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
              isAr, 'حاسبة هبوط الجهد الكهربائي', 'Voltage Drop Calculator'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<CircuitSystemType>(
                    segments: [
                      ButtonSegment(
                        value: CircuitSystemType.threePhaseAc,
                        label: Text(AppStrings.tr(isAr, '3Φ AC', '3-Phase AC')),
                      ),
                      ButtonSegment(
                        value: CircuitSystemType.singlePhaseAc,
                        label: Text(AppStrings.tr(isAr, '1Φ AC', '1-Phase AC')),
                      ),
                      ButtonSegment(
                        value: CircuitSystemType.dc,
                        label: Text(AppStrings.tr(isAr, 'مستمر DC', 'DC')),
                      ),
                    ],
                    selected: {_systemType},
                    onSelectionChanged: (s) {
                      setState(() {
                        _systemType = s.first;
                        if (_systemType == CircuitSystemType.threePhaseAc) {
                          _voltageCtrl.text = '400';
                        } else if (_systemType ==
                            CircuitSystemType.singlePhaseAc) {
                          _voltageCtrl.text = '230';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _field(_voltageCtrl,
                          AppStrings.tr(isAr, 'جهد المصدر (V)', 'Voltage (V)')),
                      _field(_currentCtrl,
                          AppStrings.tr(isAr, 'تيار الحمل (A)', 'Current (A)')),
                      _field(
                          _lengthCtrl,
                          AppStrings.tr(
                              isAr, 'طول المسار (m)', 'Cable Length (m)')),
                      SizedBox(
                        width: (MediaQuery.of(context).size.width - 76) / 2,
                        child: DropdownButtonFormField<double>(
                          initialValue: _cableSizeMm2,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr(
                                isAr, 'مقطع الكابل (mm²)', 'Cable Size (mm²)'),
                          ),
                          items: VoltageDropCalc.standardCrossSections
                              .map((s) => DropdownMenuItem(
                                    value: s,
                                    child: Text('$s mm²'),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _cableSizeMm2 = v);
                          },
                        ),
                      ),
                      SizedBox(
                        width: (MediaQuery.of(context).size.width - 76) / 2,
                        child: DropdownButtonFormField<ConductorMaterial>(
                          initialValue: _material,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr(
                                isAr, 'معدن الموصل', 'Conductor Material'),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: ConductorMaterial.copper,
                              child: Text(
                                  AppStrings.tr(isAr, 'نحاس (Cu)', 'Copper (Cu)')),
                            ),
                            DropdownMenuItem(
                              value: ConductorMaterial.aluminum,
                              child: Text(AppStrings.tr(
                                  isAr, 'ألومنيوم (Al)', 'Aluminum (Al)')),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _material = v);
                          },
                        ),
                      ),
                      SizedBox(
                        width: (MediaQuery.of(context).size.width - 76) / 2,
                        child: DropdownButtonFormField<double>(
                          initialValue: _maxAllowedDropPct,
                          decoration: InputDecoration(
                            labelText: AppStrings.tr(
                                isAr, 'الحد المسموح (ΔV%)', 'Max Allowed Drop'),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 3.0,
                              child: Text(AppStrings.tr(
                                  isAr, '3% (دوائر إنارة)', '3% (Lighting)')),
                            ),
                            DropdownMenuItem(
                              value: 5.0,
                              child: Text(AppStrings.tr(
                                  isAr, '5% (دوائر قوى)', '5% (Power)')),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _maxAllowedDropPct = v);
                            }
                          },
                        ),
                      ),
                      if (_systemType != CircuitSystemType.dc) ...[
                        _field(
                            _pfCtrl,
                            AppStrings.tr(
                                isAr, 'معامل القدرة PF', 'Power Factor')),
                        _field(_freqCtrl,
                            AppStrings.tr(isAr, 'التردد (Hz)', 'Frequency (Hz)')),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // بطاقة النتيجة والحالة القياسية
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: statusColor),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          out.isCompliant
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_rounded,
                          color: statusColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            out.isCompliant
                                ? AppStrings.tr(
                                    isAr,
                                    'مقطع الكابل ($_cableSizeMm2 mm²) مناسب ومطابق لحدود هبوط الجهد (${out.dropPercent.toStringAsFixed(2)}% ≤ $_maxAllowedDropPct%).',
                                    'Cable size ($_cableSizeMm2 mm²) is COMPLIANT (${out.dropPercent.toStringAsFixed(2)}% ≤ $_maxAllowedDropPct%).',
                                  )
                                : AppStrings.tr(
                                    isAr,
                                    'غير مطابق! هبوط الجهد (${out.dropPercent.toStringAsFixed(2)}%) يتجاوز الحد المسموح ($_maxAllowedDropPct%).',
                                    'NON-COMPLIANT! Voltage drop (${out.dropPercent.toStringAsFixed(2)}%) exceeds $_maxAllowedDropPct%.',
                                  ),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _resBox(
                          AppStrings.tr(isAr, 'هبوط الجهد (V)', 'Voltage Drop (V)'),
                          '${out.dropVolts.toStringAsFixed(2)} V'),
                      _resBox(
                          AppStrings.tr(
                              isAr, 'نسبة الهبوط (%)', 'Voltage Drop (%)'),
                          '${out.dropPercent.toStringAsFixed(2)} %'),
                      _resBox(
                          AppStrings.tr(
                              isAr, 'الجهد عند الحمل', 'Voltage at Load'),
                          '${out.voltageAtLoad.toStringAsFixed(1)} V'),
                      _resBox(
                          AppStrings.tr(
                              isAr, 'مفاقيد الكابل', 'Cable Power Loss'),
                          '${out.powerLossKw.toStringAsFixed(2)} kW'),
                      _resBox(
                          AppStrings.tr(isAr, 'أقصى مسافة مسموحة للمقطع',
                              'Max Compliant Length'),
                          '${out.maxCompliantLengthM.toStringAsFixed(1)} m'),
                      _resBox(
                          AppStrings.tr(
                              isAr, 'مقاومة الكابل R', 'Resistance (R)'),
                          '${out.resistanceOhmPerKm.toStringAsFixed(3)} Ω/km'),
                    ],
                  ),
                  const Divider(height: 24),
                  Text(
                    AppStrings.tr(
                        isAr, 'القانون وخطوات الحساب:', 'Formula & Solution Steps:'),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.electricCyan),
                  ),
                  const SizedBox(height: 8),
                  ...out.report.steps.map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '• ${isAr ? s.titleAr : s.titleEn}:  ${s.formulaUsed}  ➔  ${s.resultWithUnit}',
                        style: const TextStyle(fontSize: 12.5, height: 1.4),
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

  Widget _field(TextEditingController c, String label) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 76) / 2,
      child: TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _resBox(String label, String val) {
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
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textSecondaryDark)),
          const SizedBox(height: 4),
          Text(
            val,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: AppColors.electricCyan,
            ),
          ),
        ],
      ),
    );
  }
}
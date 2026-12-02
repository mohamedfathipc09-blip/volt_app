import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/engineering_result_widgets.dart';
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
  CableInsulation _insulation = CableInsulation.xlpe90C;
  CableCoreConfig _coreConfig = CableCoreConfig.multiCore;
  InstallationMethod _installMethod = InstallationMethod.cableTrayE;
  bool _isArmored = true;
  double _cableSizeMm2 = 16.0;
  double _maxAllowedDropPct = 3.0;

  final _voltageCtrl = TextEditingController();
  final _currentCtrl = TextEditingController();
  final _lengthCtrl = TextEditingController();
  final _pfCtrl = TextEditingController();
  final _freqCtrl = TextEditingController();
  final _tempCtrl = TextEditingController();
  final _groupCtrl = TextEditingController();

  @override
  void dispose() {
    _voltageCtrl.dispose();
    _currentCtrl.dispose();
    _lengthCtrl.dispose();
    _pfCtrl.dispose();
    _freqCtrl.dispose();
    _tempCtrl.dispose();
    _groupCtrl.dispose();
    super.dispose();
  }

  String? _validatePositive(String text, bool isAr, String fieldAr, String fieldEn) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final val = double.tryParse(trimmed);
    if (val == null || val <= 0) {
      return AppStrings.tr(
        isAr,
        'أدخل قيمة موجبة صحيحة لـ $fieldAr',
        'Enter a valid positive $fieldEn',
      );
    }
    return null;
  }

  String? _validatePf(String text, bool isAr) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final val = double.tryParse(trimmed);
    if (val == null || val <= 0 || val > 1.0) {
      return AppStrings.tr(
        isAr,
        'معامل القدرة يجب أن يكون بين 0.01 و 1.0',
        'Power factor must be in (0, 1.0]',
      );
    }
    return null;
  }

  String? _validateTemp(String text, bool isAr) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final val = double.tryParse(trimmed);
    final maxTemp = _insulation == CableInsulation.xlpe90C ? 85.0 : 65.0;
    if (val == null || val < -20.0 || val > maxTemp) {
      return AppStrings.tr(
        isAr,
        'الحرارة بين -20°C و ${maxTemp.toInt()}°C',
        'Temp must be between -20°C and ${maxTemp.toInt()}°C',
      );
    }
    return null;
  }

  String? _validateGroup(String text, bool isAr) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    final val = int.tryParse(trimmed);
    if (val == null || val < 1) {
      return AppStrings.tr(
        isAr,
        'عدد الدوائر يجب أن يكون 1 على الأقل',
        'Circuits count must be at least 1',
      );
    }
    return null;
  }

  VoltageDropOutput? _tryCalculate(String activeStandard) {
    final v = double.tryParse(_voltageCtrl.text.trim());
    final i = double.tryParse(_currentCtrl.text.trim());
    final len = double.tryParse(_lengthCtrl.text.trim());
    final temp = double.tryParse(_tempCtrl.text.trim());
    final group = int.tryParse(_groupCtrl.text.trim());

    final isDc = _systemType == CircuitSystemType.dc;
    final pf = isDc ? 1.0 : double.tryParse(_pfCtrl.text.trim());
    final freq = isDc ? 50.0 : double.tryParse(_freqCtrl.text.trim());

    if (v == null ||
        i == null ||
        len == null ||
        temp == null ||
        group == null ||
        pf == null ||
        freq == null) {
      return null;
    }

    return VoltageDropCalc.calculate(
      VoltageDropInput(
        systemType: _systemType,
        sourceVoltageV: v,
        loadCurrentA: i,
        cableLengthM: len,
        cableSizeMm2: _cableSizeMm2,
        material: _material,
        insulation: _insulation,
        coreConfig: _coreConfig,
        installMethod: _installMethod,
        isArmored: _isArmored,
        ambientTempC: temp,
        groupedCircuitsCount: group,
        powerFactor: pf,
        frequencyHz: freq,
        maxAllowedDropPercent: _maxAllowedDropPct,
      ),
      standardCode: activeStandard,
    );
  }

  String _buildCopyText(VoltageDropOutput out, bool isAr) {
    final statusStr = out.isCompliant
        ? AppStrings.tr(isAr, 'مطابق (هبوط الجهد + السعة التيارية)', 'COMPLIANT (VD + Ampacity)')
        : AppStrings.tr(isAr, 'غير مطابق', 'NON-COMPLIANT');
    return [
      AppStrings.tr(isAr, 'تقرير حاسبة هبوط الجهد', 'Voltage Drop Report'),
      '${AppStrings.tr(isAr, 'الحالة', 'Status')}: $statusStr',
      '${AppStrings.tr(isAr, 'مقطع الكابل', 'Cable Size')}: $_cableSizeMm2 mm²',
      'ΔV: ${out.dropVolts.toStringAsFixed(2)} V (${out.dropPercent.toStringAsFixed(2)}%)',
      'V_load: ${out.voltageAtLoad.toStringAsFixed(1)} V',
      'Iz: ${out.deratedAmpacityIz.toStringAsFixed(1)} A',
      'R: ${out.resistanceOhmPerKm.toStringAsFixed(3)} Ω/km | X: ${out.reactanceOhmPerKm.toStringAsFixed(3)} Ω/km',
      'Power Loss: ${out.powerLossKw.toStringAsFixed(2)} kW',
      'Max Length: ${out.maxCompliantLengthM.toStringAsFixed(1)} m',
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;
    final out = _tryCalculate(settings.activeStandard);
    final isDc = _systemType == CircuitSystemType.dc;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'حاسبة هبوط الجهد الكهربائي',
            'Voltage Drop Calculator',
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final fieldWidth = constraints.maxWidth > 520
              ? (constraints.maxWidth - 76) / 2
              : constraints.maxWidth - 64;

          return ListView(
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
                          setState(() => _systemType = s.first);
                        },
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 12,
                        children: [
                          _field(
                            width: fieldWidth,
                            controller: _voltageCtrl,
                            label: AppStrings.tr(isAr, 'جهد المصدر (V)', 'Source Voltage (V)'),
                            hint: isDc ? '24 / 48' : (_systemType == CircuitSystemType.threePhaseAc ? '400' : '230'),
                            errorText: _validatePositive(_voltageCtrl.text, isAr, 'الجهد', 'voltage'),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _currentCtrl,
                            label: AppStrings.tr(isAr, 'تيار الحمل (A)', 'Load Current (A)'),
                            hint: '60',
                            errorText: _validatePositive(_currentCtrl.text, isAr, 'التيار', 'current'),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _lengthCtrl,
                            label: AppStrings.tr(isAr, 'طول المسار (m)', 'Cable Length (m)'),
                            hint: '85',
                            errorText: _validatePositive(_lengthCtrl.text, isAr, 'الطول', 'length'),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<double>(
                              initialValue: _cableSizeMm2,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(
                                  isAr,
                                  'مقطع الكابل (mm²)',
                                  'Cable Size (mm²)',
                                ),
                              ),
                              items: VoltageDropCalc.standardCrossSections
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text('$s mm²'),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _cableSizeMm2 = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<ConductorMaterial>(
                              initialValue: _material,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(
                                  isAr,
                                  'معدن الموصل',
                                  'Conductor Material',
                                ),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: ConductorMaterial.copper,
                                  child: Text(AppStrings.tr(isAr, 'نحاس (Cu)', 'Copper (Cu)')),
                                ),
                                DropdownMenuItem(
                                  value: ConductorMaterial.aluminum,
                                  child: Text(AppStrings.tr(isAr, 'ألومنيوم (Al)', 'Aluminum (Al)')),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _material = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<CableInsulation>(
                              initialValue: _insulation,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'نوع العزل', 'Insulation'),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: CableInsulation.xlpe90C,
                                  child: Text('XLPE (90°C)'),
                                ),
                                DropdownMenuItem(
                                  value: CableInsulation.pvc70C,
                                  child: Text('PVC (70°C)'),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _insulation = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<InstallationMethod>(
                              initialValue: _installMethod,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'طريقة التركيب', 'Installation Method'),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: InstallationMethod.cableTrayE,
                                  child: Text(AppStrings.tr(isAr, 'حامل مثقب (Method E)', 'Perforated Tray (E)')),
                                ),
                                DropdownMenuItem(
                                  value: InstallationMethod.cableLadderF,
                                  child: Text(AppStrings.tr(isAr, 'حامل سلمي (Method F)', 'Cable Ladder (F)')),
                                ),
                                DropdownMenuItem(
                                  value: InstallationMethod.clippedDirectC,
                                  child: Text(AppStrings.tr(isAr, 'مثبت مباشر (Method C)', 'Clipped Direct (C)')),
                                ),
                                DropdownMenuItem(
                                  value: InstallationMethod.conduitInWallB1,
                                  child: Text(AppStrings.tr(isAr, 'داخل مواسير (Method B1)', 'In Conduit (B1)')),
                                ),
                                DropdownMenuItem(
                                  value: InstallationMethod.undergroundDuctD1,
                                  child: Text(AppStrings.tr(isAr, 'مدفون (Method D1)', 'Underground (D1)')),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _installMethod = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<CableCoreConfig>(
                              initialValue: _coreConfig,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'تكوين القلوب', 'Core Config'),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: CableCoreConfig.multiCore,
                                  child: Text(AppStrings.tr(isAr, 'متعدد القلوب', 'Multi-Core')),
                                ),
                                DropdownMenuItem(
                                  value: CableCoreConfig.singleCore,
                                  child: Text(AppStrings.tr(isAr, 'أحادي القلب', 'Single-Core')),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _coreConfig = v);
                              },
                            ),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _tempCtrl,
                            label: AppStrings.tr(isAr, 'الحرارة المحيطة (°C)', 'Ambient Temp (°C)'),
                            hint: '30',
                            errorText: _validateTemp(_tempCtrl.text, isAr),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _groupCtrl,
                            label: AppStrings.tr(isAr, 'عدد الدوائر المجمعة', 'Grouped Circuits'),
                            hint: '1',
                            errorText: _validateGroup(_groupCtrl.text, isAr),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<double>(
                              initialValue: _maxAllowedDropPct,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(
                                  isAr,
                                  'الحد المسموح (ΔV%)',
                                  'Max Allowed Drop',
                                ),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 3.0,
                                  child: Text(AppStrings.tr(isAr, '3% (إنارة)', '3% (Lighting)')),
                                ),
                                DropdownMenuItem(
                                  value: 5.0,
                                  child: Text(AppStrings.tr(isAr, '5% (قوى)', '5% (Power)')),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _maxAllowedDropPct = v);
                              },
                            ),
                          ),
                          if (!isDc) ...[
                            _field(
                              width: fieldWidth,
                              controller: _pfCtrl,
                              label: AppStrings.tr(isAr, 'معامل القدرة PF', 'Power Factor'),
                              hint: '0.85',
                              errorText: _validatePf(_pfCtrl.text, isAr),
                            ),
                            _field(
                              width: fieldWidth,
                              controller: _freqCtrl,
                              label: AppStrings.tr(isAr, 'التردد (Hz)', 'Frequency (Hz)'),
                              hint: '50',
                              errorText: _validatePositive(_freqCtrl.text, isAr, 'التردد', 'frequency'),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          AppStrings.tr(isAr, 'كابل مسلّح (Armored)', 'Armored Cable'),
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        value: _isArmored,
                        onChanged: (v) => setState(() => _isArmored = v),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (out == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: AppColors.electricCyan),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppStrings.tr(
                              isAr,
                              'أدخل جميع القيم المطلوبة (الجهد، التيار، الطول، الحرارة، عدد الدوائر${isDc ? '' : '، معامل القدرة، التردد'}) لعرض نتيجة هبوط الجهد وفحص السعة التيارية.',
                              'Enter all required inputs to compute voltage drop and ampacity verification.',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (!out.report.isSuccess)
                PrimaryResultHeroCard(
                  title: AppStrings.tr(isAr, 'خطأ في المدخلات', 'Input Error'),
                  valueText: AppStrings.tr(
                    isAr,
                    out.report.warningsAr.isNotEmpty ? out.report.warningsAr.first : 'قيم غير صالحة',
                    out.report.warningsEn.isNotEmpty ? out.report.warningsEn.first : 'Invalid values',
                  ),
                  status: ResultStatus.critical,
                  icon: Icons.error_outline_rounded,
                )
              else ...[
                PrimaryResultHeroCard(
                  title: AppStrings.tr(
                    isAr,
                    'نسبة هبوط الجهد والفحص الحراري ($_cableSizeMm2 mm²)',
                    'Voltage Drop & Ampacity Check ($_cableSizeMm2 mm²)',
                  ),
                  valueText: out.dropPercent.toStringAsFixed(2),
                  unit: '%',
                  subtitle: out.isCompliant
                      ? AppStrings.tr(
                          isAr,
                          'مناسب ومطابق لحدود هبوط الجهد (≤ $_maxAllowedDropPct%) والسعة التيارية (Iz ≥ Ib).',
                          'COMPLIANT for both Voltage Drop (≤ $_maxAllowedDropPct%) and Ampacity (Iz ≥ Ib).',
                        )
                      : AppStrings.tr(
                          isAr,
                          !out.isAmpacityCompliant && !out.isVoltageDropCompliant
                              ? 'غير مطابق: يتجاوز حد هبوط الجهد وحد السعة التيارية الحرارية!'
                              : !out.isAmpacityCompliant
                                  ? 'غير مطابق حرارياً: السعة التيارية Iz أقل من تيار الحمل Ib!'
                                  : 'غير مطابق: هبوط الجهد يتجاوز الحد المسموح ($_maxAllowedDropPct%)!',
                          'NON-COMPLIANT: Check voltage drop and/or cable ampacity warnings below.',
                        ),
                  status: out.isCompliant ? ResultStatus.safe : ResultStatus.critical,
                  icon: out.isCompliant
                      ? Icons.check_circle_outline_rounded
                      : Icons.warning_amber_rounded,
                ),
                const SizedBox(height: 12),
                if (out.report.structuredWarnings.isNotEmpty) ...[
                  ...out.report.structuredWarnings.map(
                    (w) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: (w.isCritical ? AppColors.statusDanger : AppColors.statusWarning)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: w.isCritical ? AppColors.statusDanger : AppColors.statusWarning,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              w.isCritical ? Icons.error_rounded : Icons.warning_amber_rounded,
                              color: w.isCritical ? AppColors.statusDanger : AppColors.statusWarning,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isAr ? w.messageAr : w.messageEn,
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                GridView.count(
                  crossAxisCount: constraints.maxWidth > 620 ? 3 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.0,
                  children: [
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'هبوط الجهد (ΔV)', 'Voltage Drop (ΔV)'),
                      valueText: out.dropVolts.toStringAsFixed(2),
                      unit: 'V',
                      status: out.isVoltageDropCompliant ? ResultStatus.safe : ResultStatus.critical,
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'الجهد عند الحمل', 'Voltage at Load'),
                      valueText: out.voltageAtLoad.toStringAsFixed(1),
                      unit: 'V',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'السعة المصححة (Iz)', 'Derated Ampacity (Iz)'),
                      valueText: out.deratedAmpacityIz.toStringAsFixed(1),
                      unit: 'A',
                      status: out.isAmpacityCompliant ? ResultStatus.safe : ResultStatus.critical,
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'مقاومة الكابل (R)', 'Resistance (R)'),
                      valueText: out.resistanceOhmPerKm.toStringAsFixed(3),
                      unit: 'Ω/km',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'المفاعلة الحثية (X)', 'Reactance (X)'),
                      valueText: out.reactanceOhmPerKm.toStringAsFixed(3),
                      unit: 'Ω/km',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'مفاقيد الكابل', 'Power Loss'),
                      valueText: out.powerLossKw.toStringAsFixed(2),
                      unit: 'kW',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'أقصى مسافة مسموحة', 'Max Compliant Length'),
                      valueText: out.maxCompliantLengthM.toStringAsFixed(1),
                      unit: 'm',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'معامل التصحيح الكلي', 'Total Derating'),
                      valueText: out.totalDeratingFactor.toStringAsFixed(3),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ResultActionBar(
                  copyText: _buildCopyText(out, isAr),
                  isAr: isAr,
                ),
                const SizedBox(height: 12),
                CalculationStepsExpansion(
                  steps: out.report.steps,
                  isAr: isAr,
                  standardRef: out.report.standardRef,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _field({
    required double width,
    required TextEditingController controller,
    required String label,
    required String hint,
    String? errorText,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: errorText,
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}
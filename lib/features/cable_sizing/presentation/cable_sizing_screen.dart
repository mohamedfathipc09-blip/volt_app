import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/engineering_result_widgets.dart';
import '../../../engineering_engine/calculators/cable_sizing_engine.dart';
import '../../../engineering_engine/calculators/general_electrical_calc.dart';

class CableSizingScreen extends ConsumerStatefulWidget {
  const CableSizingScreen({super.key});

  @override
  ConsumerState<CableSizingScreen> createState() => _CableSizingScreenState();
}

class _CableSizingScreenState extends ConsumerState<CableSizingScreen> {
  CircuitSystemType _systemType = CircuitSystemType.threePhaseAc;
  ConductorMaterial _material = ConductorMaterial.copper;
  CableInsulation _insulation = CableInsulation.xlpe90C;
  CableCoreConfig _coreConfig = CableCoreConfig.multiCore;
  InstallationMethod _installMethod = InstallationMethod.cableTrayE;
  bool _isArmored = true;
  double _ambientTempC = 40.0;
  int _groupingCount = 1;
  double _maxDropPercent = 3.0;

  final _currentCtrl = TextEditingController();
  final _voltageCtrl = TextEditingController();
  final _lengthCtrl = TextEditingController();
  final _pfCtrl = TextEditingController();
  final _freqCtrl = TextEditingController();
  final _iscKaCtrl = TextEditingController();
  final _clearingTimeCtrl = TextEditingController();

  @override
  void dispose() {
    _currentCtrl.dispose();
    _voltageCtrl.dispose();
    _lengthCtrl.dispose();
    _pfCtrl.dispose();
    _freqCtrl.dispose();
    _iscKaCtrl.dispose();
    _clearingTimeCtrl.dispose();
    super.dispose();
  }

  String? _validatePositive(
    String text,
    bool isAr,
    String fieldAr,
    String fieldEn,
  ) {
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

  CableSizingResult? _tryCalculate(String activeStandard) {
    final i = double.tryParse(_currentCtrl.text.trim());
    final v = double.tryParse(_voltageCtrl.text.trim());
    final len = double.tryParse(_lengthCtrl.text.trim());
    final isc = double.tryParse(_iscKaCtrl.text.trim());
    final tClear = double.tryParse(_clearingTimeCtrl.text.trim());

    final isDc = _systemType == CircuitSystemType.dc;
    final pf = isDc ? 1.0 : double.tryParse(_pfCtrl.text.trim());
    final freq = isDc ? 50.0 : double.tryParse(_freqCtrl.text.trim());

    if (i == null ||
        v == null ||
        len == null ||
        isc == null ||
        tClear == null ||
        pf == null ||
        freq == null) {
      return null;
    }

    return CableSizingEngine.sizeCable(
      CableSizingInput(
        systemType: _systemType,
        loadCurrentA: i,
        voltageV: v,
        cableLengthM: len,
        material: _material,
        insulation: _insulation,
        coreConfig: _coreConfig,
        isArmored: _isArmored,
        installMethod: _installMethod,
        ambientTempC: _ambientTempC,
        groupedCircuitsCount: _groupingCount,
        powerFactor: pf,
        frequencyHz: freq,
        maxVoltageDropPercent: _maxDropPercent,
        prospectiveIscKa: isc,
        faultClearingTimeSec: tClear,
      ),
      standardCode: activeStandard,
    );
  }

  String _buildCopyText(CableSizingResult res, bool isAr) {
    final matLabel = _material == ConductorMaterial.copper ? 'Cu' : 'Al';
    final insLabel = _insulation == CableInsulation.xlpe90C ? 'XLPE' : 'PVC';
    return [
      AppStrings.tr(isAr, 'تقرير اختيار مقطع الكابل', 'Cable Sizing Report'),
      '${AppStrings.tr(isAr, 'المقطع الموصى به', 'Recommended Size')}: ${res.recommendedSizeMm2} mm² ($matLabel / $insLabel)',
      '${AppStrings.tr(isAr, 'السبب الحاكم', 'Governing Reason')}: ${isAr ? res.selectionGoverningReasonAr : res.selectionGoverningReasonEn}',
      'Iz: ${res.deratedAmpacityIz.toStringAsFixed(1)} A (Iz0: ${res.baseAmpacityIz0.toStringAsFixed(1)} A)',
      'Derating: ${(res.totalDeratingFactor * 100).toStringAsFixed(1)}%',
      'ΔV: ${res.voltageDropDetails.dropVolts.toStringAsFixed(2)} V (${res.voltageDropDetails.dropPercent.toStringAsFixed(2)}%)',
      'X: ${res.voltageDropDetails.reactanceOhmPerKm.toStringAsFixed(3)} Ω/km',
      'Power Loss: ${res.voltageDropDetails.powerLossKw.toStringAsFixed(2)} kW',
      'Min SC Size: ${res.minSizeByShortCircuitMm2} mm²',
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;
    final isDc = _systemType == CircuitSystemType.dc;
    final res = _tryCalculate(settings.activeStandard);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'حساب واختيار مقاطع الكابلات',
            'Cable Sizing Calculator',
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final cols = constraints.maxWidth > 620 ? 3 : 2;
          final fieldWidth =
              (constraints.maxWidth - 64 - (10 * (cols - 1))) / cols;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 1. مدخلات التصميم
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
                      Text(
                        AppStrings.tr(
                          isAr,
                          'بيانات الحمل وطريقة التمديد:',
                          'Load, Installation & Ambient Parameters:',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.electricCyan,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 12,
                        children: [
                          _field(
                            width: fieldWidth,
                            controller: _currentCtrl,
                            label: AppStrings.tr(isAr, 'تيار الحمل Ib (A)', 'Load Current (A)'),
                            hint: '100',
                            errorText: _validatePositive(_currentCtrl.text, isAr, 'التيار', 'current'),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _lengthCtrl,
                            label: AppStrings.tr(isAr, 'طول الكابل (m)', 'Cable Length (m)'),
                            hint: '80',
                            errorText: _validatePositive(_lengthCtrl.text, isAr, 'الطول', 'length'),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _voltageCtrl,
                            label: AppStrings.tr(isAr, 'الجهد (V)', 'System Voltage (V)'),
                            hint: isDc ? '24 / 48' : (_systemType == CircuitSystemType.threePhaseAc ? '400' : '230'),
                            errorText: _validatePositive(_voltageCtrl.text, isAr, 'الجهد', 'voltage'),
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
                          _field(
                            width: fieldWidth,
                            controller: _iscKaCtrl,
                            label: AppStrings.tr(isAr, 'تيار القصر Isc (kA)', 'Short Circuit (kA)'),
                            hint: '10',
                            errorText: _validatePositive(_iscKaCtrl.text, isAr, 'تيار القصر', 'Isc'),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _clearingTimeCtrl,
                            label: AppStrings.tr(isAr, 'زمن الفصل t (s)', 'Clearing Time (s)'),
                            hint: '0.2',
                            errorText: _validatePositive(_clearingTimeCtrl.text, isAr, 'زمن الفصل', 'clearing time'),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<double>(
                              initialValue: _maxDropPercent,
                              isExpanded: true,
                              decoration: _dropdownDecoration(
                                AppStrings.tr(isAr, 'حد هبوط الجهد', 'Max ΔV%'),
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
                                if (v != null) setState(() => _maxDropPercent = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<ConductorMaterial>(
                              initialValue: _material,
                              isExpanded: true,
                              decoration: _dropdownDecoration(
                                AppStrings.tr(isAr, 'مادة الموصل', 'Material'),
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
                              isExpanded: true,
                              decoration: _dropdownDecoration(
                                AppStrings.tr(isAr, 'نوع العزل', 'Insulation'),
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
                            child: DropdownButtonFormField<CableCoreConfig>(
                              initialValue: _coreConfig,
                              isExpanded: true,
                              decoration: _dropdownDecoration(
                                AppStrings.tr(isAr, 'تكوين القلوب', 'Cores'),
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
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<InstallationMethod>(
                              initialValue: _installMethod,
                              isExpanded: true,
                              decoration: _dropdownDecoration(
                                AppStrings.tr(isAr, 'طريقة التركيب', 'Installation'),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: InstallationMethod.cableTrayE,
                                  child: Text(AppStrings.tr(isAr, 'حامل كابلات (E)', 'Cable Tray (E)')),
                                ),
                                DropdownMenuItem(
                                  value: InstallationMethod.cableLadderF,
                                  child: Text(AppStrings.tr(isAr, 'حامل سلمي (F)', 'Cable Ladder (F)')),
                                ),
                                DropdownMenuItem(
                                  value: InstallationMethod.clippedDirectC,
                                  child: Text(AppStrings.tr(isAr, 'مثبت مباشرة (C)', 'Clipped (C)')),
                                ),
                                DropdownMenuItem(
                                  value: InstallationMethod.conduitInWallB1,
                                  child: Text(AppStrings.tr(isAr, 'داخل مواسير (B1)', 'Conduit (B1)')),
                                ),
                                DropdownMenuItem(
                                  value: InstallationMethod.undergroundDuctD1,
                                  child: Text(AppStrings.tr(isAr, 'مدفون بالأرض (D1)', 'Underground (D1)')),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _installMethod = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<double>(
                              initialValue: _ambientTempC,
                              isExpanded: true,
                              decoration: _dropdownDecoration(
                                AppStrings.tr(isAr, 'درجة الحرارة', 'Ambient Temp'),
                              ),
                              items: const [30.0, 35.0, 40.0, 45.0, 50.0, 55.0]
                                  .map(
                                    (t) => DropdownMenuItem(
                                      value: t,
                                      child: Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text('${t.toInt()} °C'),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _ambientTempC = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<int>(
                              initialValue: _groupingCount,
                              isExpanded: true,
                              decoration: _dropdownDecoration(
                                AppStrings.tr(isAr, 'الكابلات المتجاورة', 'Grouped'),
                              ),
                              items: const [1, 2, 3, 4, 6, 9]
                                  .map(
                                    (g) => DropdownMenuItem(
                                      value: g,
                                      child: Text('$g Circuits'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _groupingCount = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<bool>(
                              initialValue: _isArmored,
                              isExpanded: true,
                              decoration: _dropdownDecoration(
                                AppStrings.tr(isAr, 'التسليح', 'Armoring'),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: true,
                                  child: Text(AppStrings.tr(isAr, 'مسلح', 'Armored')),
                                ),
                                DropdownMenuItem(
                                  value: false,
                                  child: Text(AppStrings.tr(isAr, 'غير مسلح', 'Unarmored')),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _isArmored = v);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2. النتائج
              if (res == null)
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
                              'أدخل قيم التيار والطول والجهد وتيار القصر وزمن الفصل${isDc ? '' : ' ومعامل القدرة والتردد'} لحساب المقطع المناسب.',
                              'Enter load current, length, voltage, short-circuit current, and clearing time to size the cable.',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (!res.report.isSuccess)
                PrimaryResultHeroCard(
                  title: AppStrings.tr(isAr, 'خطأ في المدخلات', 'Input Error'),
                  valueText: AppStrings.tr(
                    isAr,
                    res.report.warningsAr.isNotEmpty
                        ? res.report.warningsAr.first
                        : 'قيم غير صالحة',
                    res.report.warningsEn.isNotEmpty
                        ? res.report.warningsEn.first
                        : 'Invalid values',
                  ),
                  status: ResultStatus.critical,
                  icon: Icons.error_outline_rounded,
                )
              else ...[
                PrimaryResultHeroCard(
                  title: AppStrings.tr(
                    isAr,
                    'مقطع الكابل الموصى به (${_material == ConductorMaterial.copper ? "Cu" : "Al"} / ${_insulation == CableInsulation.xlpe90C ? "XLPE" : "PVC"})',
                    'Recommended Cable Size (${_material == ConductorMaterial.copper ? "Cu" : "Al"} / ${_insulation == CableInsulation.xlpe90C ? "XLPE" : "PVC"})',
                  ),
                  valueText: '${res.recommendedSizeMm2}',
                  unit: 'mm²',
                  subtitle: isAr
                      ? res.selectionGoverningReasonAr
                      : res.selectionGoverningReasonEn,
                  status: res.isSelectionValid
                      ? ResultStatus.safe
                      : ResultStatus.critical,
                  icon: res.isSelectionValid
                      ? Icons.check_circle_outline_rounded
                      : Icons.warning_amber_rounded,
                ),
                const SizedBox(height: 12),
                if (res.report.structuredWarnings.isNotEmpty) ...[
                  ...res.report.structuredWarnings.map(
                    (w) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: (w.isCritical
                                  ? AppColors.statusDanger
                                  : AppColors.statusWarning)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: w.isCritical
                                ? AppColors.statusDanger
                                : AppColors.statusWarning,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              w.isCritical
                                  ? Icons.error_rounded
                                  : Icons.warning_amber_rounded,
                              color: w.isCritical
                                  ? AppColors.statusDanger
                                  : AppColors.statusWarning,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isAr ? w.messageAr : w.messageEn,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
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
                  crossAxisCount: cols,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.0,
                  children: [
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'السعة الفعلية (Iz)', 'Derated (Iz)'),
                      valueText: res.deratedAmpacityIz.toStringAsFixed(1),
                      unit: 'A',
                      status: res.isSelectionValid
                          ? ResultStatus.safe
                          : ResultStatus.critical,
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'السعة الجدولية (Iz0)', 'Tabulated (Iz0)'),
                      valueText: res.baseAmpacityIz0.toStringAsFixed(1),
                      unit: 'A',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'معامل التصحيح', 'Derating Factor'),
                      valueText: (res.totalDeratingFactor * 100).toStringAsFixed(1),
                      unit: '%',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'نسبة هبوط الجهد', 'Voltage Drop %'),
                      valueText: res.voltageDropDetails.dropPercent.toStringAsFixed(2),
                      unit: '%',
                      status: res.voltageDropDetails.isVoltageDropCompliant
                          ? ResultStatus.safe
                          : ResultStatus.critical,
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'هبوط الجهد (ΔV)', 'Voltage Drop (V)'),
                      valueText: res.voltageDropDetails.dropVolts.toStringAsFixed(2),
                      unit: 'V',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'المفاعلة الحثية (X)', 'Reactance (X)'),
                      valueText: res.voltageDropDetails.reactanceOhmPerKm.toStringAsFixed(3),
                      unit: 'Ω/km',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'المفاقيد الحرارية', 'Power Loss'),
                      valueText: res.voltageDropDetails.powerLossKw.toStringAsFixed(2),
                      unit: 'kW',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'أقل مقطع للقصر', 'Min SC Size'),
                      valueText: '${res.minSizeByShortCircuitMm2}',
                      unit: 'mm²',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ResultActionBar(
                  copyText: _buildCopyText(res, isAr),
                  isAr: isAr,
                ),
                const SizedBox(height: 12),
                CalculationStepsExpansion(
                  steps: res.report.steps,
                  isAr: isAr,
                  standardRef: res.report.standardRef,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  InputDecoration _dropdownDecoration(String label) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}
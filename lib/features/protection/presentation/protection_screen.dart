import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/widgets/engineering_result_widgets.dart';
import '../../../engineering_engine/calculators/protection_coord_engine.dart';

class ProtectionScreen extends ConsumerStatefulWidget {
  const ProtectionScreen({super.key});

  @override
  ConsumerState<ProtectionScreen> createState() => _ProtectionScreenState();
}

class _ProtectionScreenState extends ConsumerState<ProtectionScreen> {
  final _ibCtrl = TextEditingController();
  final _izCtrl = TextEditingController();
  final _iscKaCtrl = TextEditingController();
  final _upstreamInCtrl = TextEditingController();

  LoadApplicationCurve _curve = LoadApplicationCurve.inductiveCurveC;
  int _rcdMa = 30;
  bool _isMotorCircuit = false;
  bool _requiresAdjustableOverload = false;

  @override
  void dispose() {
    _ibCtrl.dispose();
    _izCtrl.dispose();
    _iscKaCtrl.dispose();
    _upstreamInCtrl.dispose();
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

  ProtectionCoordinationOutput? _tryCalculate(String activeStandard) {
    final ib = double.tryParse(_ibCtrl.text.trim());
    final iz = double.tryParse(_izCtrl.text.trim());
    final isc = double.tryParse(_iscKaCtrl.text.trim());

    if (ib == null || iz == null || isc == null) {
      return null;
    }

    final upstreamText = _upstreamInCtrl.text.trim();
    double? upstream;
    if (upstreamText.isNotEmpty) {
      upstream = double.tryParse(upstreamText);
      if (upstream == null) return null;
    }

    return ProtectionCoordEngine.evaluate(
      ProtectionInput(
        designCurrentIb: ib,
        cableDeratedAmpacityIz: iz,
        prospectiveShortCircuitKa: isc,
        loadCurveType: _curve,
        rcdSensitivityMa: _rcdMa,
        upstreamBreakerRatingA: upstream,
        isMotorCircuit: _isMotorCircuit,
        requiresAdjustableOverload: _requiresAdjustableOverload,
      ),
      standardCode: activeStandard,
    );
  }

  String _buildCopyText(ProtectionCoordinationOutput out, bool isAr) {
    final lines = <String>[
      AppStrings.tr(isAr, 'تقرير الحمايات وتنسيق القواطع', 'Protection Coordination Report'),
      '${AppStrings.tr(isAr, 'فئة القاطع', 'Device Family')}: ${out.recommendedDeviceFamily}',
      'In: ${out.nominalRatingInAmps} A',
      'Icu: ${out.recommendedBreakingCapacityKa} kA',
      'Curve: ${out.tripCurveCode}',
      'Im: ${out.magneticTripMinAmps.toInt()}–${out.magneticTripMaxAmps.toInt()} A',
      'I2: ${out.conventionalTripCurrentI2Amps.toStringAsFixed(1)} A (Limit 1.45×Iz: ${out.maxCableConventionalLimitAmps.toStringAsFixed(1)} A)',
      if (out.hasAdjustableOverload)
        'Overload: ${out.thermalOverloadMinAmps.toStringAsFixed(1)}–${out.thermalOverloadMaxAmps.toStringAsFixed(1)} A',
      'RCD: ${out.nominalRatingInAmps} A / ${out.recommendedRcdMa} mA',
      '${AppStrings.tr(isAr, 'الانتقائية', 'Selectivity')}: ${isAr ? out.selectivityNoteAr : out.selectivityNoteEn}',
    ];
    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final isAr = settings.isAr;
    final out = _tryCalculate(settings.activeStandard);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'حساب الحمايات وتنسيق القواطع',
            'Protection & Coordination',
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
              // 1. المدخلات
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.tr(
                          isAr,
                          'معطيات الدائرة والكابل وتيار القصر:',
                          'Circuit, Cable & Short-Circuit Inputs:',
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
                            controller: _ibCtrl,
                            label: AppStrings.tr(isAr, 'تيار الحمل Ib (A)', 'Design Current Ib (A)'),
                            hint: '52',
                            errorText: _validatePositive(_ibCtrl.text, isAr, 'تيار الحمل', 'Ib'),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _izCtrl,
                            label: AppStrings.tr(isAr, 'سعة الكابل Iz (A)', 'Cable Ampacity Iz (A)'),
                            hint: '75',
                            errorText: _validatePositive(_izCtrl.text, isAr, 'سعة الكابل', 'Iz'),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _iscKaCtrl,
                            label: AppStrings.tr(isAr, 'تيار القصر Isc (kA)', 'Short Circuit Isc (kA)'),
                            hint: '14',
                            errorText: _validatePositive(_iscKaCtrl.text, isAr, 'تيار القصر', 'Isc'),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _upstreamInCtrl,
                            label: AppStrings.tr(isAr, 'القاطع الرئيسي (اختياري A)', 'Upstream Breaker (Opt. A)'),
                            hint: '125',
                            errorText: _validatePositive(_upstreamInCtrl.text, isAr, 'القاطع الرئيسي', 'upstream In'),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<LoadApplicationCurve>(
                              initialValue: _curve,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'طبيعة الحمل', 'Load Curve'),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: LoadApplicationCurve.resistiveCurveB,
                                  child: Text(AppStrings.tr(isAr, 'Curve B (أومية)', 'Curve B (Resistive)')),
                                ),
                                DropdownMenuItem(
                                  value: LoadApplicationCurve.inductiveCurveC,
                                  child: Text(AppStrings.tr(isAr, 'Curve C (حثية)', 'Curve C (Inductive)')),
                                ),
                                DropdownMenuItem(
                                  value: LoadApplicationCurve.highInrushCurveD,
                                  child: Text(AppStrings.tr(isAr, 'Curve D (محركات)', 'Curve D (High Inrush)')),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _curve = v);
                              },
                            ),
                          ),
                          SizedBox(
                            width: fieldWidth,
                            child: DropdownButtonFormField<int>(
                              initialValue: _rcdMa,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(isAr, 'حساسية RCD', 'RCD Sensitivity'),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 30,
                                  child: Text(AppStrings.tr(isAr, '30 mA (أشخاص)', '30 mA (Personnel)')),
                                ),
                                DropdownMenuItem(
                                  value: 100,
                                  child: Text(AppStrings.tr(isAr, '100 mA (معدات)', '100 mA (Equipment)')),
                                ),
                                DropdownMenuItem(
                                  value: 300,
                                  child: Text(AppStrings.tr(isAr, '300 mA (حريق)', '300 mA (Fire)')),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _rcdMa = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          AppStrings.tr(isAr, 'هذه الدائرة محرك كهربائي', 'This is a Motor Circuit'),
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        value: _isMotorCircuit,
                        onChanged: (v) => setState(() => _isMotorCircuit = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          AppStrings.tr(
                            isAr,
                            'يلزم ضبط أوفرلود قابل للتعديل (MCCB)',
                            'Requires Adjustable Overload (MCCB)',
                          ),
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        value: _requiresAdjustableOverload,
                        onChanged: (v) =>
                            setState(() => _requiresAdjustableOverload = v),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2. النتائج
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
                              'أدخل تيار الحمل Ib وسعة الكابل Iz وتيار القصر Isc لحساب القاطع المناسب وفحص الحماية.',
                              'Enter design current Ib, cable ampacity Iz, and short-circuit current Isc to evaluate protection.',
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
                    out.report.warningsAr.isNotEmpty
                        ? out.report.warningsAr.first
                        : 'قيم غير صالحة',
                    out.report.warningsEn.isNotEmpty
                        ? out.report.warningsEn.first
                        : 'Invalid values',
                  ),
                  status: ResultStatus.critical,
                  icon: Icons.error_outline_rounded,
                )
              else ...[
                PrimaryResultHeroCard(
                  title: AppStrings.tr(
                    isAr,
                    'القاطع الموصى به — ${out.recommendedDeviceFamily}',
                    'Recommended Breaker — ${out.recommendedDeviceFamily}',
                  ),
                  valueText: '${out.nominalRatingInAmps}',
                  unit: 'A',
                  subtitle: out.isCableProtected
                      ? AppStrings.tr(
                          isAr,
                          'محقق للأمان (Ib ≤ In ≤ Iz و I2 ≤ 1.45×Iz): القاطع يحمي الكابل حرارياً.',
                          'COMPLIANT (Ib ≤ In ≤ Iz & I2 ≤ 1.45×Iz): Breaker protects the cable.',
                        )
                      : AppStrings.tr(
                          isAr,
                          'غير مطابق لحماية الكابل! راجع التحذيرات أدناه وكبّر مقطع الكابل.',
                          'NON-COMPLIANT cable protection! Review warnings below and upsize cable.',
                        ),
                  status: out.isCableProtected
                      ? ResultStatus.safe
                      : ResultStatus.critical,
                  icon: out.isCableProtected
                      ? Icons.verified_user_outlined
                      : Icons.gpp_bad_outlined,
                ),
                const SizedBox(height: 12),

                // التحذيرات
                if (out.report.structuredWarnings.isNotEmpty) ...[
                  ...out.report.structuredWarnings.map(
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
                      label: AppStrings.tr(isAr, 'سعة القطع (Icu)', 'Breaking (Icu)'),
                      valueText: '${out.recommendedBreakingCapacityKa}',
                      unit: 'kA',
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'منحنى الفصل', 'Trip Curve'),
                      valueText: out.tripCurveCode,
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'تيار الفصل (I2)', 'Conv. Trip (I2)'),
                      valueText: out.conventionalTripCurrentI2Amps.toStringAsFixed(1),
                      unit: 'A',
                      status: out.isConventionalTripProtected
                          ? ResultStatus.safe
                          : ResultStatus.critical,
                    ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'نطاق الفصل (Im)', 'Magnetic (Im)'),
                      valueText:
                          '${out.magneticTripMinAmps.toInt()}–${out.magneticTripMaxAmps.toInt()}',
                      unit: 'A',
                    ),
                    if (out.hasAdjustableOverload)
                      ResultMetricCard(
                        label: AppStrings.tr(isAr, 'ضبط الأوفرلود', 'Overload Setting'),
                        valueText:
                            '${out.thermalOverloadMinAmps.toStringAsFixed(1)}–${out.thermalOverloadMaxAmps.toStringAsFixed(1)}',
                        unit: 'A',
                      ),
                    ResultMetricCard(
                      label: AppStrings.tr(isAr, 'حماية التسرب', 'Earth Leakage'),
                      valueText:
                          '${out.nominalRatingInAmps} A / ${out.recommendedRcdMa} mA',
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // ملاحظة الانتقائية الصريحة
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.electricCyan.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.electricCyan.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.electricCyan,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${AppStrings.tr(isAr, 'الانتقائية:', 'Selectivity:')} ${isAr ? out.selectivityNoteAr : out.selectivityNoteEn}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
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
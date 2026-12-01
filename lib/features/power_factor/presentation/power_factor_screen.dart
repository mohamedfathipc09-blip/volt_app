import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/power_factor_engine.dart';

class PowerFactorScreen extends ConsumerStatefulWidget {
  const PowerFactorScreen({super.key});

  @override
  ConsumerState<PowerFactorScreen> createState() => _PowerFactorScreenState();
}

class _PowerFactorScreenState extends ConsumerState<PowerFactorScreen> {
  final _pKwCtrl = TextEditingController();
  final _vCtrl = TextEditingController();
  final _pf1Ctrl = TextEditingController();
  final _pf2Ctrl = TextEditingController();
  final _freqCtrl = TextEditingController();

  bool _isThreePhase = true;

  @override
  void dispose() {
    _pKwCtrl.dispose();
    _vCtrl.dispose();
    _pf1Ctrl.dispose();
    _pf2Ctrl.dispose();
    _freqCtrl.dispose();
    super.dispose();
  }

  double? _parseNumber(TextEditingController ctrl) {
    final raw = ctrl.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  String? _positiveError(TextEditingController ctrl, bool isAr) {
    final raw = ctrl.text.trim();
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw.replaceAll(',', '.'));
    if (v == null) return AppStrings.tr(isAr, 'أدخل رقماً صحيحاً', 'Enter a valid number');
    if (v <= 0) return AppStrings.tr(isAr, 'يجب أن تكون القيمة > 0', 'Value must be > 0');
    return null;
  }

  String? _pfError(TextEditingController ctrl, bool isAr, {bool checkAgainstPf1 = false}) {
    final raw = ctrl.text.trim();
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw.replaceAll(',', '.'));
    if (v == null) return AppStrings.tr(isAr, 'أدخل رقماً صحيحاً', 'Enter a valid number');
    if (v <= 0 || v > 1.0) {
      return AppStrings.tr(isAr, 'القيمة بين 0 و 1.0', 'Must be in (0, 1.0]');
    }
    if (checkAgainstPf1) {
      final pf1 = _parseNumber(_pf1Ctrl);
      if (pf1 != null && v < pf1) {
        return AppStrings.tr(isAr, 'يجب أن يكون ≥ PF1', 'Must be ≥ PF1');
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pKw = _parseNumber(_pKwCtrl);
    final voltage = _parseNumber(_vCtrl);
    final pf1 = _parseNumber(_pf1Ctrl);
    final pf2 = _parseNumber(_pf2Ctrl);
    final freq = _parseNumber(_freqCtrl);

    final allFilled = pKw != null &&
        voltage != null &&
        pf1 != null &&
        pf2 != null &&
        freq != null;

    final PowerFactorOutput? out = allFilled
        ? PowerFactorEngine.calculate(
            PowerFactorInput(
              activePowerKw: pKw,
              existingPf: pf1,
              targetPf: pf2,
              voltageV: voltage,
              frequencyHz: freq,
              isThreePhase: _isThreePhase,
            ),
          )
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'تحسين معامل القدرة',
            'Power Factor Correction',
          ),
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppStrings.tr(isAr, 'نظام التغذية', 'Supply System'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      SegmentedButton<bool>(
                        segments: [
                          ButtonSegment<bool>(
                            value: true,
                            label: Text(AppStrings.tr(isAr, '3 فاز (3Φ)', '3-Phase')),
                          ),
                          ButtonSegment<bool>(
                            value: false,
                            label: Text(AppStrings.tr(isAr, '1 فاز (1Φ)', '1-Phase')),
                          ),
                        ],
                        selected: {_isThreePhase},
                        onSelectionChanged: (selection) {
                          setState(() => _isThreePhase = selection.first);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 360;
                      final fieldWidth = isWide
                          ? (constraints.maxWidth - 10) / 2
                          : constraints.maxWidth;

                      return Wrap(
                        spacing: 10,
                        runSpacing: 12,
                        children: [
                          _field(
                            width: fieldWidth,
                            controller: _pKwCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'القدرة الفعالة P (kW)',
                              'Active Power P (kW)',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 250', 'e.g. 250'),
                            errorText: _positiveError(_pKwCtrl, isAr),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _vCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'جهد الشبكة (V)',
                              'System Voltage (V)',
                            ),
                            hint: _isThreePhase
                                ? AppStrings.tr(isAr, 'مثال: 400', 'e.g. 400')
                                : AppStrings.tr(isAr, 'مثال: 230', 'e.g. 230'),
                            errorText: _positiveError(_vCtrl, isAr),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _pf1Ctrl,
                            label: AppStrings.tr(
                              isAr,
                              'معامل القدرة الحالي PF1',
                              'Existing PF1',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 0.74', 'e.g. 0.74'),
                            errorText: _pfError(_pf1Ctrl, isAr),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _pf2Ctrl,
                            label: AppStrings.tr(
                              isAr,
                              'معامل القدرة المستهدف PF2',
                              'Target PF2',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 0.95', 'e.g. 0.95'),
                            errorText: _pfError(
                              _pf2Ctrl,
                              isAr,
                              checkAgainstPf1: true,
                            ),
                          ),
                          _field(
                            width: fieldWidth,
                            controller: _freqCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'تردد الشبكة f (Hz)',
                              'Frequency f (Hz)',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 50', 'e.g. 50'),
                            errorText: _positiveError(_freqCtrl, isAr),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (!allFilled)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.electricCyan,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        AppStrings.tr(
                          isAr,
                          'أدخل جميع القيم المطلوبة (القدرة، الجهد، PF1، PF2، والتردد) لعرض نتائج بنك المكثفات.',
                          'Enter all required inputs (Power, Voltage, PF1, PF2, and Frequency) to compute capacitor bank sizing.',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (!out!.report.isSuccess)
            Card(
              color: Colors.red.withValues(alpha: 0.12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Colors.redAccent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isAr
                            ? (out.report.errorMessageAr ?? 'تحقق من المدخلات')
                            : (out.report.errorMessageEn ?? 'Invalid inputs'),
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            _buildResultsSection(out, isAr, isDark),
        ],
      ),
    );
  }

  Widget _buildResultsSection(PowerFactorOutput out, bool isAr, bool isDark) {
    final hasWarnings = out.report.structuredWarnings.isNotEmpty;
    final statusColor = hasWarnings ? Colors.amber : Colors.greenAccent.shade400;

    final qcText = PowerFactorEngine.roundTo(out.requiredCapacitorKvar, 1)
        .toStringAsFixed(1);
    final i1Text = PowerFactorEngine.roundTo(out.currentBeforeA, 1)
        .toStringAsFixed(1);
    final i2Text = PowerFactorEngine.roundTo(out.currentAfterA, 1)
        .toStringAsFixed(1);
    final redText = PowerFactorEngine.roundTo(out.currentReductionPercent, 1)
        .toStringAsFixed(1);
    final icText = PowerFactorEngine.roundTo(out.capacitorCurrentA, 1)
        .toStringAsFixed(1);
    final cTotalRounded = out.totalEquivalentCapacitanceMicroFarads.round();
    final cDeltaRounded = out.deltaPerPhaseCapacitanceMicroFarads.round();

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // الكارت الرئيسي الكبير
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: statusColor, width: 1.4),
                  ),
                  child: Column(
                    children: [
                      Text(
                        AppStrings.tr(
                          isAr,
                          'القدرة غير الفعالة المطلوبة للتعويض (Qc)',
                          'Required Reactive Power Compensation (Qc)',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '$qcText kVAR',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: AppColors.electricCyan,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.electricCyan.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              AppStrings.tr(
                                isAr,
                                'البنك القياسي المقترح:',
                                'Standard Bank:',
                              ),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                '${out.recommendedBankStandardKvar} kVAR',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.electricCyan,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // التحذيرات إن وجدت
                if (hasWarnings) ...[
                  ...out.report.structuredWarnings.map(
                    (w) => Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (w.isCritical ? Colors.red : Colors.amber)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: w.isCritical ? Colors.redAccent : Colors.amber,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: w.isCritical ? Colors.redAccent : Colors.amber,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isAr ? w.messageAr : w.messageEn,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                // شبكة النتائج التفصيلية
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 340;
                    final boxWidth = isWide
                        ? (constraints.maxWidth - 10) / 2
                        : constraints.maxWidth;

                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _metricBox(
                          width: boxWidth,
                          isDark: isDark,
                          label: AppStrings.tr(
                            isAr,
                            'التيار قبل التحسين (I1)',
                            'Current Before (I1)',
                          ),
                          valueLtr: '$i1Text A',
                        ),
                        _metricBox(
                          width: boxWidth,
                          isDark: isDark,
                          label: AppStrings.tr(
                            isAr,
                            'التيار بعد التحسين (I2)',
                            'Current After (I2)',
                          ),
                          valueLtr: '$i2Text A',
                        ),
                        _metricBox(
                          width: boxWidth,
                          isDark: isDark,
                          label: AppStrings.tr(
                            isAr,
                            'نسبة خفض التيار',
                            'Current Reduction',
                          ),
                          valueLtr: '-$redText %',
                          accentColor: Colors.greenAccent.shade400,
                        ),
                        _customBox(
                          width: boxWidth,
                          isDark: isDark,
                          label: AppStrings.tr(
                            isAr,
                            'القدرة الظاهرية (قبل ← بعد)',
                            'Apparent Power (Before → After)',
                          ),
                          child: isAr
                              ? Wrap(
                                  spacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    const Text(
                                      'قبل',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        '${out.kvaBeforeRounded}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                          color: AppColors.electricCyan,
                                        ),
                                      ),
                                    ),
                                    const Text(
                                      '← بعد',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        '${out.kvaAfterRounded} kVA',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                          color: AppColors.electricCyan,
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text(
                                    '${out.kvaBeforeRounded} → ${out.kvaAfterRounded} kVA',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      color: AppColors.electricCyan,
                                    ),
                                  ),
                                ),
                        ),
                        _metricBox(
                          width: boxWidth,
                          isDark: isDark,
                          label: AppStrings.tr(
                            isAr,
                            'السعة المكافئة الإجمالية',
                            'Total Equivalent Capacitance',
                          ),
                          valueLtr: '$cTotalRounded µF',
                        ),
                        if (_isThreePhase)
                          _metricBox(
                            width: boxWidth,
                            isDark: isDark,
                            label: AppStrings.tr(
                              isAr,
                              'سعة كل فاز (توصيل دلتا Δ)',
                              'Per-Phase Capacitance (Delta Δ)',
                            ),
                            valueLtr: '$cDeltaRounded µF',
                          ),
                        _metricBox(
                          width: boxWidth,
                          isDark: isDark,
                          label: AppStrings.tr(
                            isAr,
                            'تيار المكثف (Ic)',
                            'Capacitor Current (Ic)',
                          ),
                          valueLtr: '$icText A',
                        ),
                        _metricBox(
                          width: boxWidth,
                          isDark: isDark,
                          label: AppStrings.tr(
                            isAr,
                            'عدد مراحل المنظم المقترح',
                            'Recommended Steps',
                          ),
                          valueLtr: '${out.recommendedStepsCount} Steps',
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 12),

                // عرض الخطوات والمعادلة
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    AppStrings.tr(
                      isAr,
                      'عرض الخطوات والمعادلة والافتراضات',
                      'Show Steps, Formulas & Assumptions',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  children: [
                    ...out.report.steps.map(
                      (s) => ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 2),
                        title: Text(
                          isAr ? s.titleAr : s.titleEn,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                '${s.formulaUsed}\n${s.substitution}  =  ${s.resultWithUnit}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(),
                    ...out.report.assumptions.map(
                      (a) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.rule_rounded,
                          size: 18,
                          color: AppColors.electricCyan,
                        ),
                        title: Text(
                          '${a.parameter}: ${a.assumedValue}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          isAr ? a.reasonAr : a.reasonEn,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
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

  Widget _metricBox({
    required double width,
    required bool isDark,
    required String label,
    required String valueLtr,
    Color? accentColor,
  }) {
    return _customBox(
      width: width,
      isDark: isDark,
      label: label,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Text(
          valueLtr,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 15,
            color: accentColor ?? AppColors.electricCyan,
          ),
        ),
      ),
    );
  }

  Widget _customBox({
    required double width,
    required bool isDark,
    required String label,
    required Widget child,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceNavy : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? AppColors.borderNavy : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tooltip(
            message: label,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
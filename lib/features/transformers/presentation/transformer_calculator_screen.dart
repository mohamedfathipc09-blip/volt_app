import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/transformer_calc_engine.dart';

class TransformerCalculatorScreen extends ConsumerStatefulWidget {
  const TransformerCalculatorScreen({super.key});

  @override
  ConsumerState<TransformerCalculatorScreen> createState() =>
      _TransformerCalculatorScreenState();
}

class _TransformerCalculatorScreenState
    extends ConsumerState<TransformerCalculatorScreen> {
  bool _isThreePhase = true;
  double? _selectedKva;

  final _v1Ctrl = TextEditingController();
  final _v2Ctrl = TextEditingController();
  final _zPctCtrl = TextEditingController();
  final _rPctCtrl = TextEditingController();
  final _loadKwCtrl = TextEditingController();
  final _pfCtrl = TextEditingController();
  final _primaryScMvaCtrl = TextEditingController();

  @override
  void dispose() {
    _v1Ctrl.dispose();
    _v2Ctrl.dispose();
    _zPctCtrl.dispose();
    _rPctCtrl.dispose();
    _loadKwCtrl.dispose();
    _pfCtrl.dispose();
    _primaryScMvaCtrl.dispose();
    super.dispose();
  }

  double? _parseDouble(TextEditingController ctrl) {
    final raw = ctrl.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  String? _positiveError(TextEditingController ctrl, bool isAr) {
    final raw = ctrl.text.trim();
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw.replaceAll(',', '.'));
    if (v == null) {
      return AppStrings.tr(isAr, 'أدخل رقماً صحيحاً', 'Enter a valid number');
    }
    if (v <= 0) {
      return AppStrings.tr(isAr, 'يجب أن تكون القيمة > 0', 'Value must be > 0');
    }
    return null;
  }

  String? _nonNegativeError(TextEditingController ctrl, bool isAr) {
    final raw = ctrl.text.trim();
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw.replaceAll(',', '.'));
    if (v == null) {
      return AppStrings.tr(isAr, 'أدخل رقماً صحيحاً', 'Enter a valid number');
    }
    if (v < 0) {
      return AppStrings.tr(isAr, 'القيمة لا يمكن أن تكون سالبة', 'Cannot be negative');
    }
    return null;
  }

  String? _zError(bool isAr) {
    final raw = _zPctCtrl.text.trim();
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw.replaceAll(',', '.'));
    if (v == null || v <= 0 || v > 50.0) {
      return AppStrings.tr(isAr, 'القيمة بين 0 و 50%', 'Must be in (0, 50%]');
    }
    return null;
  }

  String? _rError(bool isAr) {
    final raw = _rPctCtrl.text.trim();
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw.replaceAll(',', '.'));
    if (v == null || v < 0) {
      return AppStrings.tr(isAr, 'قيمة موجبة ≥ 0', 'Must be ≥ 0');
    }
    final z = _parseDouble(_zPctCtrl);
    if (z != null && v > z) {
      return AppStrings.tr(isAr, 'يجب أن تكون R% ≤ Z%', 'Must be R% ≤ Z%');
    }
    return null;
  }

  String? _pfError(bool isAr) {
    final raw = _pfCtrl.text.trim();
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw.replaceAll(',', '.'));
    if (v == null || v <= 0 || v > 1.0) {
      return AppStrings.tr(isAr, 'القيمة بين 0 و 1.0', 'Must be in (0, 1.0]');
    }
    return null;
  }

  String _formatCleanRatio(double ratio) {
    final r = TransformerCalcEngine.roundTo(ratio, 2);
    if (r == r.roundToDouble()) return r.toStringAsFixed(0);
    if ((r * 10) == (r * 10).roundToDouble()) return r.toStringAsFixed(1);
    return r.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final v1 = _parseDouble(_v1Ctrl);
    final v2 = _parseDouble(_v2Ctrl);
    final zPct = _parseDouble(_zPctCtrl);
    final rPct = _parseDouble(_rPctCtrl);
    final loadKw = _parseDouble(_loadKwCtrl);
    final pf = _parseDouble(_pfCtrl);
    final primaryScMva = _parseDouble(_primaryScMvaCtrl);
    final hasInvalidOptionalSc =
        _primaryScMvaCtrl.text.trim().isNotEmpty && primaryScMva == null;

    final allRequiredFilled = _selectedKva != null &&
        v1 != null &&
        v2 != null &&
        zPct != null &&
        rPct != null &&
        loadKw != null &&
        pf != null &&
        !hasInvalidOptionalSc;

    final TransformerCalcOutput? out = allRequiredFilled
        ? TransformerCalcEngine.calculate(
            TransformerCalcInput(
              isThreePhase: _isThreePhase,
              ratedKva: _selectedKva!,
              primaryVoltageV: v1,
              secondaryVoltageV: v2,
              impedancePercentZ: zPct,
              resistancePercentR: rPct,
              actualLoadKw: loadKw,
              loadPowerFactor: pf,
              primaryShortCircuitMva: primaryScMva,
            ),
          )
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'حاسبة المحولات الكهربائية',
            'Transformer Calculator',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. بطاقة المدخلات
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: true,
                        label: Text(AppStrings.tr(isAr, 'ثلاثي الطور 3Φ', '3-Phase')),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text(AppStrings.tr(isAr, 'أحادي الطور 1Φ', '1-Phase')),
                      ),
                    ],
                    selected: {_isThreePhase},
                    onSelectionChanged: (s) =>
                        setState(() => _isThreePhase = s.first),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<double>(
                    initialValue: _selectedKva,
                    decoration: InputDecoration(
                      labelText: AppStrings.tr(
                        isAr,
                        'القدرة القياسية للمحول (kVA)',
                        'Standard Rating (kVA)',
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    hint: Text(
                      AppStrings.tr(
                        isAr,
                        'اختر قدرة المحول (مثال: 1000 kVA)',
                        'Select rating (e.g. 1000 kVA)',
                      ),
                    ),
                    items: TransformerCalcEngine.standardRatingsKva
                        .map(
                          (k) => DropdownMenuItem(
                            value: k,
                            child: Text('${k.toInt()} kVA'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _selectedKva = v),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                      final itemWidth =
                          (constraints.maxWidth - (10 * (crossAxisCount - 1))) /
                              crossAxisCount;

                      return Wrap(
                        spacing: 10,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: itemWidth,
                            child: _field(
                              controller: _v1Ctrl,
                              label: AppStrings.tr(
                                isAr,
                                'جهد الابتدائي V1 (V)',
                                'Primary V1 (V)',
                              ),
                              hint: AppStrings.tr(isAr, 'مثال: 11000', 'e.g. 11000'),
                              errorText: _positiveError(_v1Ctrl, isAr),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _field(
                              controller: _v2Ctrl,
                              label: AppStrings.tr(
                                isAr,
                                'جهد الثانوي V2 (V)',
                                'Secondary V2 (V)',
                              ),
                              hint: AppStrings.tr(isAr, 'مثال: 400', 'e.g. 400'),
                              errorText: _positiveError(_v2Ctrl, isAr),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _field(
                              controller: _zPctCtrl,
                              label: AppStrings.tr(
                                isAr,
                                'معاوقة المحول %Z',
                                'Impedance %Z',
                              ),
                              hint: AppStrings.tr(isAr, 'مثال: 5.0', 'e.g. 5.0'),
                              errorText: _zError(isAr),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _field(
                              controller: _rPctCtrl,
                              label: AppStrings.tr(
                                isAr,
                                'المقاومة الأومية %R',
                                'Resistance %R',
                              ),
                              hint: AppStrings.tr(isAr, 'مثال: 1.0', 'e.g. 1.0'),
                              errorText: _rError(isAr),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _field(
                              controller: _loadKwCtrl,
                              label: AppStrings.tr(
                                isAr,
                                'الحمل الفعلي (kW)',
                                'Actual Load (kW)',
                              ),
                              hint: AppStrings.tr(isAr, 'مثال: 650', 'e.g. 650'),
                              errorText: _nonNegativeError(_loadKwCtrl, isAr),
                            ),
                          ),
                          SizedBox(
                            width: itemWidth,
                            child: _field(
                              controller: _pfCtrl,
                              label: AppStrings.tr(
                                isAr,
                                'معامل القدرة PF',
                                'Power Factor',
                              ),
                              hint: AppStrings.tr(isAr, 'مثال: 0.85', 'e.g. 0.85'),
                              errorText: _pfError(isAr),
                            ),
                          ),
                          SizedBox(
                            width: constraints.maxWidth,
                            child: _field(
                              controller: _primaryScMvaCtrl,
                              label: AppStrings.tr(
                                isAr,
                                'قوة قصر الشبكة الابتدائية (MVA - اختياري)',
                                'Primary Grid Short-Circuit Power (MVA - Optional)',
                              ),
                              hint: AppStrings.tr(
                                isAr,
                                'اتركه فارغاً لاعتبار الشبكة لانهائية (Infinite Bus)',
                                'Leave empty for Infinite Bus (Z_net = 0)',
                              ),
                              errorText: _positiveError(_primaryScMvaCtrl, isAr),
                            ),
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

          // 2. بطاقة النتائج
          if (!allRequiredFilled)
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
                          'اختر قدرة المحول وأدخل الجهود (V1, V2) و(%Z, %R) والحمل ومعامل القدرة لعرض النتائج.',
                          'Select transformer rating and enter V1, V2, %Z, %R, load, and PF to compute results.',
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
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Colors.redAccent,
                    ),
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
            _buildResultsCard(out, isAr, isDark),
        ],
      ),
    );
  }

  Widget _buildResultsCard(TransformerCalcOutput out, bool isAr, bool isDark) {
    final Color loadStatusColor = out.isOverloaded
        ? AppColors.statusDanger
        : (out.isAboveRecommendedContinuousLoad
            ? Colors.amber
            : AppColors.statusSafe);

    final i1Str = TransformerCalcEngine.roundTo(out.primaryCurrentA, 2)
        .toStringAsFixed(2);
    final i2Str = TransformerCalcEngine.roundTo(out.secondaryCurrentA, 1)
        .toStringAsFixed(1);
    final isc2Str = TransformerCalcEngine.roundTo(out.secondaryShortCircuitKa, 2)
        .toStringAsFixed(2);
    final ratioStr = _formatCleanRatio(out.voltageRatio);
    final loadPctStr = TransformerCalcEngine.roundTo(out.loadingPercent, 1)
        .toStringAsFixed(1);
    final vrStr = TransformerCalcEngine.roundTo(out.voltageRegulationPercent, 2)
        .toStringAsFixed(2);
    final xStr = TransformerCalcEngine.roundTo(out.reactancePercentX, 2)
        .toStringAsFixed(2);
    final loadKvaStr = TransformerCalcEngine.roundTo(out.actualLoadKva, 1)
        .toStringAsFixed(1);
    final scMvaStr = TransformerCalcEngine.roundTo(out.shortCircuitMva, 1)
        .toStringAsFixed(1);

    final hasWarnings = out.report.structuredWarnings.isNotEmpty;

    return Card(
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
                color: loadStatusColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: loadStatusColor, width: 1.4),
              ),
              child: Column(
                children: [
                  Text(
                    AppStrings.tr(
                      isAr,
                      'تيار الثانوي المقنن (I2) وتيار القصر (Isc)',
                      'Secondary Rated Current (I2) & Short-Circuit (Isc)',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 18,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          'I2 = $i2Str A',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: AppColors.electricCyan,
                          ),
                        ),
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          'Isc = $isc2Str kA',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Colors.amber,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        AppStrings.tr(isAr, 'نسبة التحميل الفعلي:', 'Actual Loading:'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '$loadPctStr % ($loadKvaStr kVA)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: loadStatusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // التحذيرات إن وجدت
            if (hasWarnings) ...[
              ...out.report.structuredWarnings.map(
                (w) => Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        w.isCritical
                            ? Icons.gpp_bad_rounded
                            : Icons.warning_amber_rounded,
                        color: w.isCritical ? Colors.redAccent : Colors.amber,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isAr ? w.messageAr : w.messageEn,
                          style: const TextStyle(fontSize: 12.5, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],

            LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth > 600 ? 3 : 2;
                final itemWidth =
                    (constraints.maxWidth - (10 * (crossAxisCount - 1))) /
                        crossAxisCount;

                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: _box(
                        isDark: isDark,
                        label: AppStrings.tr(
                          isAr,
                          'تيار الملف الابتدائي (I1)',
                          'Primary Current (I1)',
                        ),
                        valLtr: '$i1Str A',
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _box(
                        isDark: isDark,
                        label: AppStrings.tr(
                          isAr,
                          'تيار الملف الثانوي (I2)',
                          'Secondary Current (I2)',
                        ),
                        valLtr: '$i2Str A',
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _box(
                        isDark: isDark,
                        label: AppStrings.tr(
                          isAr,
                          'تيار القصر الثانوي (Isc)',
                          'Secondary Short-Circuit (Isc)',
                        ),
                        valLtr: '$isc2Str kA',
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _box(
                        isDark: isDark,
                        label: AppStrings.tr(
                          isAr,
                          'نسبة التحويل (V1/V2)',
                          'Voltage Ratio (V1/V2)',
                        ),
                        valLtr: '$ratioStr : 1',
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _box(
                        isDark: isDark,
                        label: AppStrings.tr(
                          isAr,
                          'نسبة التحميل الفعلي',
                          'Transformer Loading %',
                        ),
                        valLtr: '$loadPctStr %',
                        color: loadStatusColor,
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _box(
                        isDark: isDark,
                        label: AppStrings.tr(
                          isAr,
                          'تنظيم الجهد (VR%)',
                          'Voltage Regulation (VR%)',
                        ),
                        valLtr: '$vrStr %',
                        color: out.voltageRegulationPercent > 5.0
                            ? Colors.amber
                            : AppColors.electricCyan,
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _box(
                        isDark: isDark,
                        label: AppStrings.tr(
                          isAr,
                          'المفاعلة الحثية (X%)',
                          'Transformer Reactance (X%)',
                        ),
                        valLtr: '$xStr %',
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _box(
                        isDark: isDark,
                        label: AppStrings.tr(
                          isAr,
                          'قدرة القصر بالثانوي',
                          'Short-Circuit Power',
                        ),
                        valLtr: '$scMvaStr MVA',
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 12),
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
                    subtitle: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '${s.formulaUsed}\n${s.substitution}  =  ${s.resultWithUnit}',
                        style: const TextStyle(fontSize: 12),
                      ),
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
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? errorText,
  }) {
    return TextField(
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
    );
  }

  Widget _box({
    required bool isDark,
    required String label,
    required String valLtr,
    Color color = AppColors.electricCyan,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceNavy : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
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
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              valLtr,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15.5,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
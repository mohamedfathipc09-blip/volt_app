import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../engineering_engine/calculators/earthing_calc_engine.dart';

class EarthingScreen extends ConsumerStatefulWidget {
  const EarthingScreen({super.key});

  @override
  ConsumerState<EarthingScreen> createState() => _EarthingScreenState();
}

class _EarthingScreenState extends ConsumerState<EarthingScreen> {
  final _rhoCtrl = TextEditingController();
  final _rodLenCtrl = TextEditingController();
  final _rodDiaCtrl = TextEditingController();
  final _rodsCountCtrl = TextEditingController();
  final _rodSpacingCtrl = TextEditingController();
  final _interferenceCtrl = TextEditingController();
  final _phaseMm2Ctrl = TextEditingController();
  final _ifKaCtrl = TextEditingController();
  final _clearingTimeCtrl = TextEditingController();
  final _peKCtrl = TextEditingController();
  final _maxResCtrl = TextEditingController();
  final _surfaceRhoCtrl = TextEditingController();

  PeInsulationPreset? _selectedInsulation;
  EarthingBodyWeight? _selectedBodyWeight;

  @override
  void dispose() {
    _rhoCtrl.dispose();
    _rodLenCtrl.dispose();
    _rodDiaCtrl.dispose();
    _rodsCountCtrl.dispose();
    _rodSpacingCtrl.dispose();
    _interferenceCtrl.dispose();
    _phaseMm2Ctrl.dispose();
    _ifKaCtrl.dispose();
    _clearingTimeCtrl.dispose();
    _peKCtrl.dispose();
    _maxResCtrl.dispose();
    _surfaceRhoCtrl.dispose();
    super.dispose();
  }

  double? _parseDouble(TextEditingController ctrl) {
    final raw = ctrl.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  int? _parseInt(TextEditingController ctrl) {
    final raw = ctrl.text.trim();
    if (raw.isEmpty) return null;
    return int.tryParse(raw);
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

  String? _rodsCountError(bool isAr) {
    final raw = _rodsCountCtrl.text.trim();
    if (raw.isEmpty) return null;
    final v = int.tryParse(raw);
    if (v == null || v < 1) {
      return AppStrings.tr(isAr, 'عدد صحيح ≥ 1', 'Integer ≥ 1');
    }
    return null;
  }

  String? _interferenceError(bool isAr) {
    final raw = _interferenceCtrl.text.trim();
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw.replaceAll(',', '.'));
    if (v == null || v < 1.0) {
      return AppStrings.tr(isAr, 'القيمة ≥ 1.0', 'Must be ≥ 1.0');
    }
    return null;
  }

  String _formatMm2(double v) {
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final rho = _parseDouble(_rhoCtrl);
    final rodLen = _parseDouble(_rodLenCtrl);
    final rodDia = _parseDouble(_rodDiaCtrl);
    final rodsCount = _parseInt(_rodsCountCtrl);
    final rodSpacing = _parseDouble(_rodSpacingCtrl);
    final interferenceOverride = _parseDouble(_interferenceCtrl);
    final phaseMm2 = _parseDouble(_phaseMm2Ctrl);
    final ifKa = _parseDouble(_ifKaCtrl);
    final clearingTime = _parseDouble(_clearingTimeCtrl);
    final peK = _parseDouble(_peKCtrl);
    final maxRes = _parseDouble(_maxResCtrl);
    final surfaceRho = _parseDouble(_surfaceRhoCtrl);

    final needsSpacingOrFactor = rodsCount != null && rodsCount > 1;
    final hasMultiRodParam =
        !needsSpacingOrFactor || rodSpacing != null || interferenceOverride != null;

    final allRequiredFilled = rho != null &&
        rodLen != null &&
        rodDia != null &&
        rodsCount != null &&
        hasMultiRodParam &&
        phaseMm2 != null &&
        ifKa != null &&
        clearingTime != null &&
        peK != null &&
        maxRes != null &&
        _selectedBodyWeight != null;

    final EarthingCalcOutput? out = allRequiredFilled
        ? EarthingCalcEngine.calculate(
            EarthingCalcInput(
              soilResistivityOhmM: rho,
              rodLengthM: rodLen,
              rodDiameterMm: rodDia,
              rodsCount: rodsCount,
              rodSpacingM: rodSpacing,
              interferenceFactorOverride: interferenceOverride,
              phaseConductorMm2: phaseMm2,
              earthFaultCurrentKa: ifKa,
              clearingTimeSec: clearingTime,
              peKFactor: peK,
              peInsulationLabel: _selectedInsulation == null
                  ? null
                  : (isAr
                      ? _selectedInsulation!.labelAr
                      : _selectedInsulation!.labelEn),
              maxAllowedResistanceOhm: maxRes,
              bodyWeight: _selectedBodyWeight!,
              surfaceLayerResistivityOhmM: surfaceRho,
            ),
          )
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'حسابات التأريض وموصل PE',
            'Grounding & PE Sizing',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 360;
                  final halfW = isWide
                      ? (constraints.maxWidth - 10) / 2
                      : constraints.maxWidth;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.tr(
                          isAr,
                          'بيانات بئر التأريض والقضبان',
                          'Earth Electrode & Rods Data',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.electricCyan,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 12,
                        children: [
                          _field(
                            width: halfW,
                            controller: _rhoCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'مقاومية التربة ρ (Ω·m)',
                              'Soil Resistivity ρ (Ω·m)',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 100', 'e.g. 100'),
                            errorText: _positiveError(_rhoCtrl, isAr),
                          ),
                          _field(
                            width: halfW,
                            controller: _rodLenCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'طول القضيب L (m)',
                              'Rod Length L (m)',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 2.4', 'e.g. 2.4'),
                            errorText: _positiveError(_rodLenCtrl, isAr),
                          ),
                          _field(
                            width: halfW,
                            controller: _rodDiaCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'قطر القضيب d (mm)',
                              'Rod Diameter d (mm)',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 16', 'e.g. 16'),
                            errorText: _positiveError(_rodDiaCtrl, isAr),
                          ),
                          _field(
                            width: halfW,
                            controller: _rodsCountCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'عدد القضبان N',
                              'Number of Rods N',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 3', 'e.g. 3'),
                            isInt: true,
                            errorText: _rodsCountError(isAr),
                          ),
                          if (needsSpacingOrFactor) ...[
                            _field(
                              width: halfW,
                              controller: _rodSpacingCtrl,
                              label: AppStrings.tr(
                                isAr,
                                'المسافة بين القضبان s (m)',
                                'Rod Spacing s (m)',
                              ),
                              hint: AppStrings.tr(isAr, 'مثال: 4.8', 'e.g. 4.8'),
                              errorText: _positiveError(_rodSpacingCtrl, isAr),
                            ),
                            _field(
                              width: halfW,
                              controller: _interferenceCtrl,
                              label: AppStrings.tr(
                                isAr,
                                'معامل التداخل F (اختياري)',
                                'Interference Factor F (Optional)',
                              ),
                              hint: AppStrings.tr(
                                isAr,
                                'يُحسب تلقائياً من s',
                                'Auto from spacing s',
                              ),
                              errorText: _interferenceError(isAr),
                            ),
                          ],
                          _field(
                            width: halfW,
                            controller: _maxResCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'الحد المسموح للمقاومة (Ω)',
                              'Max Allowed Resistance (Ω)',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 5', 'e.g. 5'),
                            errorText: _positiveError(_maxResCtrl, isAr),
                          ),
                        ],
                      ),
                      const Divider(height: 26),
                      Text(
                        AppStrings.tr(
                          isAr,
                          'بيانات العطل وموصل الحماية PE وحدود IEEE 80',
                          'Fault, PE Conductor & IEEE 80 Limits',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.electricCyan,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 12,
                        children: [
                          _field(
                            width: halfW,
                            controller: _phaseMm2Ctrl,
                            label: AppStrings.tr(
                              isAr,
                              'مقطع الفازة (mm²)',
                              'Phase Size (mm²)',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 35', 'e.g. 35'),
                            errorText: _positiveError(_phaseMm2Ctrl, isAr),
                          ),
                          _field(
                            width: halfW,
                            controller: _ifKaCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'تيار العطل الأرضي I (kA)',
                              'Earth Fault Current I (kA)',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 8', 'e.g. 8'),
                            errorText: _positiveError(_ifKaCtrl, isAr),
                          ),
                          _field(
                            width: halfW,
                            controller: _clearingTimeCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'زمن فصل الحماية t (s)',
                              'Clearing Time t (s)',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 0.2', 'e.g. 0.2'),
                            errorText: _positiveError(_clearingTimeCtrl, isAr),
                          ),
                          _field(
                            width: halfW,
                            controller: _peKCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'معامل k لموصل PE (IEC)',
                              'PE k-Factor (IEC 60364-5-54)',
                            ),
                            hint: AppStrings.tr(isAr, 'مثال: 143', 'e.g. 143'),
                            errorText: _positiveError(_peKCtrl, isAr),
                          ),
                          SizedBox(
                            width: constraints.maxWidth,
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(
                                  isAr,
                                  'نوع عزل وموصل PE القياسي (لتعبئة k تلقائياً)',
                                  'Standard PE Insulation Preset (Auto-fills k)',
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<PeInsulationPreset>(
                                  isExpanded: true,
                                  value: _selectedInsulation,
                                  hint: Text(
                                    AppStrings.tr(
                                      isAr,
                                      'اختر من جدول IEC 60364-5-54 أو اكتب k يدوياً',
                                      'Select from IEC 60364-5-54 or enter k manually',
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  items: PeInsulationPreset.values.map((preset) {
                                    return DropdownMenuItem<PeInsulationPreset>(
                                      value: preset,
                                      child: Text(
                                        '${isAr ? preset.labelAr : preset.labelEn} (k=${preset.kValue.toStringAsFixed(0)})',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (preset) {
                                    setState(() {
                                      _selectedInsulation = preset;
                                      if (preset != null) {
                                        _peKCtrl.text =
                                            preset.kValue.toStringAsFixed(0);
                                      }
                                    });
                                  },
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: halfW,
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: AppStrings.tr(
                                  isAr,
                                  'وزن الجسم (IEEE 80)',
                                  'Body Weight (IEEE 80)',
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<EarthingBodyWeight>(
                                  isExpanded: true,
                                  value: _selectedBodyWeight,
                                  hint: Text(
                                    AppStrings.tr(
                                      isAr,
                                      'اختر 50 أو 70 كجم',
                                      'Select 50 or 70 kg',
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  items: EarthingBodyWeight.values.map((w) {
                                    return DropdownMenuItem<EarthingBodyWeight>(
                                      value: w,
                                      child: Text(
                                        isAr
                                            ? '${w.weightKg} كجم (kb=${w.dalzielConstant})'
                                            : '${w.weightKg} kg (kb=${w.dalzielConstant})',
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (w) {
                                    setState(() => _selectedBodyWeight = w);
                                  },
                                ),
                              ),
                            ),
                          ),
                          _field(
                            width: halfW,
                            controller: _surfaceRhoCtrl,
                            label: AppStrings.tr(
                              isAr,
                              'مقاومية الطبقة السطحية ρs (اختياري)',
                              'Surface Layer ρs (Optional)',
                            ),
                            hint: AppStrings.tr(
                              isAr,
                              'يُستخدم ρ للتربة إن تُرك فارغاً',
                              'Uses soil ρ if empty',
                            ),
                            errorText: _positiveError(_surfaceRhoCtrl, isAr),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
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
                          'أدخل جميع البيانات المطلوبة (بما في ذلك زمن الفصل t ومعامل k ووزن الجسم، والمسافة s عند تعدد القضبان) لعرض نتائج التأريض.',
                          'Enter all required inputs (including clearing time t, k-factor, body weight, and spacing s for multiple rods) to view earthing results.',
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
          const SizedBox(height: 16),
          Text(
            AppStrings.tr(
              isAr,
              'دليل أنظمة التأريض القياسية (IEC 60364-1):',
              'Standard Earthing Systems (TN / TT / IT):',
            ),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: AppColors.electricCyan,
            ),
          ),
          const SizedBox(height: 8),
          ...EarthingSystemInfo.systems.map((sys) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(
                  isAr ? sys.titleAr : sys.titleEn,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.electricCyan,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${isAr ? sys.descriptionAr : sys.descriptionEn}\n'
                    '• ${AppStrings.tr(isAr, "الاستخدام:", "Usage:")} ${isAr ? sys.usageAr : sys.usageEn}',
                    style: const TextStyle(fontSize: 12.5, height: 1.4),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildResultsCard(EarthingCalcOutput out, bool isAr, bool isDark) {
    final hasCritical = out.report.structuredWarnings.any((w) => w.isCritical);
    final hasAnyWarning = out.report.structuredWarnings.isNotEmpty;

    final Color mainStatusColor = hasCritical
        ? Colors.redAccent
        : (hasAnyWarning ? Colors.amber : Colors.greenAccent.shade400);

    final reStr = EarthingCalcEngine.roundTo(out.totalEarthResistanceOhm, 2)
        .toStringAsFixed(2);
    final r1Str = EarthingCalcEngine.roundTo(out.singleRodResistanceOhm, 2)
        .toStringAsFixed(2);
    final fIntStr = EarthingCalcEngine.roundTo(out.interferenceFactor, 3)
        .toStringAsFixed(3);
    final peAdStr = EarthingCalcEngine.roundTo(out.minPeAdiabaticMm2, 2)
        .toStringAsFixed(2);
    final peFinalStr = _formatMm2(out.recommendedPeTableMm2);
    final touchStr =
        EarthingCalcEngine.roundTo(out.maxPermissibleTouchVoltageV, 1)
            .toStringAsFixed(1);
    final stepStr = EarthingCalcEngine.roundTo(out.maxPermissibleStepVoltageV, 1)
        .toStringAsFixed(1);
    final gprStr = EarthingCalcEngine.roundTo(out.groundPotentialRiseV, 1)
        .toStringAsFixed(1);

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
                color: mainStatusColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: mainStatusColor, width: 1.4),
              ),
              child: Column(
                children: [
                  Text(
                    AppStrings.tr(
                      isAr,
                      'مقاومة التأريض الكلية (Re) وموصل الحماية (PE)',
                      'Total Earth Resistance (Re) & PE Conductor',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          'Re = $reStr Ω',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: out.isResistanceCompliant
                                ? Colors.greenAccent.shade400
                                : Colors.redAccent,
                          ),
                        ),
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          'PE = $peFinalStr mm²',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: AppColors.electricCyan,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    out.isOverallSafe
                        ? AppStrings.tr(
                            isAr,
                            'مطابق لحد المقاومة وحد جهد اللمس (GPR ≤ E_touch)',
                            'Compliant with resistance & IEEE 80 touch limit',
                          )
                        : AppStrings.tr(
                            isAr,
                            'غير مطابق — راجع التحذيرات أدناه (المقاومة أو جهد GPR)',
                            'Non-compliant — check warnings below (Re or GPR)',
                          ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: mainStatusColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // التحذيرات
            if (hasAnyWarning) ...[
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
                        'مقاومة القضيب الواحد (Dwight)',
                        'Single Rod Resistance (Dwight)',
                      ),
                      valueLtr: '$r1Str Ω',
                    ),
                    _metricBox(
                      width: boxWidth,
                      isDark: isDark,
                      label: AppStrings.tr(
                        isAr,
                        'معامل التداخل بين القضبان (F)',
                        'Rod Interference Factor (F)',
                      ),
                      valueLtr: '× $fIntStr',
                    ),
                    _metricBox(
                      width: boxWidth,
                      isDark: isDark,
                      label: AppStrings.tr(
                        isAr,
                        'المقطع الحراري الأدنى (Adiabatic)',
                        'Min Adiabatic PE Size',
                      ),
                      valueLtr: '$peAdStr mm²',
                    ),
                    _metricBox(
                      width: boxWidth,
                      isDark: isDark,
                      label: AppStrings.tr(
                        isAr,
                        'مقطع جدول IEC 60364-5-54',
                        'IEC 60364-5-54 Table PE',
                      ),
                      valueLtr: '${_formatMm2(out.peTableRawMm2)} mm²',
                    ),
                    _metricBox(
                      width: boxWidth,
                      isDark: isDark,
                      label: AppStrings.tr(
                        isAr,
                        'حد جهد اللمس المسموح (IEEE 80)',
                        'Permissible Touch Limit (IEEE 80)',
                      ),
                      valueLtr: '≤ $touchStr V',
                    ),
                    _metricBox(
                      width: boxWidth,
                      isDark: isDark,
                      label: AppStrings.tr(
                        isAr,
                        'حد جهد الخطوة المسموح (IEEE 80)',
                        'Permissible Step Limit (IEEE 80)',
                      ),
                      valueLtr: '≤ $stepStr V',
                    ),
                    _metricBox(
                      width: constraints.maxWidth,
                      isDark: isDark,
                      label: AppStrings.tr(
                        isAr,
                        'جهد ارتفاع الأرض الفعلي (GPR = I × Re)',
                        'Actual Ground Potential Rise (GPR = I × Re)',
                      ),
                      valueLtr: '$gprStr V',
                      accentColor: out.isGprWithinTouchLimit
                          ? Colors.greenAccent.shade400
                          : Colors.redAccent,
                      subtitle: out.isGprWithinTouchLimit
                          ? AppStrings.tr(
                              isAr,
                              'آمن: أقل من أو يساوي حد جهد اللمس المسموح',
                              'Safe: within IEEE 80 permissible touch limit',
                            )
                          : AppStrings.tr(
                              isAr,
                              'يتجاوز حد جهد اللمس المسموح وفق IEEE 80',
                              'Exceeds IEEE 80 permissible touch voltage limit',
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
    required double width,
    required TextEditingController controller,
    required String label,
    required String hint,
    String? errorText,
    bool isInt = false,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        keyboardType: isInt
            ? TextInputType.number
            : const TextInputType.numberWithOptions(decimal: true),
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
    String? subtitle,
  }) {
    final borderColor = accentColor != null
        ? accentColor.withValues(alpha: 0.65)
        : (isDark ? AppColors.borderNavy : AppColors.lightBorder);

    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceNavy : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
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
              valueLtr,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                color: accentColor ?? AppColors.electricCyan,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: accentColor ?? AppColors.textSecondaryDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
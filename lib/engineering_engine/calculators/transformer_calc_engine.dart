import 'dart:math' as math;
import '../models/calculation_result.dart';

class TransformerCalcInput {
  final bool isThreePhase;
  final double ratedKva;
  final double primaryVoltageV;
  final double secondaryVoltageV;
  final double impedancePercentZ;

  /// نسبة المقاومة الأومية للمحول R% (المرجع القياسي التوزيعي ≈ 1%)
  final double resistancePercentR;

  final double actualLoadKw;
  final double loadPowerFactor;

  /// قوة قصر الشبكة الابتدائية بالميجا فولت أمبير (MVA)
  /// إذا كانت null تُعامل الشبكة الابتدائية كمصدر لانهائي القوة (Infinite Bus: Z_net = 0)
  final double? primaryShortCircuitMva;

  /// كفاءة المحول % (اختيارية للعرض/حساب الفواقد إن وُجدت)
  final double? efficiencyPercent;

  const TransformerCalcInput({
    required this.isThreePhase,
    required this.ratedKva,
    required this.primaryVoltageV,
    required this.secondaryVoltageV,
    required this.impedancePercentZ,
    required this.resistancePercentR,
    required this.actualLoadKw,
    required this.loadPowerFactor,
    this.primaryShortCircuitMva,
    this.efficiencyPercent,
  });
}

class TransformerCalcOutput {
  final double ratedKva;
  final double primaryCurrentA;
  final double secondaryCurrentA;
  final double voltageRatio;
  final double secondaryShortCircuitKa;
  final double primaryShortCircuitKa;
  final double shortCircuitMva;
  final double actualLoadKva;
  final double loadingPercent;
  final double voltageRegulationPercent;
  final double maxRecommendedContinuousKva;

  final double resistancePercentR;
  final double reactancePercentX;
  final double? primaryShortCircuitMva;
  final double totalShortCircuitImpedancePercent;
  final bool isInfinitePrimaryBus;
  final bool isOverloaded;
  final bool isAboveRecommendedContinuousLoad;
  final CalculationResult report;

  const TransformerCalcOutput({
    required this.ratedKva,
    required this.primaryCurrentA,
    required this.secondaryCurrentA,
    required this.voltageRatio,
    required this.secondaryShortCircuitKa,
    required this.primaryShortCircuitKa,
    required this.shortCircuitMva,
    required this.actualLoadKva,
    required this.loadingPercent,
    required this.voltageRegulationPercent,
    required this.maxRecommendedContinuousKva,
    required this.resistancePercentR,
    required this.reactancePercentX,
    required this.primaryShortCircuitMva,
    required this.totalShortCircuitImpedancePercent,
    required this.isInfinitePrimaryBus,
    required this.isOverloaded,
    required this.isAboveRecommendedContinuousLoad,
    required this.report,
  });

  factory TransformerCalcOutput.invalid(String errorAr, String errorEn) {
    return TransformerCalcOutput(
      ratedKva: 0,
      primaryCurrentA: 0,
      secondaryCurrentA: 0,
      voltageRatio: 0,
      secondaryShortCircuitKa: 0,
      primaryShortCircuitKa: 0,
      shortCircuitMva: 0,
      actualLoadKva: 0,
      loadingPercent: 0,
      voltageRegulationPercent: 0,
      maxRecommendedContinuousKva: 0,
      resistancePercentR: 0,
      reactancePercentX: 0,
      primaryShortCircuitMva: null,
      totalShortCircuitImpedancePercent: 0,
      isInfinitePrimaryBus: true,
      isOverloaded: false,
      isAboveRecommendedContinuousLoad: false,
      report: CalculationResult.error(errorAr, errorEn),
    );
  }
}

class TransformerCalcEngine {
  static const double sqrt3 = 1.7320508075688772;

  static const List<double> standardRatingsKva = [
    50,
    100,
    160,
    250,
    315,
    400,
    500,
    630,
    800,
    1000,
    1250,
    1600,
    2000,
    2500,
    3150,
  ];

  static double roundTo(double value, int decimals) {
    final factor = math.pow(10, decimals).toDouble();
    return (value * factor).round() / factor;
  }

  static TransformerCalcOutput calculate(
    TransformerCalcInput input, {
    String standardCode = 'IEC 60076 / IEC 60909',
  }) {
    // 1. التحقق الصارم من المدخلات بدون افتراضات أو تعديل صامت
    if (input.ratedKva <= 0) {
      return TransformerCalcOutput.invalid(
        'يجب أن تكون القدرة المقننة للمحول (kVA) أكبر من الصفر.',
        'Transformer rated power (kVA) must be greater than zero.',
      );
    }
    if (input.primaryVoltageV <= 0 || input.secondaryVoltageV <= 0) {
      return TransformerCalcOutput.invalid(
        'يجب أن يكون الجهد الابتدائي والثانوي أكبر من الصفر.',
        'Primary and secondary voltages must be greater than zero.',
      );
    }
    if (input.impedancePercentZ <= 0 || input.impedancePercentZ > 50.0) {
      return TransformerCalcOutput.invalid(
        'نسبة المعاوقة (Z%) يجب أن تكون أكبر من 0 ولا تتجاوز 50%.',
        'Impedance percentage (Z%) must be in (0, 50].',
      );
    }
    if (input.resistancePercentR < 0 ||
        input.resistancePercentR > input.impedancePercentZ) {
      return TransformerCalcOutput.invalid(
        'نسبة المقاومة (R%) يجب أن تكون بين 0 ونسبة المعاوقة (Z%).',
        'Resistance percentage (R%) must be between 0 and impedance (Z%).',
      );
    }
    if (input.actualLoadKw < 0) {
      return TransformerCalcOutput.invalid(
        'الحمل الفعلي (kW) لا يمكن أن يكون سالباً.',
        'Actual load (kW) cannot be negative.',
      );
    }
    if (input.loadPowerFactor <= 0 || input.loadPowerFactor > 1.0) {
      return TransformerCalcOutput.invalid(
        'معامل قدرة الحمل يجب أن يكون أكبر من 0 ولا يتجاوز 1.0.',
        'Load power factor must be in (0, 1.0].',
      );
    }
    if (input.primaryShortCircuitMva != null &&
        input.primaryShortCircuitMva! <= 0) {
      return TransformerCalcOutput.invalid(
        'قوة قصر الشبكة الابتدائية (MVA) يجب أن تكون أكبر من الصفر أو تُترك فارغة (لانهائية).',
        'Primary network short-circuit power (MVA) must be > 0 or left empty (infinite bus).',
      );
    }
    if (input.efficiencyPercent != null &&
        (input.efficiencyPercent! <= 0 || input.efficiencyPercent! > 100.0)) {
      return TransformerCalcOutput.invalid(
        'كفاءة المحول (%) يجب أن تكون بين 0 و 100%.',
        'Transformer efficiency (%) must be in (0, 100].',
      );
    }

    final kva = input.ratedKva;
    final v1 = input.primaryVoltageV;
    final v2 = input.secondaryVoltageV;
    final zPct = input.impedancePercentZ;
    final rPct = input.resistancePercentR;
    final pf = input.loadPowerFactor;
    final phaseFactor = input.isThreePhase ? sqrt3 : 1.0;

    // 2. حساب التيارات المقننة ونسبة التحويل
    final i1 = (kva * 1000.0) / (phaseFactor * v1);
    final i2 = (kva * 1000.0) / (phaseFactor * v2);
    final ratio = v1 / v2;

    // 3. حساب المفاعلة الحثية X% بدقة من Z% و R%
    final xPct = math.sqrt(math.max(0.0, (zPct * zPct) - (rPct * rPct)));

    // 4. حساب تيار القصر مع أخذ قوة قصر الشبكة الابتدائية في الاعتبار
    // TODO(IEC 60909-0 Table 1 & Clause 3.3.3): لإجراء دراسة قصر تفصيلية يضاف معامل الجهد c (مثل 1.05/1.10) ومعامل تصحيح المحول KT ونسبة R_Q/X_Q للشبكة.
    final isInfiniteBus = input.primaryShortCircuitMva == null;
    final ratedMva = kva / 1000.0;
    final rTrPu = rPct / 100.0;
    final xTrPu = xPct / 100.0;

    final double zNetPu =
        isInfiniteBus ? 0.0 : (ratedMva / input.primaryShortCircuitMva!);

    // معاوقة القصر الكلية على أساس المحول (بافتراض الشبكة الابتدائية حثية بالأساس X_net ≈ Z_net)
    final zTotalPu = isInfiniteBus
        ? (zPct / 100.0)
        : math.sqrt((rTrPu * rTrPu) + math.pow(xTrPu + zNetPu, 2));
    final zTotalPct = zTotalPu * 100.0;

    final iscSecondaryKa = (i2 / zTotalPu) / 1000.0;
    final iscPrimaryKa = (i1 / zTotalPu) / 1000.0;
    final scMva = ratedMva / zTotalPu;

    // 5. حساب التحميل (Loading)
    final loadKva = input.actualLoadKw / pf;
    final loadingPct = (loadKva / kva) * 100.0;
    final loadingRatio = loadingPct / 100.0;
    final maxRecommendedKva = kva * 0.80;

    // 6. حساب تنظيم الجهد (Voltage Regulation) للحمل الحثي (Lagging PF)
    // VR% = β × (R% · cosφ + X% · sinφ)
    final sinPhi = math.sqrt(math.max(0.0, 1.0 - (pf * pf)));
    final vrPct = loadingRatio * (rPct * pf + xPct * sinPhi);

    // 7. التحذيرات والافتراضات الصريحة
    final isOverloaded = loadingPct > 100.0;
    final isAboveContinuous = loadingPct > 80.0;

    final warningsAr = <String>[];
    final warningsEn = <String>[];
    final structuredWarnings = <EngineWarning>[];

    if (isOverloaded) {
      final ar =
          'تحذير حرج: نسبة تحميل المحول (${roundTo(loadingPct, 1).toStringAsFixed(1)}%) تتجاوز قدرته المقننة (100%)؛ يلزم ترقية سعة المحول أو تخفيف الأحمال.';
      final en =
          'Critical Warning: Transformer loading (${roundTo(loadingPct, 1).toStringAsFixed(1)}%) exceeds rated capacity (100%); upgrade rating or shed load.';
      warningsAr.add(ar);
      warningsEn.add(en);
      structuredWarnings.add(
        EngineWarning(
          code: 'TX_OVERLOADED',
          messageAr: ar,
          messageEn: en,
          isCritical: true,
        ),
      );
    } else if (isAboveContinuous) {
      final ar =
          'تنبيه: نسبة التحميل (${roundTo(loadingPct, 1).toStringAsFixed(1)}%) تتجاوز حد التشغيل المستمر الموصى به (80% = ${roundTo(maxRecommendedKva, 1).toStringAsFixed(1)} kVA)؛ راجع دليل التحميل IEC 60076-7 وظروف التبريد.';
      final en =
          'Warning: Loading (${roundTo(loadingPct, 1).toStringAsFixed(1)}%) exceeds recommended 80% continuous margin (${roundTo(maxRecommendedKva, 1).toStringAsFixed(1)} kVA); check IEC 60076-7 cooling limits.';
      warningsAr.add(ar);
      warningsEn.add(en);
      structuredWarnings.add(
        EngineWarning(
          code: 'TX_ABOVE_80_PCT',
          messageAr: ar,
          messageEn: en,
        ),
      );
    }

    if (vrPct > 5.0) {
      final ar =
          'تنبيه: تنظيم الجهد (${roundTo(vrPct, 2).toStringAsFixed(2)}%) يتجاوز 5%؛ قد يلزم ضبط مغير الجهد (Tap Changer) أو تقليل التحميل.';
      final en =
          'Warning: Voltage regulation (${roundTo(vrPct, 2).toStringAsFixed(2)}%) exceeds 5%; consider tap changer adjustment or load reduction.';
      warningsAr.add(ar);
      warningsEn.add(en);
      structuredWarnings.add(
        EngineWarning(
          code: 'TX_HIGH_VOLTAGE_REGULATION',
          messageAr: ar,
          messageEn: en,
        ),
      );
    }

    final assumptions = <Assumption>[
      Assumption(
        parameter: 'Impedance Components / مكونات المعاوقة',
        assumedValue:
            'Z = ${zPct.toStringAsFixed(2)}%, R = ${rPct.toStringAsFixed(2)}%, X = ${roundTo(xPct, 2).toStringAsFixed(2)}%',
        reasonAr: 'تم حساب المفاعلة X% بدقة من Z% و R% المدخلين (X = √(Z² − R²)).',
        reasonEn: 'Reactance X% computed exactly from entered Z% and R% (X = √(Z² − R²)).',
      ),
      Assumption(
        parameter: 'Primary Grid Fault Level / قوة قصر الشبكة الابتدائية',
        assumedValue: isInfiniteBus
            ? 'لانهائية (Infinite Bus: Z_net = 0)'
            : '${input.primaryShortCircuitMva!.toStringAsFixed(1)} MVA (Z_net = ${(zNetPu * 100).toStringAsFixed(3)}%)',
        reasonAr: isInfiniteBus
            ? 'تم اعتبار الشبكة الابتدائية لانهائية القوة (أسوأ حالة لتيار القصر الثانوي Isc) مع معامل جهد c = 1.0.'
            : 'تم تضمين معاوقة الشبكة الابتدائية (بافتراضها حثية بالأساس) مع معاوقة المحول لحساب Isc بمعامل جهد c = 1.0.',
        reasonEn: isInfiniteBus
            ? 'Primary supply treated as infinite bus (worst-case secondary Isc) with voltage factor c = 1.0.'
            : 'Upstream grid impedance (assumed predominantly inductive) combined with transformer impedance at c = 1.0.',
      ),
      Assumption(
        parameter: 'Voltage Regulation Basis / أساس تنظيم الجهد',
        assumedValue: 'حمل حثي متأخر (Lagging PF = ${pf.toStringAsFixed(2)})',
        reasonAr: 'تم حساب تنظيم الجهد بالصيغة التقريبية القياسية β·(R%·cosφ + X%·sinφ).',
        reasonEn: 'Calculated using standard lagging-load formula β·(R%·cosφ + X%·sinφ).',
      ),
      const Assumption(
        parameter: 'Continuous Loading Guideline / حد التحميل المستمر',
        assumedValue: '80% من القدرة المقننة',
        reasonAr: 'توصية تشغيلية لإطالة عمر العزل وترك هامش للتوسع المستقبلي (IEC 60076-7).',
        reasonEn: 'Recommended continuous loading margin for insulation longevity and future growth (IEC 60076-7).',
      ),
    ];

    // 8. خطوات الحل والمؤشرات
    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'تيار الابتدائي المقنن (I1)',
        titleEn: 'Primary Rated Current (I1)',
        formulaUsed: input.isThreePhase ? 'I1 = S / (√3 × V1)' : 'I1 = S / V1',
        substitution:
            '${(kva * 1000).toStringAsFixed(0)} / (${phaseFactor.toStringAsFixed(4)} × ${v1.toStringAsFixed(0)})',
        resultWithUnit: '${roundTo(i1, 2).toStringAsFixed(2)} A',
      ),
      CalculationStep(
        titleAr: 'تيار الثانوي المقنن (I2) ونسبة التحويل',
        titleEn: 'Secondary Rated Current (I2) & Ratio',
        formulaUsed: input.isThreePhase
            ? 'I2 = S / (√3 × V2) ,  a = V1 / V2'
            : 'I2 = S / V2 ,  a = V1 / V2',
        substitution:
            '${(kva * 1000).toStringAsFixed(0)} / (${phaseFactor.toStringAsFixed(4)} × ${v2.toStringAsFixed(0)}) | ${v1.toStringAsFixed(0)} / ${v2.toStringAsFixed(0)}',
        resultWithUnit:
            '${roundTo(i2, 1).toStringAsFixed(1)} A | Ratio: ${roundTo(ratio, 2)}',
      ),
      CalculationStep(
        titleAr: 'تيار القصر الثانوي (Isc)',
        titleEn: 'Secondary Short-Circuit Current (Isc)',
        formulaUsed: isInfiniteBus
            ? 'Isc = I2 / Z_pu'
            : 'Z_tot = √(R_pu² + (X_pu + S_r/S_sc,net)²) ,  Isc = I2 / Z_tot',
        substitution:
            '${roundTo(i2, 2).toStringAsFixed(2)} / ${zTotalPu.toStringAsFixed(4)} (Z_tot = ${roundTo(zTotalPct, 2).toStringAsFixed(2)}%)',
        resultWithUnit: '${roundTo(iscSecondaryKa, 2).toStringAsFixed(2)} kA',
      ),
      CalculationStep(
        titleAr: 'نسبة التحميل الفعلي (Loading %)',
        titleEn: 'Actual Loading Percentage',
        formulaUsed: 'S_load = P / PF ,  Loading% = (S_load / S_rated) × 100',
        substitution:
            '(${input.actualLoadKw.toStringAsFixed(1)} / $pf) / ${kva.toStringAsFixed(0)} × 100',
        resultWithUnit:
            '${roundTo(loadingPct, 1).toStringAsFixed(1)} % (${roundTo(loadKva, 1).toStringAsFixed(1)} kVA)',
      ),
      CalculationStep(
        titleAr: 'تنظيم الجهد (VR%)',
        titleEn: 'Voltage Regulation (VR%)',
        formulaUsed: 'X% = √(Z%² − R%²) ,  VR% = β × (R%·cosφ + X%·sinφ)',
        substitution:
            '${loadingRatio.toStringAsFixed(4)} × (${rPct.toStringAsFixed(2)}×${pf.toStringAsFixed(2)} + ${xPct.toStringAsFixed(2)}×${sinPhi.toStringAsFixed(4)})',
        resultWithUnit: '${roundTo(vrPct, 2).toStringAsFixed(2)} %',
      ),
    ];

    final metrics = <OutputMetric>[
      OutputMetric(
        symbol: 'I1',
        labelAr: 'تيار الابتدائي المقنن',
        labelEn: 'Primary Rated Current',
        value: roundTo(i1, 2),
        unit: 'A',
      ),
      OutputMetric(
        symbol: 'I2',
        labelAr: 'تيار الثانوي المقنن',
        labelEn: 'Secondary Rated Current',
        value: roundTo(i2, 1),
        unit: 'A',
      ),
      OutputMetric(
        symbol: 'a',
        labelAr: 'نسبة التحويل',
        labelEn: 'Voltage Ratio',
        value: roundTo(ratio, 2),
        unit: ':1',
      ),
      OutputMetric(
        symbol: 'Isc2',
        labelAr: 'تيار القصر الثانوي',
        labelEn: 'Secondary Short-Circuit Current',
        value: roundTo(iscSecondaryKa, 2),
        unit: 'kA',
      ),
      OutputMetric(
        symbol: 'S_load',
        labelAr: 'الحمل الظاهري الفعلي',
        labelEn: 'Actual Load',
        value: roundTo(loadKva, 1),
        unit: 'kVA',
      ),
      OutputMetric(
        symbol: 'Load%',
        labelAr: 'نسبة التحميل',
        labelEn: 'Loading Percentage',
        value: roundTo(loadingPct, 1),
        unit: '%',
      ),
      OutputMetric(
        symbol: 'VR%',
        labelAr: 'تنظيم الجهد',
        labelEn: 'Voltage Regulation',
        value: roundTo(vrPct, 2),
        unit: '%',
      ),
      OutputMetric(
        symbol: 'X%',
        labelAr: 'المفاعلة الحثية للمحول',
        labelEn: 'Transformer Reactance',
        value: roundTo(xPct, 2),
        unit: '%',
      ),
    ];

    return TransformerCalcOutput(
      ratedKva: kva,
      primaryCurrentA: i1,
      secondaryCurrentA: i2,
      voltageRatio: ratio,
      secondaryShortCircuitKa: iscSecondaryKa,
      primaryShortCircuitKa: iscPrimaryKa,
      shortCircuitMva: scMva,
      actualLoadKva: loadKva,
      loadingPercent: loadingPct,
      voltageRegulationPercent: vrPct,
      maxRecommendedContinuousKva: maxRecommendedKva,
      resistancePercentR: rPct,
      reactancePercentX: xPct,
      primaryShortCircuitMva: input.primaryShortCircuitMva,
      totalShortCircuitImpedancePercent: zTotalPct,
      isInfinitePrimaryBus: isInfiniteBus,
      isOverloaded: isOverloaded,
      isAboveRecommendedContinuousLoad: isAboveContinuous,
      report: CalculationResult(
        isSuccess: true,
        metrics: metrics,
        steps: steps,
        warningsAr: warningsAr,
        warningsEn: warningsEn,
        structuredWarnings: structuredWarnings,
        assumptions: assumptions,
        standardRef: standardCode,
        standardReferenceDetails: const StandardReference(
          code: 'IEC 60076 / IEC 60909',
          edition: '2016',
          clause: 'Power Transformers & Short-Circuit Currents',
        ),
        confidenceLevel: ConfidenceLevel.deterministic,
      ),
    );
  }
}
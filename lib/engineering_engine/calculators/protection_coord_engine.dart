import '../models/calculation_result.dart';

enum ProtectiveDeviceCategory { mcb, mccb, acb, rcbo, rccb, fuseG, motorOverload }

enum LoadApplicationCurve {
  resistiveCurveB, // Curve B (3-5 In): سخانات، إنارة، دوائر سكنية
  inductiveCurveC, // Curve C (5-10 In): مآخذ، تكييف، أحمال تجارية عامة
  highInrushCurveD, // Curve D (10-20 In): محركات، محولات، تيارات بدء عالية
}

class ProtectionInput {
  final double designCurrentIb;
  final double cableDeratedAmpacityIz;
  final double prospectiveShortCircuitKa;
  final LoadApplicationCurve loadCurveType;
  final int rcdSensitivityMa; // 0 (none), 30, 100, 300 mA
  final double? upstreamBreakerRatingA;
  final bool isMotorCircuit;
  final bool requiresAdjustableOverload;

  const ProtectionInput({
    required this.designCurrentIb,
    required this.cableDeratedAmpacityIz,
    this.prospectiveShortCircuitKa = 10.0,
    this.loadCurveType = LoadApplicationCurve.inductiveCurveC,
    this.rcdSensitivityMa = 30,
    this.upstreamBreakerRatingA,
    this.isMotorCircuit = false,
    this.requiresAdjustableOverload = false,
  });
}

class ProtectionCoordinationOutput {
  final String recommendedDeviceFamily; // MCB, MCCB, ACB
  final bool isMcb;
  final int nominalRatingInAmps;
  final String tripCurveCode; // B, C, D, or Electronic LSI
  final int recommendedBreakingCapacityKa; // Icu (kA)
  final double magneticTripMinAmps;
  final double magneticTripMaxAmps;

  /// تيار الفصل التقليدي I2 (1.45×In للـ MCB و 1.30×In للـ MCCB/ACB)
  final double conventionalTripCurrentI2Amps;

  /// الحد الحراري الأقصى للكابل (1.45 × Iz)
  final double maxCableConventionalLimitAmps;

  /// هل يوجد ضبط أوفرلود حراري قابل للتعديل؟ (يُخفى مع MCB العادي)
  final bool hasAdjustableOverload;
  final double thermalOverloadMinAmps;
  final double thermalOverloadMaxAmps;

  final int recommendedRcdMa;

  /// شرط 1: Ib <= In <= Iz
  final bool isNominalWithinAmpacity;

  /// شرط 2: I2 <= 1.45 * Iz
  final bool isConventionalTripProtected;

  /// الامتثال الكلي لحماية الكابل (شرط 1 + شرط 2 معاً)
  final bool isCableProtected;

  /// فحص نسبة مبدئي فقط (لا يغني عن جداول الشركة المصنعة)
  final bool isSelectivityAchieved;
  final String selectivityNoteAr;
  final String selectivityNoteEn;

  final CalculationResult report;

  const ProtectionCoordinationOutput({
    required this.recommendedDeviceFamily,
    required this.isMcb,
    required this.nominalRatingInAmps,
    required this.tripCurveCode,
    required this.recommendedBreakingCapacityKa,
    required this.magneticTripMinAmps,
    required this.magneticTripMaxAmps,
    required this.conventionalTripCurrentI2Amps,
    required this.maxCableConventionalLimitAmps,
    required this.hasAdjustableOverload,
    required this.thermalOverloadMinAmps,
    required this.thermalOverloadMaxAmps,
    required this.recommendedRcdMa,
    required this.isNominalWithinAmpacity,
    required this.isConventionalTripProtected,
    required this.isCableProtected,
    required this.isSelectivityAchieved,
    required this.selectivityNoteAr,
    required this.selectivityNoteEn,
    required this.report,
  });

  factory ProtectionCoordinationOutput.invalid(String errorAr, String errorEn) {
    return ProtectionCoordinationOutput(
      recommendedDeviceFamily: '',
      isMcb: false,
      nominalRatingInAmps: 0,
      tripCurveCode: '',
      recommendedBreakingCapacityKa: 0,
      magneticTripMinAmps: 0,
      magneticTripMaxAmps: 0,
      conventionalTripCurrentI2Amps: 0,
      maxCableConventionalLimitAmps: 0,
      hasAdjustableOverload: false,
      thermalOverloadMinAmps: 0,
      thermalOverloadMaxAmps: 0,
      recommendedRcdMa: 0,
      isNominalWithinAmpacity: false,
      isConventionalTripProtected: false,
      isCableProtected: false,
      isSelectivityAchieved: false,
      selectivityNoteAr: 'راجع جداول الانتقائية للشركة المصنعة',
      selectivityNoteEn: 'Consult manufacturer selectivity tables',
      report: CalculationResult.error(errorAr, errorEn),
    );
  }
}

class ProtectionCoordEngine {
  static const List<int> standardRatingsA = [
    6,
    10,
    16,
    20,
    25,
    32,
    40,
    50,
    63,
    80,
    100,
    125,
    160,
    200,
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
    3200,
  ];

  static const List<int> standardBreakingCapacitiesKa = [
    6,
    10,
    16,
    25,
    36,
    50,
    65,
    85,
    100,
  ];

  static ProtectionCoordinationOutput evaluate(
    ProtectionInput input, {
    String standardCode = 'IEC 60364-4-43 / IEC 60947-2',
  }) {
    // 0. التحقق الصارم من المدخلات
    if (input.designCurrentIb <= 0) {
      return ProtectionCoordinationOutput.invalid(
        'يجب أن يكون تيار التصميم Ib (A) أكبر من الصفر.',
        'Design current Ib (A) must be greater than zero.',
      );
    }
    if (input.cableDeratedAmpacityIz <= 0) {
      return ProtectionCoordinationOutput.invalid(
        'يجب أن تكون السعة التيارية للكابل Iz (A) أكبر من الصفر.',
        'Cable derated ampacity Iz (A) must be greater than zero.',
      );
    }
    if (input.prospectiveShortCircuitKa <= 0) {
      return ProtectionCoordinationOutput.invalid(
        'يجب أن يكون تيار القصر المتوقع Isc (kA) أكبر من الصفر.',
        'Prospective short-circuit current Isc (kA) must be greater than zero.',
      );
    }
    if (input.upstreamBreakerRatingA != null &&
        input.upstreamBreakerRatingA! <= 0) {
      return ProtectionCoordinationOutput.invalid(
        'يجب أن يكون مقنن القاطع الرئيسي (A) أكبر من الصفر.',
        'Upstream breaker rating (A) must be greater than zero.',
      );
    }

    // 1. حساب القيمة المطلوبة للقاطع (In)
    final double requiredIn = input.isMotorCircuit
        ? input.designCurrentIb * 1.25
        : input.designCurrentIb;

    // 2. اختيار القيمة المقننة القياسية للقاطع (In >= requiredIn)
    int selectedIn = standardRatingsA.last;
    for (final rating in standardRatingsA) {
      if (rating >= requiredIn) {
        selectedIn = rating;
        break;
      }
    }

    // 3. تحديد فئة القاطع المناسبة (MCB vs MCCB vs ACB)
    // اختيار MCCB إذا تجاوز تيار القصر 10 kA أو تجاوز In 125 A أو عند الحاجة لضبط أوفرلود
    String deviceFamily = 'MCB (IEC 60898-1)';
    bool isMcb = true;
    if (selectedIn > 630 || input.prospectiveShortCircuitKa > 65.0) {
      deviceFamily = 'ACB - Air Circuit Breaker (IEC 60947-2)';
      isMcb = false;
    } else if (selectedIn > 125 ||
        input.prospectiveShortCircuitKa > 10.0 ||
        input.requiresAdjustableOverload) {
      deviceFamily = 'MCCB - Molded Case Breaker (IEC 60947-2)';
      isMcb = false;
    }

    // 4. تحديد منحنى الفصل المغناطيسي (Trip Curve)
    // لأحمال المحركات: اقتراح Curve D أو حماية محرك مستقلة (MPCB / أوفرلود حراري)
    String curveCode = 'Curve C (5–10 In)';
    double magMinFactor = 5.0;
    double magMaxFactor = 10.0;

    if (input.isMotorCircuit) {
      curveCode = 'Curve D (10–20 In) / MPCB + Thermal Overload';
      magMinFactor = 10.0;
      magMaxFactor = 20.0;
    } else if (input.loadCurveType == LoadApplicationCurve.resistiveCurveB) {
      curveCode = 'Curve B (3–5 In)';
      magMinFactor = 3.0;
      magMaxFactor = 5.0;
    } else if (input.loadCurveType == LoadApplicationCurve.highInrushCurveD) {
      curveCode = 'Curve D (10–20 In)';
      magMinFactor = 10.0;
      magMaxFactor = 20.0;
    }

    // 5. اختيار سعة القطع للقصور (Icu >= Isc × 1.15)
    final targetIcu = input.prospectiveShortCircuitKa * 1.15;
    int selectedIcuKa = standardBreakingCapacitiesKa.last;
    for (final icu in standardBreakingCapacitiesKa) {
      if (icu >= targetIcu) {
        selectedIcuKa = icu;
        break;
      }
    }

    // 6. التحقق من شرطي حماية الكابل وفق IEC 60364-4-43:
    // الشرط الأول: Ib <= In <= Iz
    final bool nominalWithinAmpacity =
        (input.designCurrentIb <= selectedIn) &&
            (selectedIn <= input.cableDeratedAmpacityIz);

    // الشرط الثاني: I2 <= 1.45 * Iz
    // I2 = 1.45 * In للـ MCB (IEC 60898-1) و 1.30 * In للـ MCCB/ACB (IEC 60947-2)
    final double i2Factor = isMcb ? 1.45 : 1.30;
    final double conventionalTripI2 = selectedIn * i2Factor;
    final double maxCableLimit = 1.45 * input.cableDeratedAmpacityIz;
    final bool conventionalTripProtected = conventionalTripI2 <= maxCableLimit;

    final bool cableProtected =
        nominalWithinAmpacity && conventionalTripProtected;

    // 7. الانتقائية (Selectivity): لا يُجزم بتحققها دون جداول الشركة المصنعة
    const String selectivityNoteAr =
        'راجع جداول الانتقائية للشركة المصنعة (Selectivity Tables)';
    const String selectivityNoteEn =
        'Consult manufacturer selectivity tables';

    bool ratioHeuristicOk = true;
    if (input.upstreamBreakerRatingA != null) {
      ratioHeuristicOk = input.upstreamBreakerRatingA! >= (selectedIn * 1.6);
    }

    // 8. نطاق ضبط الأوفرلود الحراري: يُخفى مع MCB العادي ويظهر مع MCCB/ACB أو دائرة المحرك
    final bool showOverload = !isMcb || input.isMotorCircuit;
    final double olMin = showOverload ? input.designCurrentIb * 0.85 : 0.0;
    final double olMax = showOverload ? input.designCurrentIb * 1.05 : 0.0;

    // 9. التحذيرات
    final warnings = <EngineWarning>[];
    if (!nominalWithinAmpacity) {
      warnings.add(
        EngineWarning(
          code: 'CABLE_OVERLOAD_RISK',
          isCritical: true,
          messageAr:
              'خطر هندسي (IEC 60364-4-43): القاطع المختار ($selectedIn A) أكبر من سعة تحمل الكابل المصححة Iz (${input.cableDeratedAmpacityIz.toStringAsFixed(1)} A)؛ يجب تكبير مقطع الكابل فوراً.',
          messageEn:
              'Critical Violation (IEC 60364-4-43): Breaker rating ($selectedIn A) exceeds cable ampacity Iz (${input.cableDeratedAmpacityIz.toStringAsFixed(1)} A); upsize cable immediately.',
        ),
      );
    }

    if (!conventionalTripProtected) {
      warnings.add(
        EngineWarning(
          code: 'I2_EXCEEDS_145_IZ',
          isCritical: true,
          messageAr:
              'مخالفة شرط الفصل التقليدي (IEC 60364-4-43): I2 (${conventionalTripI2.toStringAsFixed(1)} A) تتجاوز 1.45×Iz (${maxCableLimit.toStringAsFixed(1)} A).',
          messageEn:
              'Conventional trip violation (IEC 60364-4-43): I2 (${conventionalTripI2.toStringAsFixed(1)} A) exceeds 1.45×Iz (${maxCableLimit.toStringAsFixed(1)} A).',
        ),
      );
    }

    if (input.isMotorCircuit &&
        input.loadCurveType != LoadApplicationCurve.highInrushCurveD) {
      warnings.add(
        const EngineWarning(
          code: 'MOTOR_CURVE_RECOMMENDATION',
          messageAr:
              'لأحمال المحركات: يُوصى باستخدام منحنى Curve D أو قاطع حماية محرك مستقل (MPCB) مع ريلاي أوفرلود حراري مضبوط على تيار الحمل الكامل.',
          messageEn:
              'For motor loads: Use Curve D or dedicated motor protection (MPCB) with a thermal overload relay set to FLC.',
        ),
      );
    }

    if (!ratioHeuristicOk) {
      warnings.add(
        EngineWarning(
          code: 'POOR_SELECTIVITY_RATIO',
          messageAr:
              'تنبيه تنسيق مبدئي: القاطع الرئيسي (${input.upstreamBreakerRatingA?.toInt()} A) أقل من 1.6× القاطع الفرعي ($selectedIn A). $selectivityNoteAr.',
          messageEn:
              'Preliminary coordination notice: Upstream breaker (${input.upstreamBreakerRatingA?.toInt()} A) is below 1.6× downstream ($selectedIn A). $selectivityNoteEn.',
        ),
      );
    }

    if (input.rcdSensitivityMa > 0 && input.rcdSensitivityMa < 30) {
      warnings.add(
        const EngineWarning(
          code: 'RCD_INVALID',
          messageAr:
              'تنبيه: حساسية قاطع التسريب الأرضي RCD يجب أن تكون 30 mA على الأقل لحماية الأشخاص.',
          messageEn:
              'Notice: RCD sensitivity should be at least 30 mA for personnel protection.',
        ),
      );
    }

    final assumptions = <Assumption>[
      Assumption(
        parameter: 'Conventional Trip Factor (I2)',
        assumedValue:
            'I2 = ${i2Factor.toStringAsFixed(2)} × In (${isMcb ? "IEC 60898-1 MCB" : "IEC 60947-2 MCCB/ACB"})',
        reasonAr: 'للتحقق من الشرط الثاني لحماية الكابلات I2 ≤ 1.45 × Iz.',
        reasonEn: 'Applied for IEC 60364-4-43 second overload protection rule.',
      ),
      const Assumption(
        parameter: 'Selectivity / الانتقائية',
        assumedValue: 'Manufacturer Tables Required',
        reasonAr: selectivityNoteAr,
        reasonEn: selectivityNoteEn,
      ),
    ];

    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'الشرط الأول لحماية الكابل (Ib ≤ In ≤ Iz)',
        titleEn: 'Cable Protection Rule 1 (Ib ≤ In ≤ Iz)',
        formulaUsed: 'Ib ≤ In ≤ Iz',
        substitution:
            '${input.designCurrentIb.toStringAsFixed(1)} A ≤ $selectedIn A ≤ ${input.cableDeratedAmpacityIz.toStringAsFixed(1)} A',
        resultWithUnit:
            nominalWithinAmpacity ? 'مطابق (PASS)' : 'غير مطابق (FAIL)',
      ),
      CalculationStep(
        titleAr: 'الشرط الثاني لحماية الكابل (I2 ≤ 1.45 × Iz)',
        titleEn: 'Cable Protection Rule 2 (I2 ≤ 1.45 × Iz)',
        formulaUsed: 'I2 = ${i2Factor.toStringAsFixed(2)}·In ≤ 1.45·Iz',
        substitution:
            '${conventionalTripI2.toStringAsFixed(1)} A ≤ ${maxCableLimit.toStringAsFixed(1)} A',
        resultWithUnit:
            conventionalTripProtected ? 'مطابق (PASS)' : 'غير مطابق (FAIL)',
      ),
      CalculationStep(
        titleAr: 'اختيار فئة القاطع وسعة القطع (Icu)',
        titleEn: 'Breaker Family & Breaking Capacity (Icu)',
        formulaUsed: 'Icu ≥ 1.15 × Isc',
        substitution:
            '$selectedIcuKa kA ≥ ${targetIcu.toStringAsFixed(1)} kA (Isc = ${input.prospectiveShortCircuitKa.toStringAsFixed(1)} kA)',
        resultWithUnit: '$selectedIcuKa kA — $deviceFamily',
      ),
      CalculationStep(
        titleAr: 'نطاق الفصل المغناطيسي اللحظي ($curveCode)',
        titleEn: 'Instantaneous Magnetic Trip Threshold ($curveCode)',
        formulaUsed: 'Im = (${magMinFactor.toInt()}–${magMaxFactor.toInt()}) × In',
        substitution:
            '(${magMinFactor.toInt()}–${magMaxFactor.toInt()}) × $selectedIn A',
        resultWithUnit:
            '${(selectedIn * magMinFactor).toStringAsFixed(0)} A – ${(selectedIn * magMaxFactor).toStringAsFixed(0)} A',
      ),
    ];

    final report = CalculationResult(
      isSuccess: true,
      steps: steps,
      structuredWarnings: warnings,
      warningsAr: warnings.map((w) => w.messageAr).toList(),
      warningsEn: warnings.map((w) => w.messageEn).toList(),
      assumptions: assumptions,
      standardRef: standardCode,
      confidenceLevel: ConfidenceLevel.deterministic,
    );

    return ProtectionCoordinationOutput(
      recommendedDeviceFamily: deviceFamily,
      isMcb: isMcb,
      nominalRatingInAmps: selectedIn,
      tripCurveCode: curveCode,
      recommendedBreakingCapacityKa: selectedIcuKa,
      magneticTripMinAmps: selectedIn * magMinFactor,
      magneticTripMaxAmps: selectedIn * magMaxFactor,
      conventionalTripCurrentI2Amps: conventionalTripI2,
      maxCableConventionalLimitAmps: maxCableLimit,
      hasAdjustableOverload: showOverload,
      thermalOverloadMinAmps: olMin,
      thermalOverloadMaxAmps: olMax,
      recommendedRcdMa: input.rcdSensitivityMa,
      isNominalWithinAmpacity: nominalWithinAmpacity,
      isConventionalTripProtected: conventionalTripProtected,
      isCableProtected: cableProtected,
      isSelectivityAchieved: ratioHeuristicOk,
      selectivityNoteAr: selectivityNoteAr,
      selectivityNoteEn: selectivityNoteEn,
      report: report,
    );
  }
}
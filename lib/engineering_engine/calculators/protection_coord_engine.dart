import '../models/calculation_result.dart';

enum ProtectiveDeviceCategory { mcb, mccb, acb, rcbo, rccb, fuseG, motorOverload }

enum LoadApplicationCurve {
  resistiveCurveB,   // Curve B (3-5 In): سخانات، إنارة، دوائر سكنية
  inductiveCurveC,   // Curve C (5-10 In): مآخذ، تكييف، أحمال تجارية عامة
  highInrushCurveD,  // Curve D (10-20 In): محركات، محولات، تيارات بدء عالية
}

class ProtectionInput {
  final double designCurrentIb;
  final double cableDeratedAmpacityIz;
  final double prospectiveShortCircuitKa;
  final LoadApplicationCurve loadCurveType;
  final int rcdSensitivityMa; // 30, 100, 300 mA
  final double? upstreamBreakerRatingA;
  final bool isMotorCircuit;

  const ProtectionInput({
    required this.designCurrentIb,
    required this.cableDeratedAmpacityIz,
    this.prospectiveShortCircuitKa = 10.0,
    this.loadCurveType = LoadApplicationCurve.inductiveCurveC,
    this.rcdSensitivityMa = 30,
    this.upstreamBreakerRatingA,
    this.isMotorCircuit = false,
  });
}

class ProtectionCoordinationOutput {
  final String recommendedDeviceFamily; // MCB, MCCB, ACB
  final int nominalRatingInAmps;
  final String tripCurveCode;           // B, C, D, or Electronic LSI
  final int recommendedBreakingCapacityKa; // Icu (kA)
  final double magneticTripMinAmps;
  final double magneticTripMaxAmps;
  final double thermalOverloadMinAmps;
  final double thermalOverloadMaxAmps;
  final int recommendedRcdMa;
  final bool isCableProtected;          // يحقق Ib <= In <= Iz
  final bool isSelectivityAchieved;     // يحقق التنسيق مع القاطع العمومي
  final CalculationResult report;

  const ProtectionCoordinationOutput({
    required this.recommendedDeviceFamily,
    required this.nominalRatingInAmps,
    required this.tripCurveCode,
    required this.recommendedBreakingCapacityKa,
    required this.magneticTripMinAmps,
    required this.magneticTripMaxAmps,
    required this.thermalOverloadMinAmps,
    required this.thermalOverloadMaxAmps,
    required this.recommendedRcdMa,
    required this.isCableProtected,
    required this.isSelectivityAchieved,
    required this.report,
  });
}

class ProtectionCoordEngine {
  static const List<int> standardRatingsA = [
    6, 10, 16, 20, 25, 32, 40, 50, 63, 80, 100, 125,
    160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000, 2500, 3200
  ];

  static const List<int> standardBreakingCapacitiesKa = [
    6, 10, 16, 25, 36, 50, 65, 85, 100
  ];

  static ProtectionCoordinationOutput evaluate(
    ProtectionInput input, {
    String standardCode = 'IEC 60364-4-43 / IEC 60947-2',
  }) {
    // 1. حساب القيمة المطلوبة للقاطع (In)
    // ✅ للمحركات، نطلب In >= Ib × 1.25 لتجنب الفصل أثناء البدء
    final double requiredIn = input.isMotorCircuit
        ? input.designCurrentIb * 1.25
        : input.designCurrentIb;

    // 2. اختيار القيمة المقننة للقاطع (In >= requiredIn)
    int selectedIn = standardRatingsA.last;
    for (final rating in standardRatingsA) {
      if (rating >= requiredIn) {
        selectedIn = rating;
        break;
      }
    }

    // 3. تحديد فئة القاطع المناسبة (MCB vs MCCB vs ACB)
    String deviceFamily = 'MCB (IEC 60898-1)';
    if (selectedIn > 630 || input.prospectiveShortCircuitKa > 65) {
      deviceFamily = 'ACB - Air Circuit Breaker (IEC 60947-2)';
    } else if (selectedIn > 125 || input.prospectiveShortCircuitKa > 15) {
      deviceFamily = 'MCCB - Molded Case Breaker (IEC 60947-2)';
    }

    // 4. تحديد منحنى الفصل المغناطيسي (Trip Curve)
    String curveCode = 'Curve C (5–10 In)';
    double magMinFactor = 5.0;
    double magMaxFactor = 10.0;
    if (input.loadCurveType == LoadApplicationCurve.resistiveCurveB) {
      curveCode = 'Curve B (3–5 In)';
      magMinFactor = 3.0;
      magMaxFactor = 5.0;
    } else if (input.loadCurveType == LoadApplicationCurve.highInrushCurveD) {
      curveCode = 'Curve D (10–20 In)';
      magMinFactor = 10.0;
      magMaxFactor = 20.0;
    }

    // 5. اختيار سعة القطع للقصور (Breaking Capacity Icu >= Isc * 1.15 safety margin)
    final targetIcu = input.prospectiveShortCircuitKa * 1.15;
    int selectedIcuKa = standardBreakingCapacitiesKa.last;
    for (final icu in standardBreakingCapacitiesKa) {
      if (icu >= targetIcu) {
        selectedIcuKa = icu;
        break;
      }
    }

    // 6. التحقق من قاعدة حماية الكابل (Ib <= In <= Iz)
    final bool cableProtected =
        (input.designCurrentIb <= selectedIn) &&
        (selectedIn <= input.cableDeratedAmpacityIz);

    // 7. فحص الانتقائية والتنسيق مع القاطع الرئيسي (Selectivity: Upstream In >= 1.6 × Downstream In)
    bool selectivityOk = true;
    if (input.upstreamBreakerRatingA != null &&
        input.upstreamBreakerRatingA! > 0) {
      selectivityOk = input.upstreamBreakerRatingA! >= (selectedIn * 1.6);
    }

    // 8. نطاق ضبط الأوفرلود الحراري للمحركات (0.85 إلى 1.05 من تيار الحمل)
    final olMin = input.designCurrentIb * 0.85;
    final olMax = input.designCurrentIb * 1.05;

    final warnings = <EngineWarning>[];
    if (!cableProtected) {
      warnings.add(EngineWarning(
        code: 'CABLE_OVERLOAD_RISK',
        isCritical: true,
        messageAr:
            'خطر هندسي (IEC 60364-4-43): القاطع المختار ($selectedIn A) أكبر من سعة تحمل الكابل الفعلية (${input.cableDeratedAmpacityIz.toStringAsFixed(1)} A)! يجب تكبير مقطع الكابل فوراً.',
        messageEn:
            'Critical Violation (IEC 60364-4-43): Breaker rating ($selectedIn A) exceeds cable ampacity Iz (${input.cableDeratedAmpacityIz.toStringAsFixed(1)} A)! Upsize cable immediately.',
      ));
    }

    if (!selectivityOk) {
      warnings.add(EngineWarning(
        code: 'POOR_SELECTIVITY',
        messageAr:
            'تنبيه تنسيق الحمايات (Selectivity): القاطع الرئيسي (${input.upstreamBreakerRatingA?.toInt()} A) قريب جداً من القاطع الفرعي ($selectedIn A). يُنصح بأن يكون القاطع الرئيسي ≥ ${(selectedIn * 1.6).ceil()} A لمنع الفصل العشوائي.',
        messageEn:
            'Selectivity Warning: Upstream breaker (${input.upstreamBreakerRatingA?.toInt()} A) is too close to downstream ($selectedIn A). Recommended upstream ≥ ${(selectedIn * 1.6).ceil()} A.',
      ));
    }

    // ✅ تحذير إضافي: التأكد من وجود RCD في الدوائر التي تتطلبه
    if (input.rcdSensitivityMa > 0 && input.rcdSensitivityMa < 30) {
      warnings.add(EngineWarning(
        code: 'RCD_INVALID',
        messageAr: 'تنبيه: حساسية الـ RCD يجب أن تكون 30mA على الأقل لحماية الأشخاص.',
        messageEn: 'Notice: RCD sensitivity should be at least 30mA for personnel protection.',
      ));
    }

    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'التحقق من متباينة التنسيق الأساسية بين الحمل والقاطع والكابل',
        titleEn: 'Fundamental Coordination Rule Verification',
        formulaUsed: 'Ib ≤ In ≤ Iz',
        substitution:
            '${input.designCurrentIb.toStringAsFixed(1)} A ≤ $selectedIn A ≤ ${input.cableDeratedAmpacityIz.toStringAsFixed(1)} A',
        resultWithUnit: cableProtected ? 'مطابق (PASS)' : 'غير مطابق (FAIL - كبر الكابل)',
      ),
      CalculationStep(
        titleAr: 'اختيار سعة القطع لتيار القصر (Breaking Capacity Icu)',
        titleEn: 'Short-Circuit Breaking Capacity Selection',
        formulaUsed: 'Icu ≥ Isc_prospective',
        substitution: '$selectedIcuKa kA ≥ ${input.prospectiveShortCircuitKa.toStringAsFixed(1)} kA',
        resultWithUnit: '$selectedIcuKa kA ($deviceFamily)',
      ),
      CalculationStep(
        titleAr: 'نطاق الفصل المغناطيسي اللحظي ($curveCode)',
        titleEn: 'Instantaneous Magnetic Trip Threshold ($curveCode)',
        formulaUsed: 'Im = (${magMinFactor.toInt()} to ${magMaxFactor.toInt()}) × In',
        substitution: '(${magMinFactor.toInt()} to ${magMaxFactor.toInt()}) × $selectedIn A',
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
      standardRef: standardCode,
      confidenceLevel: ConfidenceLevel.deterministic,
    );

    return ProtectionCoordinationOutput(
      recommendedDeviceFamily: deviceFamily,
      nominalRatingInAmps: selectedIn,
      tripCurveCode: curveCode,
      recommendedBreakingCapacityKa: selectedIcuKa,
      magneticTripMinAmps: selectedIn * magMinFactor,
      magneticTripMaxAmps: selectedIn * magMaxFactor,
      thermalOverloadMinAmps: olMin,
      thermalOverloadMaxAmps: olMax,
      recommendedRcdMa: input.rcdSensitivityMa,
      isCableProtected: cableProtected,
      isSelectivityAchieved: selectivityOk,
      report: report,
    );
  }
}
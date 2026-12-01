import 'dart:math' as math;
import '../models/calculation_result.dart';
import 'general_electrical_calc.dart';
import 'voltage_drop_calc.dart';

enum CableInsulation { xlpe90C, pvc70C }

enum CableCoreConfig { singleCore, multiCore }

enum InstallationMethod {
  conduitInWallB1,   // داخل مواسير في الجدار أو على السطح (Method B1/B2)
  clippedDirectC,    // مثبت مباشرة على السطح (Method C)
  undergroundDuctD1, // مدفون تحت الأرض في مواسير أو خندق (Method D1/D2)
  cableTrayE,        // على حوامل كابلات مثقبة (Method E)
  cableLadderF,      // على حوامل كابلات سلمية (Method F) - تبريد أفضل
}

class CableSizingInput {
  final CircuitSystemType systemType;
  final double loadCurrentA;
  final double voltageV;
  final double cableLengthM;
  final ConductorMaterial material;
  final CableInsulation insulation;
  final CableCoreConfig coreConfig;
  final bool isArmored;
  final InstallationMethod installMethod;
  final double ambientTempC;
  final int groupedCircuitsCount;
  final double powerFactor;
  final double maxVoltageDropPercent;
  final double prospectiveIscKa;
  final double faultClearingTimeSec;

  const CableSizingInput({
    this.systemType = CircuitSystemType.threePhaseAc,
    required this.loadCurrentA,
    this.voltageV = 400.0,
    required this.cableLengthM,
    this.material = ConductorMaterial.copper,
    this.insulation = CableInsulation.xlpe90C,
    this.coreConfig = CableCoreConfig.multiCore,
    this.isArmored = true,
    this.installMethod = InstallationMethod.cableTrayE,
    this.ambientTempC = 40.0,
    this.groupedCircuitsCount = 1,
    this.powerFactor = 0.85,
    this.maxVoltageDropPercent = 3.0,
    this.prospectiveIscKa = 10.0,
    this.faultClearingTimeSec = 0.2,
  });
}

class CableSizingResult {
  final double recommendedSizeMm2;
  final double baseAmpacityIz0;
  final double deratedAmpacityIz;
  final double totalDeratingFactor;
  final double tempFactorCa;
  final double groupingFactorCg;
  final double installFactorCi;
  final double minSizeByCurrentMm2;
  final double minSizeByVoltageDropMm2;
  final double minSizeByShortCircuitMm2;
  final VoltageDropOutput voltageDropDetails;
  final bool isSelectionValid;
  final String selectionGoverningReasonAr;
  final String selectionGoverningReasonEn;
  final CalculationResult report;

  const CableSizingResult({
    required this.recommendedSizeMm2,
    required this.baseAmpacityIz0,
    required this.deratedAmpacityIz,
    required this.totalDeratingFactor,
    required this.tempFactorCa,
    required this.groupingFactorCg,
    required this.installFactorCi,
    required this.minSizeByCurrentMm2,
    required this.minSizeByVoltageDropMm2,
    required this.minSizeByShortCircuitMm2,
    required this.voltageDropDetails,
    required this.isSelectionValid,
    required this.selectionGoverningReasonAr,
    required this.selectionGoverningReasonEn,
    required this.report,
  });
}

class CableSizingEngine {
  // سعات التحميل المرجعية (Base Ampacity Iz0 @ 30°C Method C - Cu XLPE 3-Phase)
  static final Map<double, double> _baseCuXlpeAmpacity = {
    1.5: 24, 2.5: 33, 4.0: 45, 6.0: 58, 10.0: 80,
    16.0: 107, 25.0: 138, 35.0: 171, 50.0: 209, 70.0: 269,
    95.0: 328, 120.0: 382, 150.0: 441, 185.0: 506,
    240.0: 599, 300.0: 693,
  };

  static double _getBaseAmpacity(
    double mm2,
    ConductorMaterial mat,
    CableInsulation ins,
    CableCoreConfig core,
  ) {
    double base = _baseCuXlpeAmpacity[mm2] ?? 24.0;
    // تصحيح نوع العزل (PVC 70°C أقل سعة من XLPE 90°C)
    if (ins == CableInsulation.pvc70C) base *= 0.82;
    // تصحيح المعدن (الألومنيوم ~ 0.78 من النحاس)
    if (mat == ConductorMaterial.aluminum) base *= 0.78;
    // الكابلات أحادية القلب في الهواء الطلق لها تبريد أفضل بقليل
    if (core == CableCoreConfig.singleCore) base *= 1.06;
    return base;
  }

  static double _getTempDeratingFactor(double tempC, CableInsulation ins) {
    if (ins == CableInsulation.xlpe90C) {
      if (tempC <= 30) return 1.00;
      if (tempC <= 35) return 0.96;
      if (tempC <= 40) return 0.91;
      if (tempC <= 45) return 0.87;
      if (tempC <= 50) return 0.82;
      return 0.76; // 55°C+
    } else {
      // PVC 70°C
      if (tempC <= 30) return 1.00;
      if (tempC <= 35) return 0.94;
      if (tempC <= 40) return 0.87;
      if (tempC <= 45) return 0.79;
      if (tempC <= 50) return 0.71;
      return 0.61;
    }
  }

  static double _getGroupingFactor(int count) {
    if (count <= 1) return 1.00;
    if (count == 2) return 0.80;
    if (count == 3) return 0.70;
    if (count == 4) return 0.65;
    if (count <= 6) return 0.57;
    return 0.52;
  }

  static double _getInstallationFactor(InstallationMethod method, bool isArmored) {
    switch (method) {
      case InstallationMethod.cableTrayE:
        return 1.00; // حامل مثقب
      case InstallationMethod.cableLadderF:
        return 1.03; // حامل سلمي (تبريد أفضل قليلاً)
      case InstallationMethod.clippedDirectC:
        return 0.95;
      case InstallationMethod.conduitInWallB1:
        return 0.82;
      case InstallationMethod.undergroundDuctD1:
        return isArmored ? 0.86 : 0.80;
    }
  }

  static CableSizingResult sizeCable(
    CableSizingInput input, {
    String standardCode = 'IEC 60364-5-52',
  }) {
    final ca = _getTempDeratingFactor(input.ambientTempC, input.insulation);
    final cg = _getGroupingFactor(input.groupedCircuitsCount);
    final ci = _getInstallationFactor(input.installMethod, input.isArmored);
    final totalDerating = ca * cg * ci;

    // 1. حساب أقل مقطع لتحمل تيار القصر الحراري (Adiabatic Equation: S = Isc * sqrt(t) / k)
    double kFactor = 143.0; // Cu XLPE
    if (input.material == ConductorMaterial.copper &&
        input.insulation == CableInsulation.pvc70C) {
      kFactor = 115.0;
    } else if (input.material == ConductorMaterial.aluminum &&
        input.insulation == CableInsulation.xlpe90C) {
      kFactor = 94.0;
    } else if (input.material == ConductorMaterial.aluminum &&
        input.insulation == CableInsulation.pvc70C) {
      kFactor = 76.0;
    }

    final minShortCircuitArea =
        (input.prospectiveIscKa * 1000.0 * math.sqrt(input.faultClearingTimeSec)) /
            kFactor;

    double? sizeByCurrent;
    double? sizeByVd;
    double? sizeBySc;

    for (final s in VoltageDropCalc.standardCrossSections) {
      if (sizeBySc == null && s >= minShortCircuitArea) {
        sizeBySc = s;
      }

      final iz0 = _getBaseAmpacity(
          s, input.material, input.insulation, input.coreConfig);
      final iz = iz0 * totalDerating;
      if (sizeByCurrent == null && iz >= input.loadCurrentA) {
        sizeByCurrent = s;
      }

      final vdCheck = VoltageDropCalc.calculate(
        VoltageDropInput(
          systemType: input.systemType,
          sourceVoltageV: input.voltageV,
          loadCurrentA: input.loadCurrentA,
          cableLengthM: input.cableLengthM,
          cableSizeMm2: s,
          material: input.material,
          powerFactor: input.powerFactor,
          maxAllowedDropPercent: input.maxVoltageDropPercent,
        ),
      );
      if (sizeByVd == null && vdCheck.isCompliant) {
        sizeByVd = s;
      }
    }

    final sCurrent = sizeByCurrent ?? 300.0;
    final sVd = sizeByVd ?? 300.0;
    final sSc = sizeBySc ?? 1.5;

    // المقطع المختار هو الأكبر بين الفحوصات الثلاثة الإلزامية
    final recommendedMm2 = [sCurrent, sVd, sSc].reduce(math.max);

    String reasonAr = 'محكوم بسعة التيار ومعاملات التصحيح (Ampacity & Derating)';
    String reasonEn = 'Governed by Ampacity & Derating Factors (Iz ≥ Ib)';
    if (recommendedMm2 > sCurrent && recommendedMm2 == sVd) {
      reasonAr =
          'تمت ترقية المقطع من ${sCurrent.toStringAsFixed(1)} إلى ${recommendedMm2.toStringAsFixed(1)} mm² لتجنب تجاوز هبوط الجهد المسموح (${input.maxVoltageDropPercent}%).';
      reasonEn =
          'Upgraded from ${sCurrent.toStringAsFixed(1)} to ${recommendedMm2.toStringAsFixed(1)} mm² to meet Voltage Drop limit (${input.maxVoltageDropPercent}%).';
    } else if (recommendedMm2 > sCurrent && recommendedMm2 == sSc) {
      reasonAr =
          'تمت ترقية المقطع إلى ${recommendedMm2.toStringAsFixed(1)} mm² لتحمل الحرارة الناتجة عن تيار القصر (${input.prospectiveIscKa} kA).';
      reasonEn =
          'Upgraded to ${recommendedMm2.toStringAsFixed(1)} mm² for Short-Circuit Thermal Withstand (${input.prospectiveIscKa} kA).';
    }

    final finalIz0 = _getBaseAmpacity(
      recommendedMm2,
      input.material,
      input.insulation,
      input.coreConfig,
    );
    final finalIz = finalIz0 * totalDerating;

    final finalVd = VoltageDropCalc.calculate(
      VoltageDropInput(
        systemType: input.systemType,
        sourceVoltageV: input.voltageV,
        loadCurrentA: input.loadCurrentA,
        cableLengthM: input.cableLengthM,
        cableSizeMm2: recommendedMm2,
        material: input.material,
        powerFactor: input.powerFactor,
        maxAllowedDropPercent: input.maxVoltageDropPercent,
      ),
      standardCode: standardCode,
    );

    final isValid = finalIz >= input.loadCurrentA && finalVd.isCompliant;
    final warnings = <EngineWarning>[];

    if (!isValid) {
      warnings.add(EngineWarning(
        code: 'PARALLEL_CABLES_NEEDED',
        isCritical: true,
        messageAr:
            'الحمل أو المسافة كبيران جداً لمسار كابل واحد (300 mm²)؛ يلزم استخدام كابلات على التوازي (Parallel Feeders).',
        messageEn:
            'Load or distance exceeds a single 300 mm² cable; use parallel cables per phase.',
      ));
    }

    if (input.material == ConductorMaterial.aluminum && recommendedMm2 < 16.0) {
      warnings.add(EngineWarning(
        code: 'AL_MIN_SIZE',
        messageAr:
            'تنبيه قياسي (IEC 60364-5-52): لا يُنصح باستخدام كابلات ألومنيوم بمقطع أقل من 16 mm² في دوائر القوى.',
        messageEn:
            'Standard Notice (IEC 60364-5-52): Aluminum conductors below 16 mm² are generally not recommended for power circuits.',
      ));
    }

    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'حساب معامل التصحيح الكلي (Ca × Cg × Ci)',
        titleEn: 'Total Derating Factor (Ca × Cg × Ci)',
        formulaUsed: 'C_total = Ca (Temp) × Cg (Grouping) × Ci (Method)',
        substitution:
            '${ca.toStringAsFixed(2)} × ${cg.toStringAsFixed(2)} × ${ci.toStringAsFixed(2)}',
        resultWithUnit: totalDerating.toStringAsFixed(3),
      ),
      CalculationStep(
        titleAr: 'التيار المطلوب من جداول الكابلات قبل التصحيح (Iz0_req)',
        titleEn: 'Required Tabulated Current Before Derating (Iz0_req)',
        formulaUsed: 'Iz0_req = Ib / C_total',
        substitution:
            '${input.loadCurrentA.toStringAsFixed(1)} / ${totalDerating.toStringAsFixed(3)}',
        resultWithUnit:
            '${(input.loadCurrentA / totalDerating).toStringAsFixed(1)} A  ➔  ($sCurrent mm²)',
      ),
      CalculationStep(
        titleAr: 'فحص تحمل القصر الكهربائي الحراري (Adiabatic Check)',
        titleEn: 'Short-Circuit Thermal Withstand Check',
        formulaUsed: 'S_min = (Isc × √t) / k',
        substitution:
            '(${(input.prospectiveIscKa * 1000).toStringAsFixed(0)} × √${input.faultClearingTimeSec}) / ${kFactor.toStringAsFixed(0)}',
        resultWithUnit:
            '${minShortCircuitArea.toStringAsFixed(2)} mm²  ➔  ($sSc mm²)',
      ),
      CalculationStep(
        titleAr: 'فحص هبوط الجهد للمقطع المختار ($recommendedMm2 mm²)',
        titleEn: 'Voltage Drop Verification ($recommendedMm2 mm²)',
        formulaUsed: 'ΔV% ≤ ${input.maxVoltageDropPercent}%',
        substitution: '${finalVd.dropVolts.toStringAsFixed(2)} V',
        resultWithUnit:
            '${finalVd.dropPercent.toStringAsFixed(2)}% (Loss: ${finalVd.powerLossKw.toStringAsFixed(2)} kW)',
      ),
    ];

    final report = CalculationResult(
      isSuccess: true,
      steps: steps,
      structuredWarnings: warnings,
      warningsAr: warnings.map((w) => w.messageAr).toList(),
      warningsEn: warnings.map((w) => w.messageEn).toList(),
      standardRef: standardCode,
      standardReferenceDetails: StandardReference(
        code: standardCode,
        edition: '2020',
        clause: 'Tables B.52.1 to B.52.17',
      ),
      confidenceLevel: ConfidenceLevel.deterministic,
    );

    return CableSizingResult(
      recommendedSizeMm2: recommendedMm2,
      baseAmpacityIz0: finalIz0,
      deratedAmpacityIz: finalIz,
      totalDeratingFactor: totalDerating,
      tempFactorCa: ca,
      groupingFactorCg: cg,
      installFactorCi: ci,
      minSizeByCurrentMm2: sCurrent,
      minSizeByVoltageDropMm2: sVd,
      minSizeByShortCircuitMm2: sSc,
      voltageDropDetails: finalVd,
      isSelectionValid: isValid,
      selectionGoverningReasonAr: reasonAr,
      selectionGoverningReasonEn: reasonEn,
      report: report,
    );
  }
}
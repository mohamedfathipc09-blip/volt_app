import 'dart:math' as math;
import '../models/calculation_result.dart';
import 'general_electrical_calc.dart';
import 'voltage_drop_calc.dart';

export 'voltage_drop_calc.dart'
    show
        CableInsulation,
        CableCoreConfig,
        InstallationMethod,
        ConductorMaterial;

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
  final double frequencyHz;
  final double maxVoltageDropPercent;
  final double prospectiveIscKa;
  final double faultClearingTimeSec;

  const CableSizingInput({
    required this.systemType,
    required this.loadCurrentA,
    required this.voltageV,
    required this.cableLengthM,
    required this.material,
    required this.insulation,
    required this.coreConfig,
    required this.isArmored,
    required this.installMethod,
    required this.ambientTempC,
    required this.groupedCircuitsCount,
    required this.powerFactor,
    required this.frequencyHz,
    required this.maxVoltageDropPercent,
    required this.prospectiveIscKa,
    required this.faultClearingTimeSec,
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

  factory CableSizingResult.invalid(String errorAr, String errorEn) {
    return CableSizingResult(
      recommendedSizeMm2: 0,
      baseAmpacityIz0: 0,
      deratedAmpacityIz: 0,
      totalDeratingFactor: 0,
      tempFactorCa: 0,
      groupingFactorCg: 0,
      installFactorCi: 0,
      minSizeByCurrentMm2: 0,
      minSizeByVoltageDropMm2: 0,
      minSizeByShortCircuitMm2: 0,
      voltageDropDetails: VoltageDropOutput.invalid(errorAr, errorEn),
      isSelectionValid: false,
      selectionGoverningReasonAr: errorAr,
      selectionGoverningReasonEn: errorEn,
      report: CalculationResult.error(errorAr, errorEn),
    );
  }
}

class CableSizingEngine {
  static CableSizingResult sizeCable(
    CableSizingInput input, {
    String standardCode = 'IEC 60364-5-52',
  }) {
    final bool isDc = input.systemType == CircuitSystemType.dc;

    // 1. التحقق الصارم من المدخلات
    if (input.loadCurrentA <= 0) {
      return CableSizingResult.invalid(
        'يجب أن يكون تيار الحمل (A) أكبر من الصفر.',
        'Load current (A) must be greater than zero.',
      );
    }
    if (input.voltageV <= 0) {
      return CableSizingResult.invalid(
        'يجب أن يكون الجهد (V) أكبر من الصفر.',
        'Voltage (V) must be greater than zero.',
      );
    }
    if (input.cableLengthM <= 0) {
      return CableSizingResult.invalid(
        'يجب أن يكون طول الكابل (m) أكبر من الصفر.',
        'Cable length (m) must be greater than zero.',
      );
    }
    if (!isDc && (input.powerFactor <= 0 || input.powerFactor > 1.0)) {
      return CableSizingResult.invalid(
        'معامل القدرة (PF) يجب أن يكون أكبر من 0 ولا يتجاوز 1.0.',
        'Power factor (PF) must be in (0, 1.0].',
      );
    }
    if (!isDc && input.frequencyHz <= 0) {
      return CableSizingResult.invalid(
        'يجب أن يكون التردد (Hz) أكبر من الصفر.',
        'Frequency (Hz) must be greater than zero.',
      );
    }
    if (input.maxVoltageDropPercent <= 0 || input.maxVoltageDropPercent > 20.0) {
      return CableSizingResult.invalid(
        'حد هبوط الجهد المسموح (%) يجب أن يكون بين 0 و 20%.',
        'Max voltage drop (%) must be in (0, 20].',
      );
    }
    if (input.groupedCircuitsCount < 1) {
      return CableSizingResult.invalid(
        'عدد الدوائر المجمعة يجب أن يكون 1 على الأقل.',
        'Grouped circuits count must be at least 1.',
      );
    }
    if (input.prospectiveIscKa <= 0 || input.faultClearingTimeSec <= 0) {
      return CableSizingResult.invalid(
        'تيار القصر (kA) وزمن الفصل (s) يجب أن يكونا أكبر من الصفر.',
        'Prospective short-circuit current (kA) and clearing time (s) must be > 0.',
      );
    }
    final maxTempLimit = input.insulation == CableInsulation.xlpe90C ? 85.0 : 65.0;
    if (input.ambientTempC < -20.0 || input.ambientTempC > maxTempLimit) {
      return CableSizingResult.invalid(
        'درجة الحرارة المحيطة (${input.ambientTempC}°C) خارج النطاق الآمن للعزل المختار.',
        'Ambient temperature (${input.ambientTempC}°C) is outside safe range for selected insulation.',
      );
    }

    final ca = CableAmpacityHelper.getTempDeratingFactor(
      input.ambientTempC,
      input.insulation,
    );
    final cg = CableAmpacityHelper.getGroupingFactor(input.groupedCircuitsCount);
    final ci = CableAmpacityHelper.getInstallationFactor(
      input.installMethod,
      input.isArmored,
    );
    final totalDerating = ca * cg * ci;

    // 2. أقل مقطع لتحمل تيار القصر الحراري (Adiabatic: S = Isc × √t / k)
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

      final iz0 = CableAmpacityHelper.getBaseAmpacity(
        s,
        input.material,
        input.insulation,
        input.coreConfig,
      );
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
          insulation: input.insulation,
          coreConfig: input.coreConfig,
          installMethod: input.installMethod,
          isArmored: input.isArmored,
          ambientTempC: input.ambientTempC,
          groupedCircuitsCount: input.groupedCircuitsCount,
          powerFactor: input.powerFactor,
          frequencyHz: input.frequencyHz,
          maxAllowedDropPercent: input.maxVoltageDropPercent,
        ),
        standardCode: standardCode,
      );
      if (sizeByVd == null && vdCheck.isVoltageDropCompliant) {
        sizeByVd = s;
      }
    }

    final maxStd = VoltageDropCalc.standardCrossSections.last;
    final sCurrent = sizeByCurrent ?? maxStd;
    final sVd = sizeByVd ?? maxStd;
    final sSc = sizeBySc ?? maxStd;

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

    final finalIz0 = CableAmpacityHelper.getBaseAmpacity(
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
        insulation: input.insulation,
        coreConfig: input.coreConfig,
        installMethod: input.installMethod,
        isArmored: input.isArmored,
        ambientTempC: input.ambientTempC,
        groupedCircuitsCount: input.groupedCircuitsCount,
        powerFactor: input.powerFactor,
        frequencyHz: input.frequencyHz,
        maxAllowedDropPercent: input.maxVoltageDropPercent,
      ),
      standardCode: standardCode,
    );

    final isValid = finalIz >= input.loadCurrentA &&
        finalVd.isVoltageDropCompliant &&
        recommendedMm2 >= minShortCircuitArea;

    final warnings = <EngineWarning>[];
    if (!isValid) {
      warnings.add(
        const EngineWarning(
          code: 'PARALLEL_CABLES_NEEDED',
          isCritical: true,
          messageAr:
              'الحمل أو المسافة أو تيار القصر يتجاوز قدرة كابل منفرد (300 mm²)؛ يلزم استخدام كابلات على التوازي (Parallel Feeders).',
          messageEn:
              'Load, distance, or short-circuit withstand exceeds a single 300 mm² cable; use parallel cables per phase.',
        ),
      );
    }

    if (input.material == ConductorMaterial.aluminum && recommendedMm2 < 16.0) {
      warnings.add(
        const EngineWarning(
          code: 'AL_MIN_SIZE',
          messageAr:
              'تنبيه قياسي (IEC 60364-5-52): لا يُنصح باستخدام كابلات ألومنيوم بمقطع أقل من 16 mm² في دوائر القوى.',
          messageEn:
              'Standard Notice (IEC 60364-5-52): Aluminum conductors below 16 mm² are generally not recommended for power circuits.',
        ),
      );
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
            '${(input.loadCurrentA / totalDerating).toStringAsFixed(1)} A  →  ($sCurrent mm²)',
      ),
      CalculationStep(
        titleAr: 'فحص تحمل القصر الكهربائي الحراري (Adiabatic Check)',
        titleEn: 'Short-Circuit Thermal Withstand Check',
        formulaUsed: 'S_min = (Isc × √t) / k',
        substitution:
            '(${(input.prospectiveIscKa * 1000).toStringAsFixed(0)} × √${input.faultClearingTimeSec}) / ${kFactor.toStringAsFixed(0)}',
        resultWithUnit:
            '${minShortCircuitArea.toStringAsFixed(2)} mm²  →  ($sSc mm²)',
      ),
      CalculationStep(
        titleAr: 'فحص هبوط الجهد للمقطع المختار ($recommendedMm2 mm²)',
        titleEn: 'Voltage Drop Verification ($recommendedMm2 mm²)',
        formulaUsed: 'ΔV% ≤ ${input.maxVoltageDropPercent}%',
        substitution:
            '${finalVd.dropVolts.toStringAsFixed(2)} V (X = ${finalVd.reactanceOhmPerKm.toStringAsFixed(3)} Ω/km)',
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
      assumptions: finalVd.report.assumptions,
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
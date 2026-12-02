import 'dart:math' as math;
import '../models/calculation_result.dart';
import 'general_electrical_calc.dart';

enum ConductorMaterial { copper, aluminum }

enum CableInsulation { xlpe90C, pvc70C }

enum CableCoreConfig { singleCore, multiCore }

enum InstallationMethod {
  conduitInWallB1, // داخل مواسير في الجدار أو على السطح (Method B1/B2)
  clippedDirectC, // مثبت مباشرة على السطح (Method C)
  undergroundDuctD1, // مدفون تحت الأرض في مواسير أو خندق (Method D1/D2)
  cableTrayE, // على حوامل كابلات مثقبة (Method E)
  cableLadderF, // على حوامل كابلات سلمية (Method F) - تبريد أفضل
}

/// جداول السعة التيارية ومعاملات التصحيح المشتركة (IEC 60364-5-52)
class CableAmpacityHelper {
  CableAmpacityHelper._();

  // سعات التحميل المرجعية (Base Ampacity Iz0 @ 30°C Method C - Cu XLPE 3-Phase)
  static final Map<double, double> baseCuXlpeAmpacity = {
    1.5: 24,
    2.5: 33,
    4.0: 45,
    6.0: 58,
    10.0: 80,
    16.0: 107,
    25.0: 138,
    35.0: 171,
    50.0: 209,
    70.0: 269,
    95.0: 328,
    120.0: 382,
    150.0: 441,
    185.0: 506,
    240.0: 599,
    300.0: 693,
  };

  static double getBaseAmpacity(
    double mm2,
    ConductorMaterial mat,
    CableInsulation ins,
    CableCoreConfig core,
  ) {
    double base = baseCuXlpeAmpacity[mm2] ?? (18.0 * math.pow(mm2, 0.64));
    if (ins == CableInsulation.pvc70C) base *= 0.82;
    if (mat == ConductorMaterial.aluminum) base *= 0.78;
    if (core == CableCoreConfig.singleCore) base *= 1.06;
    return base;
  }

  static double getTempDeratingFactor(double tempC, CableInsulation ins) {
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

  static double getGroupingFactor(int count) {
    if (count <= 1) return 1.00;
    if (count == 2) return 0.80;
    if (count == 3) return 0.70;
    if (count == 4) return 0.65;
    if (count <= 6) return 0.57;
    return 0.52;
  }

  static double getInstallationFactor(
    InstallationMethod method,
    bool isArmored,
  ) {
    switch (method) {
      case InstallationMethod.cableTrayE:
        return 1.00;
      case InstallationMethod.cableLadderF:
        return 1.03;
      case InstallationMethod.clippedDirectC:
        return 0.95;
      case InstallationMethod.conduitInWallB1:
        return 0.82;
      case InstallationMethod.undergroundDuctD1:
        return isArmored ? 0.86 : 0.80;
    }
  }
}

class VoltageDropInput {
  final CircuitSystemType systemType;
  final double sourceVoltageV;
  final double loadCurrentA;
  final double cableLengthM;
  final double cableSizeMm2;
  final ConductorMaterial material;
  final CableInsulation insulation;
  final CableCoreConfig coreConfig;
  final InstallationMethod installMethod;
  final bool isArmored;
  final double ambientTempC;
  final int groupedCircuitsCount;
  final double powerFactor;
  final double frequencyHz;
  final double maxAllowedDropPercent;

  const VoltageDropInput({
    required this.systemType,
    required this.sourceVoltageV,
    required this.loadCurrentA,
    required this.cableLengthM,
    required this.cableSizeMm2,
    required this.material,
    required this.insulation,
    required this.coreConfig,
    required this.installMethod,
    required this.isArmored,
    required this.ambientTempC,
    required this.groupedCircuitsCount,
    required this.powerFactor,
    required this.frequencyHz,
    required this.maxAllowedDropPercent,
  });
}

class VoltageDropOutput {
  final double dropVolts;
  final double dropPercent;
  final double voltageAtLoad;
  final double resistanceOhmPerKm;
  final double reactanceOhmPerKm;
  final double powerLossKw;
  final double maxCompliantLengthM;

  /// فحص هبوط الجهد وحده (ΔV% ≤ maxAllowedDropPercent)
  final bool isVoltageDropCompliant;

  /// فحص السعة التيارية وحده (Iz ≥ Ib)
  final bool isAmpacityCompliant;

  /// الامتثال الكلي: لا يكون true إلا عند نجاح فحص هبوط الجهد والسعة التيارية معاً
  final bool isCompliant;

  final double baseAmpacityIz0;
  final double deratedAmpacityIz;
  final double tempFactorCa;
  final double groupingFactorCg;
  final double installFactorCi;
  final double totalDeratingFactor;
  final CalculationResult report;

  const VoltageDropOutput({
    required this.dropVolts,
    required this.dropPercent,
    required this.voltageAtLoad,
    required this.resistanceOhmPerKm,
    required this.reactanceOhmPerKm,
    required this.powerLossKw,
    required this.maxCompliantLengthM,
    required this.isVoltageDropCompliant,
    required this.isAmpacityCompliant,
    required this.isCompliant,
    required this.baseAmpacityIz0,
    required this.deratedAmpacityIz,
    required this.tempFactorCa,
    required this.groupingFactorCg,
    required this.installFactorCi,
    required this.totalDeratingFactor,
    required this.report,
  });

  factory VoltageDropOutput.invalid(String errorAr, String errorEn) {
    return VoltageDropOutput(
      dropVolts: 0,
      dropPercent: 0,
      voltageAtLoad: 0,
      resistanceOhmPerKm: 0,
      reactanceOhmPerKm: 0,
      powerLossKw: 0,
      maxCompliantLengthM: 0,
      isVoltageDropCompliant: false,
      isAmpacityCompliant: false,
      isCompliant: false,
      baseAmpacityIz0: 0,
      deratedAmpacityIz: 0,
      tempFactorCa: 0,
      groupingFactorCg: 0,
      installFactorCi: 0,
      totalDeratingFactor: 0,
      report: CalculationResult.error(errorAr, errorEn),
    );
  }
}

class VoltageDropCalc {
  static const double sqrt3 = 1.7320508075688772;

  static const List<double> standardCrossSections = [
    1.5,
    2.5,
    4.0,
    6.0,
    10.0,
    16.0,
    25.0,
    35.0,
    50.0,
    70.0,
    95.0,
    120.0,
    150.0,
    185.0,
    240.0,
    300.0,
  ];

  static double roundTo(double value, int decimals) {
    final factor = math.pow(10, decimals).toDouble();
    return (value * factor).round() / factor;
  }

  /// المقاومة الفعالة عند درجة حرارة التشغيل (Ω/km) وفق IEC 60228
  static double getResistanceOhmPerKm(double mm2, ConductorMaterial mat) {
    final Map<double, double> cuRes = {
      1.5: 14.8,
      2.5: 8.91,
      4.0: 5.57,
      6.0: 3.71,
      10.0: 2.24,
      16.0: 1.41,
      25.0: 0.889,
      35.0: 0.641,
      50.0: 0.473,
      70.0: 0.328,
      95.0: 0.236,
      120.0: 0.188,
      150.0: 0.153,
      185.0: 0.123,
      240.0: 0.094,
      300.0: 0.077,
    };
    final baseCu = cuRes[mm2] ?? (22.5 / mm2);
    return mat == ConductorMaterial.copper ? baseCu : baseCu * 1.64;
  }

  /// المفاعلة الحثية (Ω/km) عند التردد المحدد لكابلات متعددة القلوب في الهواء
  static double getReactanceOhmPerKm(double mm2, double freqHz) {
    final baseX50 = mm2 < 25 ? 0.095 : (mm2 < 95 ? 0.085 : 0.078);
    return baseX50 * (freqHz / 50.0);
  }

  static VoltageDropOutput calculate(
    VoltageDropInput input, {
    String standardCode = 'IEC 60364-5-52',
  }) {
    final bool isDc = input.systemType == CircuitSystemType.dc;
    final bool is3Ph = input.systemType == CircuitSystemType.threePhaseAc;

    // 1. تحقق صارم من المدخلات بدون افتراضات أو تعديل صامت
    if (input.sourceVoltageV <= 0) {
      return VoltageDropOutput.invalid(
        'يجب أن يكون جهد المصدر (V) أكبر من الصفر.',
        'Source voltage (V) must be greater than zero.',
      );
    }
    if (input.loadCurrentA <= 0) {
      return VoltageDropOutput.invalid(
        'يجب أن يكون تيار الحمل (A) أكبر من الصفر.',
        'Load current (A) must be greater than zero.',
      );
    }
    if (input.cableLengthM <= 0) {
      return VoltageDropOutput.invalid(
        'يجب أن يكون طول الكابل (m) أكبر من الصفر.',
        'Cable length (m) must be greater than zero.',
      );
    }
    if (input.cableSizeMm2 <= 0) {
      return VoltageDropOutput.invalid(
        'يجب أن يكون مقطع الكابل (mm²) أكبر من الصفر.',
        'Cable cross-section (mm²) must be greater than zero.',
      );
    }
    if (!isDc && (input.powerFactor <= 0 || input.powerFactor > 1.0)) {
      return VoltageDropOutput.invalid(
        'معامل القدرة (PF) يجب أن يكون أكبر من 0 ولا يتجاوز 1.0.',
        'Power factor (PF) must be in (0, 1.0].',
      );
    }
    if (!isDc && input.frequencyHz <= 0) {
      return VoltageDropOutput.invalid(
        'يجب أن يكون التردد (Hz) أكبر من الصفر.',
        'Frequency (Hz) must be greater than zero.',
      );
    }
    if (input.maxAllowedDropPercent <= 0 || input.maxAllowedDropPercent > 20.0) {
      return VoltageDropOutput.invalid(
        'حد هبوط الجهد المسموح (%) يجب أن يكون بين 0 و 20%.',
        'Max allowed voltage drop (%) must be in (0, 20].',
      );
    }
    if (input.groupedCircuitsCount < 1) {
      return VoltageDropOutput.invalid(
        'عدد الدوائر المجمعة يجب أن يكون 1 على الأقل.',
        'Grouped circuits count must be at least 1.',
      );
    }
    final maxTempLimit = input.insulation == CableInsulation.xlpe90C ? 85.0 : 65.0;
    if (input.ambientTempC < -20.0 || input.ambientTempC > maxTempLimit) {
      return VoltageDropOutput.invalid(
        'درجة الحرارة المحيطة (${input.ambientTempC}°C) خارج النطاق الآمن للعزل المختار.',
        'Ambient temperature (${input.ambientTempC}°C) is outside safe range for selected insulation.',
      );
    }

    // 2. جلب قيم المقاومة والمفاعلة
    final rPerKm = getResistanceOhmPerKm(input.cableSizeMm2, input.material);
    final xPerKm = isDc
        ? 0.0
        : getReactanceOhmPerKm(input.cableSizeMm2, input.frequencyHz);

    // 3. حساب المعاوقة الفعالة وهبوط الجهد
    final cosPhi = isDc ? 1.0 : input.powerFactor;
    final sinPhi = isDc ? 0.0 : math.sqrt(math.max(0.0, 1.0 - (cosPhi * cosPhi)));
    final circuitMultiplier = is3Ph ? sqrt3 : 2.0;
    final effectiveImpedancePerKm =
        isDc ? rPerKm : (rPerKm * cosPhi + xPerKm * sinPhi);

    final dropV = (circuitMultiplier *
            input.cableLengthM *
            input.loadCurrentA *
            effectiveImpedancePerKm) /
        1000.0;

    final dropPct = (dropV / input.sourceVoltageV) * 100.0;
    final vLoad = math.max(0.0, input.sourceVoltageV - dropV);
    final isVdOk = dropPct <= input.maxAllowedDropPercent;

    // 4. فحص السعة التيارية المصححة (Ampacity Check: Iz >= Ib)
    final iz0 = CableAmpacityHelper.getBaseAmpacity(
      input.cableSizeMm2,
      input.material,
      input.insulation,
      input.coreConfig,
    );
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
    final izDerated = iz0 * totalDerating;
    final isAmpacityOk = izDerated >= input.loadCurrentA;

    // الامتثال الكلي لا يتحقق إلا بنجاح هبوط الجهد والسعة التيارية معاً
    final isOverallCompliant = isVdOk && isAmpacityOk;

    // 5. حساب المفاقيد الحرارية وأقصى مسافة مسموحة لهبوط الجهد
    final numConductors = is3Ph ? 3.0 : 2.0;
    final powerLossKw = (numConductors *
            input.loadCurrentA *
            input.loadCurrentA *
            rPerKm *
            (input.cableLengthM / 1000.0)) /
        1000.0;

    final maxAllowedDropV =
        input.sourceVoltageV * (input.maxAllowedDropPercent / 100.0);
    final denominator =
        circuitMultiplier * input.loadCurrentA * effectiveImpedancePerKm;
    final maxLenM =
        denominator > 0 ? (maxAllowedDropV * 1000.0) / denominator : 0.0;

    // 6. التحذيرات والافتراضات الصريحة
    final warnings = <EngineWarning>[];
    if (!isVdOk) {
      warnings.add(
        EngineWarning(
          code: 'VD_EXCEEDED',
          isCritical: true,
          messageAr:
              'هبوط الجهد (${roundTo(dropPct, 2).toStringAsFixed(2)}%) يتجاوز الحد المسموح (${input.maxAllowedDropPercent}%)؛ يلزم زيادة مقطع الكابل أو تقليل المسافة.',
          messageEn:
              'Voltage drop (${roundTo(dropPct, 2).toStringAsFixed(2)}%) exceeds limit (${input.maxAllowedDropPercent}%); increase cable size or reduce length.',
        ),
      );
    }

    if (!isAmpacityOk) {
      warnings.add(
        EngineWarning(
          code: 'AMPACITY_EXCEEDED',
          isCritical: true,
          messageAr:
              'تحذير حرج: السعة التيارية المصححة للكابل Iz (${roundTo(izDerated, 1).toStringAsFixed(1)} A) أقل من تيار الحمل Ib (${roundTo(input.loadCurrentA, 1).toStringAsFixed(1)} A)؛ الكابل غير آمن حرارياً حتى لو كان هبوط الجهد مقبولاً.',
          messageEn:
              'Critical Warning: Derated cable ampacity Iz (${roundTo(izDerated, 1).toStringAsFixed(1)} A) is below load current Ib (${roundTo(input.loadCurrentA, 1).toStringAsFixed(1)} A); thermally unsafe even if voltage drop passes.',
        ),
      );
    }

    final assumptions = <Assumption>[
      Assumption(
        parameter: 'Cable R & X / مقاومة ومفاعلة الكابل',
        assumedValue:
            'R = ${rPerKm.toStringAsFixed(3)} Ω/km, X = ${xPerKm.toStringAsFixed(3)} Ω/km @ ${isDc ? "DC" : "${input.frequencyHz.toStringAsFixed(0)} Hz"}',
        reasonAr: 'قيم قياسية وفق IEC 60228 لكابل متعدد القلوب عند درجة حرارة التشغيل.',
        reasonEn: 'Standard IEC 60228 operating resistance and reactance values.',
      ),
      Assumption(
        parameter: 'Ampacity Derating / معاملات تصحيح السعة',
        assumedValue:
            'Ca=${ca.toStringAsFixed(2)} (${input.ambientTempC.toStringAsFixed(0)}°C), Cg=${cg.toStringAsFixed(2)} (${input.groupedCircuitsCount} circuits), Ci=${ci.toStringAsFixed(2)}',
        reasonAr:
            'تم التحقق من السعة الحرارية المصححة Iz = Iz0 × Ca × Cg × Ci وفق IEC 60364-5-52.',
        reasonEn:
            'Thermal ampacity verified via Iz = Iz0 × Ca × Cg × Ci per IEC 60364-5-52.',
      ),
    ];

    final formulaStr = isDc
        ? 'ΔV = (2 × L × I × R) / 1000'
        : is3Ph
            ? 'ΔV = √3 × L × I × (R·cosφ + X·sinφ) / 1000'
            : 'ΔV = 2 × L × I × (R·cosφ + X·sinφ) / 1000';

    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'مقاومة ومفاعلة الكابل (${input.cableSizeMm2} mm²)',
        titleEn: 'Cable Resistance & Reactance (${input.cableSizeMm2} mm²)',
        formulaUsed: isDc ? 'Z_eff = R' : 'Z_eff = R·cosφ + X·sinφ',
        substitution: isDc
            ? '${rPerKm.toStringAsFixed(3)} Ω/km'
            : '${rPerKm.toStringAsFixed(3)}×${cosPhi.toStringAsFixed(2)} + ${xPerKm.toStringAsFixed(3)}×${sinPhi.toStringAsFixed(3)}',
        resultWithUnit: '${effectiveImpedancePerKm.toStringAsFixed(4)} Ω/km',
      ),
      CalculationStep(
        titleAr: 'حساب هبوط الجهد بالفولت والنسبة المئوية',
        titleEn: 'Voltage Drop (V & %)',
        formulaUsed: formulaStr,
        substitution:
            '${circuitMultiplier.toStringAsFixed(3)} × ${input.cableLengthM.toStringAsFixed(1)} × ${input.loadCurrentA.toStringAsFixed(1)} × ${effectiveImpedancePerKm.toStringAsFixed(4)} / 1000',
        resultWithUnit:
            '${roundTo(dropV, 2).toStringAsFixed(2)} V (${roundTo(dropPct, 2).toStringAsFixed(2)}%)',
      ),
      CalculationStep(
        titleAr: 'فحص السعة التيارية المصححة (Ampacity Check)',
        titleEn: 'Derated Ampacity Check (Iz ≥ Ib)',
        formulaUsed: 'Iz = Iz0 × Ca × Cg × Ci',
        substitution:
            '${iz0.toStringAsFixed(1)} × ${ca.toStringAsFixed(2)} × ${cg.toStringAsFixed(2)} × ${ci.toStringAsFixed(2)}',
        resultWithUnit:
            'Iz = ${roundTo(izDerated, 1).toStringAsFixed(1)} A (${isAmpacityOk ? "≥ Ib ✓" : "< Ib ✗"})',
      ),
    ];

    final metrics = <OutputMetric>[
      OutputMetric(
        symbol: 'ΔV',
        labelAr: 'هبوط الجهد بالفولت',
        labelEn: 'Voltage Drop (V)',
        value: roundTo(dropV, 2),
        unit: 'V',
      ),
      OutputMetric(
        symbol: 'ΔV%',
        labelAr: 'نسبة هبوط الجهد',
        labelEn: 'Voltage Drop (%)',
        value: roundTo(dropPct, 2),
        unit: '%',
      ),
      OutputMetric(
        symbol: 'V_load',
        labelAr: 'الجهد عند الحمل',
        labelEn: 'Voltage at Load',
        value: roundTo(vLoad, 2),
        unit: 'V',
      ),
      OutputMetric(
        symbol: 'Iz',
        labelAr: 'السعة التيارية المصححة',
        labelEn: 'Derated Ampacity (Iz)',
        value: roundTo(izDerated, 1),
        unit: 'A',
      ),
      OutputMetric(
        symbol: 'R',
        labelAr: 'مقاومة الكابل',
        labelEn: 'Cable Resistance',
        value: roundTo(rPerKm, 3),
        unit: 'Ω/km',
      ),
      OutputMetric(
        symbol: 'X',
        labelAr: 'المفاعلة الحثية المستخدمة',
        labelEn: 'Cable Reactance Used',
        value: roundTo(xPerKm, 3),
        unit: 'Ω/km',
      ),
    ];

    final report = CalculationResult(
      isSuccess: true,
      metrics: metrics,
      steps: steps,
      structuredWarnings: warnings,
      warningsAr: warnings.map((w) => w.messageAr).toList(),
      warningsEn: warnings.map((w) => w.messageEn).toList(),
      assumptions: assumptions,
      standardRef: standardCode,
      standardReferenceDetails: StandardReference(
        code: standardCode,
        edition: '2020',
        clause: 'Annex G & Tables B.52',
      ),
      confidenceLevel: ConfidenceLevel.deterministic,
    );

    return VoltageDropOutput(
      dropVolts: dropV,
      dropPercent: dropPct,
      voltageAtLoad: vLoad,
      resistanceOhmPerKm: rPerKm,
      reactanceOhmPerKm: xPerKm,
      powerLossKw: powerLossKw,
      maxCompliantLengthM: maxLenM,
      isVoltageDropCompliant: isVdOk,
      isAmpacityCompliant: isAmpacityOk,
      isCompliant: isOverallCompliant,
      baseAmpacityIz0: iz0,
      deratedAmpacityIz: izDerated,
      tempFactorCa: ca,
      groupingFactorCg: cg,
      installFactorCi: ci,
      totalDeratingFactor: totalDerating,
      report: report,
    );
  }
}
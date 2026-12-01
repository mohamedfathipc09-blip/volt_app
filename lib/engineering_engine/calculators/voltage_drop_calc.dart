import 'dart:math' as math;
import '../models/calculation_result.dart';
import 'general_electrical_calc.dart';

enum ConductorMaterial { copper, aluminum }

class VoltageDropInput {
  final CircuitSystemType systemType;
  final double sourceVoltageV;
  final double loadCurrentA;
  final double cableLengthM;
  final double cableSizeMm2;
  final ConductorMaterial material;
  final double powerFactor;
  final double frequencyHz;
  final double maxAllowedDropPercent;

  const VoltageDropInput({
    required this.systemType,
    required this.sourceVoltageV,
    required this.loadCurrentA,
    required this.cableLengthM,
    required this.cableSizeMm2,
    this.material = ConductorMaterial.copper,
    this.powerFactor = 0.85,
    this.frequencyHz = 50.0,
    this.maxAllowedDropPercent = 3.0,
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
  final bool isCompliant;
  final CalculationResult report;

  const VoltageDropOutput({
    required this.dropVolts,
    required this.dropPercent,
    required this.voltageAtLoad,
    required this.resistanceOhmPerKm,
    required this.reactanceOhmPerKm,
    required this.powerLossKw,
    required this.maxCompliantLengthM,
    required this.isCompliant,
    required this.report,
  });
}

class VoltageDropCalc {
  static const double sqrt3 = 1.7320508075688772;

  static const List<double> standardCrossSections = [
    1.5, 2.5, 4.0, 6.0, 10.0, 16.0, 25.0, 35.0, 50.0,
    70.0, 95.0, 120.0, 150.0, 185.0, 240.0, 300.0
  ];

  /// المقاومة الفعالة عند درجة حرارة التشغيل (Ω/km) وفق IEC 60228
  /// القيم مبنية على النحاس عند 90°C (XLPE)
  static double getResistanceOhmPerKm(double mm2, ConductorMaterial mat) {
    final Map<double, double> cuRes = {
      1.5: 14.8, 2.5: 8.91, 4.0: 5.57, 6.0: 3.71, 10.0: 2.24,
      16.0: 1.41, 25.0: 0.889, 35.0: 0.641, 50.0: 0.473, 70.0: 0.328,
      95.0: 0.236, 120.0: 0.188, 150.0: 0.153, 185.0: 0.123,
      240.0: 0.094, 300.0: 0.077,
    };
    final baseCu = cuRes[mm2] ?? (22.5 / mm2);
    return mat == ConductorMaterial.copper ? baseCu : baseCu * 1.64;
  }

  /// المفاعلة الحثية (Ω/km) عند 50Hz لكابلات متعددة القلوب في الهواء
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

    // 1. جلب قيم المقاومة والمفاعلة من الجداول
    final rPerKm = getResistanceOhmPerKm(input.cableSizeMm2, input.material);
    final xPerKm = isDc
        ? 0.0
        : getReactanceOhmPerKm(input.cableSizeMm2, input.frequencyHz);

    // 2. حساب المعاوقة الفعالة
    final cosPhi = isDc ? 1.0 : input.powerFactor.clamp(0.1, 1.0);
    final sinPhi = isDc ? 0.0 : math.sqrt(1.0 - (cosPhi * cosPhi));

    // معامل الدائرة (√3 للثلاثي، 2 للأحادي لأن التيار يمر ذهاباً وإياباً)
    final circuitMultiplier = is3Ph ? sqrt3 : 2.0;
    final effectiveImpedancePerKm =
        isDc ? rPerKm : (rPerKm * cosPhi + xPerKm * sinPhi);

    // 3. حساب هبوط الجهد بالفولت والنسبة المئوية
    final dropV = (circuitMultiplier *
            input.cableLengthM *
            input.loadCurrentA *
            effectiveImpedancePerKm) /
        1000.0;

    final dropPct = input.sourceVoltageV > 0
        ? (dropV / input.sourceVoltageV) * 100.0
        : 0.0;

    final vLoad = math.max(0.0, input.sourceVoltageV - dropV);
    final isOk = dropPct <= input.maxAllowedDropPercent;

    // 4. حساب المفاقيد الحرارية في الكابل (kW)
    // P_loss = n × I² × R × L
    final numConductors = is3Ph ? 3.0 : 2.0;
    final powerLossKw = (numConductors *
            input.loadCurrentA *
            input.loadCurrentA *
            rPerKm *
            (input.cableLengthM / 1000.0)) /
        1000.0;

    // 5. أقصى مسافة مسموحة (حماية من القسمة على صفر)
    final maxAllowedDropV =
        input.sourceVoltageV * (input.maxAllowedDropPercent / 100.0);
    final denominator =
        circuitMultiplier * input.loadCurrentA * effectiveImpedancePerKm;
    final maxLenM = denominator > 0
        ? (maxAllowedDropV * 1000.0) / denominator
        : 0.0;

    // 6. التحقق من القيود
    final warnings = <EngineWarning>[];
    if (!isOk) {
      warnings.add(EngineWarning(
        code: 'VD_EXCEEDED',
        isCritical: true,
        messageAr:
            'هبوط الجهد (${dropPct.toStringAsFixed(2)}%) يتجاوز الحد المسموح (${input.maxAllowedDropPercent}%)! يجب زيادة مقطع الكابل أو تقليل المسافة.',
        messageEn:
            'Voltage drop (${dropPct.toStringAsFixed(2)}%) exceeds limit (${input.maxAllowedDropPercent}%)! Increase cable size or reduce length.',
      ));
    }

    if (input.cableLengthM <= 0) {
      warnings.add(EngineWarning(
        code: 'ZERO_LENGTH',
        messageAr: 'طول الكابل صفر، لا يوجد هبوط جهد فعلي.',
        messageEn: 'Cable length is zero, no actual voltage drop.',
      ));
    }

    // 7. بناء التقرير
    final formulaStr = isDc
        ? 'ΔV = (2 × L × I × R) / 1000'
        : is3Ph
            ? 'ΔV = √3 × L × I × (R·cosφ + X·sinφ) / 1000'
            : 'ΔV = 2 × L × I × (R·cosφ + X·sinφ) / 1000';

    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'معاملات مقاومة ومفاعلة الكابل (${input.cableSizeMm2} mm²)',
        titleEn: 'Cable Impedance Parameters (${input.cableSizeMm2} mm²)',
        formulaUsed: 'Z_eff = R·cosφ + X·sinφ',
        substitution:
            '${rPerKm.toStringAsFixed(3)}×${cosPhi.toStringAsFixed(2)} + ${xPerKm.toStringAsFixed(3)}×${sinPhi.toStringAsFixed(2)}',
        resultWithUnit: '${effectiveImpedancePerKm.toStringAsFixed(4)} Ω/km',
      ),
      CalculationStep(
        titleAr: 'حساب هبوط الجهد بالفولت (ΔV)',
        titleEn: 'Voltage Drop in Volts (ΔV)',
        formulaUsed: formulaStr,
        substitution:
            '${circuitMultiplier.toStringAsFixed(3)} × ${input.cableLengthM.toStringAsFixed(1)}m × ${input.loadCurrentA.toStringAsFixed(1)}A × ${effectiveImpedancePerKm.toStringAsFixed(4)} / 1000',
        resultWithUnit: '${dropV.toStringAsFixed(2)} V',
      ),
      CalculationStep(
        titleAr: 'حساب نسبة هبوط الجهد (ΔV%) والجهد عند الحمل',
        titleEn: 'Voltage Drop Percentage & Load Voltage',
        formulaUsed: 'ΔV% = (ΔV / V_source) × 100',
        substitution:
            '(${dropV.toStringAsFixed(2)} / ${input.sourceVoltageV.toStringAsFixed(0)}) × 100',
        resultWithUnit:
            '${dropPct.toStringAsFixed(2)}%  (V_load = ${vLoad.toStringAsFixed(1)} V)',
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
        clause: 'Annex G - Voltage Drop in Consumers Installations',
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
      isCompliant: isOk,
      report: report,
    );
  }
}
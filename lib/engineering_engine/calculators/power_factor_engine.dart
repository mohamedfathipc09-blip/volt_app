import 'dart:math' as math;
import '../models/calculation_result.dart';

class PowerFactorInput {
  final double activePowerKw;
  final double existingPf;
  final double targetPf;
  final double voltageV;
  final double frequencyHz;
  final bool isThreePhase;

  const PowerFactorInput({
    required this.activePowerKw,
    required this.existingPf,
    required this.targetPf,
    required this.voltageV,
    required this.frequencyHz,
    required this.isThreePhase,
  });
}

class PowerFactorOutput {
  final double requiredCapacitorKvar;
  final int recommendedBankStandardKvar;

  /// السعة المكافئة الإجمالية (µF) — محفوظة بهذا الاسم أيضاً للتوافق مع الشاشات الحالية
  final double capacitanceMicroFarads;

  /// السعة المكافئة الإجمالية لبنك المكثفات عند جهد الخط (µF)
  final double totalEquivalentCapacitanceMicroFarads;

  /// سعة كل فاز في توصيل دلتا Δ (µF) — تساوي الإجمالي ÷ 3 في نظام 3 فاز
  final double deltaPerPhaseCapacitanceMicroFarads;

  /// سعة كل فاز في توصيل نجمة Y (µF) — تساوي السعة المكافئة الإجمالية في نظام 3 فاز
  final double starPerPhaseCapacitanceMicroFarads;

  /// تيار المكثف المقابل للقدرة المطلوبة Qc (A)
  final double capacitorCurrentA;

  /// التيار الاسمي لبنك المكثفات القياسي المختار (A)
  final double bankNominalCurrentA;

  final double kvaBefore;
  final double kvaAfter;
  final int kvaBeforeRounded;
  final int kvaAfterRounded;
  final double currentBeforeA;
  final double currentAfterA;
  final double currentReductionPercent;
  final int recommendedStepsCount;
  final CalculationResult report;

  const PowerFactorOutput({
    required this.requiredCapacitorKvar,
    required this.recommendedBankStandardKvar,
    required this.capacitanceMicroFarads,
    required this.totalEquivalentCapacitanceMicroFarads,
    required this.deltaPerPhaseCapacitanceMicroFarads,
    required this.starPerPhaseCapacitanceMicroFarads,
    required this.capacitorCurrentA,
    required this.bankNominalCurrentA,
    required this.kvaBefore,
    required this.kvaAfter,
    required this.kvaBeforeRounded,
    required this.kvaAfterRounded,
    required this.currentBeforeA,
    required this.currentAfterA,
    required this.currentReductionPercent,
    required this.recommendedStepsCount,
    required this.report,
  });

  factory PowerFactorOutput.invalid(String errorAr, String errorEn) {
    return PowerFactorOutput(
      requiredCapacitorKvar: 0,
      recommendedBankStandardKvar: 0,
      capacitanceMicroFarads: 0,
      totalEquivalentCapacitanceMicroFarads: 0,
      deltaPerPhaseCapacitanceMicroFarads: 0,
      starPerPhaseCapacitanceMicroFarads: 0,
      capacitorCurrentA: 0,
      bankNominalCurrentA: 0,
      kvaBefore: 0,
      kvaAfter: 0,
      kvaBeforeRounded: 0,
      kvaAfterRounded: 0,
      currentBeforeA: 0,
      currentAfterA: 0,
      currentReductionPercent: 0,
      recommendedStepsCount: 0,
      report: CalculationResult.error(errorAr, errorEn),
    );
  }
}

class PowerFactorEngine {
  static const double sqrt3 = 1.7320508075688772;

  /// بنوك مكثفات قياسية (kVAR)
  static const List<int> standardBankRatingsKvar = [
    5,
    10,
    15,
    20,
    25,
    30,
    40,
    50,
    60,
    75,
    100,
    125,
    150,
    200,
    250,
    300,
    400,
    500,
    600,
  ];

  /// تقريب رياضي قياسي (Round) بدلاً من الاقتطاع (Truncation)
  static double roundTo(double value, int decimals) {
    final factor = math.pow(10, decimals).toDouble();
    return (value * factor).round() / factor;
  }

  static PowerFactorOutput calculate(
    PowerFactorInput input, {
    String standardCode = 'IEC 60831-1 / IEEE 18',
  }) {
    // 1. تحقق صارم من المدخلات بدون افتراضات أو قيم صامتة
    if (input.activePowerKw <= 0) {
      return PowerFactorOutput.invalid(
        'يجب أن تكون القدرة الفعالة (kW) أكبر من الصفر.',
        'Active power (kW) must be greater than zero.',
      );
    }
    if (input.voltageV <= 0) {
      return PowerFactorOutput.invalid(
        'يجب أن يكون الجهد (V) أكبر من الصفر.',
        'Voltage (V) must be greater than zero.',
      );
    }
    if (input.frequencyHz <= 0) {
      return PowerFactorOutput.invalid(
        'يجب أن يكون التردد (Hz) أكبر من الصفر.',
        'Frequency (Hz) must be greater than zero.',
      );
    }
    if (input.existingPf <= 0 || input.existingPf > 1.0) {
      return PowerFactorOutput.invalid(
        'معامل القدرة الحالي يجب أن يكون أكبر من 0 ولا يتجاوز 1.0.',
        'Existing power factor must be in (0, 1.0].',
      );
    }
    if (input.targetPf <= 0 || input.targetPf > 1.0) {
      return PowerFactorOutput.invalid(
        'معامل القدرة المستهدف يجب أن يكون أكبر من 0 ولا يتجاوز 1.0.',
        'Target power factor must be in (0, 1.0].',
      );
    }
    if (input.targetPf < input.existingPf) {
      return PowerFactorOutput.invalid(
        'معامل القدرة المستهدف يجب أن يكون أكبر من أو يساوي معامل القدرة الحالي.',
        'Target power factor must be greater than or equal to existing power factor.',
      );
    }

    final p = input.activePowerKw;
    final pf1 = input.existingPf;
    final pf2 = input.targetPf;
    final v = input.voltageV;
    final f = input.frequencyHz;
    final is3Ph = input.isThreePhase;

    // 2. حساب القدرة غير الفعالة المطلوبة: Q = P * (tan φ1 - tan φ2)
    final phi1 = math.acos(pf1);
    final phi2 = math.acos(pf2);
    final tan1 = math.tan(phi1);
    final tan2 = math.tan(phi2);
    final qcKvar = math.max(0.0, p * (tan1 - tan2));

    // 3. اختيار أقرب بنك مكثفات قياسي أعلى (Q_bank >= Qc)
    int selectedBankKvar = 0;
    if (qcKvar > 0) {
      final match = standardBankRatingsKvar.where((b) => b >= qcKvar);
      if (match.isNotEmpty) {
        selectedBankKvar = match.first;
      } else {
        // للأحمال الأكبر من 600 kVAR: تقريب لأقرب مضاعف 50 kVAR أعلى
        selectedBankKvar = ((qcKvar / 50.0).ceil()) * 50;
      }
    }

    // 4. حساب السعة المكافئة الإجمالية وسعة كل فاز
    // C_total_eq = Qc / (2 * π * f * V_L^2)  [= 3 * C_delta_phase = C_star_phase في 3 فاز]
    final omega = 2.0 * math.pi * f;
    final cTotalFarads = (qcKvar * 1000.0) / (omega * v * v);
    final cTotalMicroFarads = cTotalFarads * 1e6;
    final cDeltaPerPhaseMicroFarads =
        is3Ph ? (cTotalMicroFarads / 3.0) : cTotalMicroFarads;
    final cStarPerPhaseMicroFarads = cTotalMicroFarads;

    // 5. حساب تيار المكثف (المطلوب والبنك القياسي)
    final phaseFactor = is3Ph ? sqrt3 : 1.0;
    final capacitorCurrent = (qcKvar * 1000.0) / (phaseFactor * v);
    final bankNominalCurrent = (selectedBankKvar * 1000.0) / (phaseFactor * v);

    // 6. حساب القدرة الظاهرية (kVA) والتيار قبل وبعد التحسين
    final s1 = p / pf1;
    final s2 = p / pf2;
    final s1Rounded = s1.round();
    final s2Rounded = s2.round();
    final i1 = (s1 * 1000.0) / (phaseFactor * v);
    final i2 = (s2 * 1000.0) / (phaseFactor * v);
    final iRedPct = i1 > 0 ? ((i1 - i2) / i1) * 100.0 : 0.0;

    // 7. تحديد عدد مراحل البنك المقترحة
    final int stepsCount;
    if (selectedBankKvar == 0) {
      stepsCount = 0;
    } else if (selectedBankKvar <= 50) {
      stepsCount = 4;
    } else if (selectedBankKvar <= 150) {
      stepsCount = 6;
    } else {
      stepsCount = 12;
    }

    // 8. التحذيرات والافتراضات الصريحة
    final warningsAr = <String>[];
    final warningsEn = <String>[];
    final structuredWarnings = <EngineWarning>[];

    if (qcKvar == 0) {
      const ar = 'معامل القدرة الحالي يطابق المستهدف بالفعل؛ لا حاجة لبنك مكثفات.';
      const en = 'Existing PF already equals target PF; no capacitor bank required.';
      warningsAr.add(ar);
      warningsEn.add(en);
      structuredWarnings.add(
        const EngineWarning(
          code: 'PF_NO_CORRECTION_NEEDED',
          messageAr: ar,
          messageEn: en,
        ),
      );
    }

    if (pf2 > 0.98) {
      const ar =
          'تحذير: استهداف معامل قدرة أعلى من 0.98 قد يسبب معامل قدرة متقدم (Leading PF) وارتفاع الجهد عند الأحمال الخفيفة.';
      const en =
          'Warning: Targeting PF > 0.98 risks leading power factor and overvoltage during light loads.';
      warningsAr.add(ar);
      warningsEn.add(en);
      structuredWarnings.add(
        const EngineWarning(
          code: 'PF_OVERCOMPENSATION_RISK',
          messageAr: ar,
          messageEn: en,
        ),
      );
    }

    final assumptions = <Assumption>[
      Assumption(
        parameter: 'System & Voltage / النظام والجهد',
        assumedValue: '${is3Ph ? "3Φ" : "1Φ"} - ${v.toStringAsFixed(0)} V @ ${f.toStringAsFixed(0)} Hz',
        reasonAr: 'القيم المدخلة لنظام التغذية والجهد والتردد.',
        reasonEn: 'Entered supply system, voltage, and frequency.',
      ),
      if (is3Ph)
        const Assumption(
          parameter: 'Capacitor Connection / توصيل المكثفات',
          assumedValue: 'Delta (Δ) — IEC 60831-1',
          reasonAr:
              'تم عرض السعة المكافئة الإجمالية وسعة كل فاز لتوصيل دلتا القياسي في شبكات الجهد المنخفض.',
          reasonEn:
              'Both total equivalent capacitance and per-phase Delta (Δ) capacitance are reported per IEC 60831-1.',
        ),
      Assumption(
        parameter: 'Bank Step Sizing / تقسيم المراحل',
        assumedValue: '$selectedBankKvar kVAR ($stepsCount steps)',
        reasonAr: 'اختيار أقرب بنك قياسي أعلى أو يساوي Qc مع عدد مراحل تلقائي مقترح.',
        reasonEn: 'Next standard capacitor bank rating ≥ Qc with suggested step count.',
      ),
    ];

    // 9. خطوات الحل الموثقة بالتعويض المباشر والتقريب الرياضي
    final qcDisp = roundTo(qcKvar, 1).toStringAsFixed(1);
    final cTotDisp = roundTo(cTotalMicroFarads, 1).toStringAsFixed(1);
    final cTotRound = cTotalMicroFarads.round();
    final cDeltaRound = cDeltaPerPhaseMicroFarads.round();
    final i1Disp = roundTo(i1, 1).toStringAsFixed(1);
    final i2Disp = roundTo(i2, 1).toStringAsFixed(1);
    final iRedDisp = roundTo(iRedPct, 1).toStringAsFixed(1);

    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'حساب القدرة غير الفعالة المطلوبة (Qc)',
        titleEn: 'Required Reactive Power (Qc)',
        formulaUsed: 'Qc = P × (tan φ1 − tan φ2)',
        substitution:
            '${p.toStringAsFixed(1)} × (${tan1.toStringAsFixed(4)} − ${tan2.toStringAsFixed(4)})',
        resultWithUnit: '$qcDisp kVAR',
      ),
      CalculationStep(
        titleAr: 'القدرة الظاهرية قبل وبعد التحسين (kVA)',
        titleEn: 'Apparent Power Before & After (kVA)',
        formulaUsed: 'S1 = P / PF1 ,  S2 = P / PF2',
        substitution:
            '${p.toStringAsFixed(1)} / $pf1 = ${s1.toStringAsFixed(2)}  |  ${p.toStringAsFixed(1)} / $pf2 = ${s2.toStringAsFixed(2)}',
        resultWithUnit: '$s1Rounded kVA → $s2Rounded kVA',
      ),
      CalculationStep(
        titleAr: 'التيار قبل وبعد التحسين ونسبة الخفض',
        titleEn: 'Current Before, After & Reduction %',
        formulaUsed: is3Ph
            ? 'I = (P × 1000) / (√3 × V × PF)'
            : 'I = (P × 1000) / (V × PF)',
        substitution: '$i1Disp A → $i2Disp A',
        resultWithUnit: '-$iRedDisp %',
      ),
      CalculationStep(
        titleAr: is3Ph
            ? 'السعة المكافئة الإجمالية وسعة كل فاز (دلتا Δ)'
            : 'السعة المطلوبة (µF)',
        titleEn: is3Ph
            ? 'Total Equivalent & Delta Per-Phase Capacitance (µF)'
            : 'Required Capacitance (µF)',
        formulaUsed: is3Ph
            ? 'C_total = Qc / (2πf × V_L²) ,  C_Δ_phase = C_total / 3'
            : 'C = Qc / (2πf × V²)',
        substitution: is3Ph
            ? '${(qcKvar * 1000).toStringAsFixed(1)} / (2π × ${f.toStringAsFixed(0)} × ${v.toStringAsFixed(0)}²) = $cTotDisp µF'
            : '${(qcKvar * 1000).toStringAsFixed(1)} / (2π × ${f.toStringAsFixed(0)} × ${v.toStringAsFixed(0)}²)',
        resultWithUnit: is3Ph
            ? 'Total: $cTotRound µF | Δ/phase: $cDeltaRound µF'
            : '$cTotRound µF',
      ),
      CalculationStep(
        titleAr: 'تيار المكثف واختيار البنك القياسي',
        titleEn: 'Capacitor Current & Standard Bank',
        formulaUsed: is3Ph ? 'Ic = Qc / (√3 × V)' : 'Ic = Qc / V',
        substitution:
            '${(qcKvar * 1000).toStringAsFixed(1)} / (${phaseFactor.toStringAsFixed(3)} × ${v.toStringAsFixed(0)})',
        resultWithUnit:
            '${roundTo(capacitorCurrent, 1).toStringAsFixed(1)} A | Bank: $selectedBankKvar kVAR',
      ),
    ];

    final metrics = <OutputMetric>[
      OutputMetric(
        symbol: 'Qc',
        labelAr: 'القدرة غير الفعالة المطلوبة',
        labelEn: 'Required Reactive Power',
        value: roundTo(qcKvar, 1),
        unit: 'kVAR',
      ),
      OutputMetric(
        symbol: 'Q_bank',
        labelAr: 'بنك المكثفات القياسي',
        labelEn: 'Standard Capacitor Bank',
        value: selectedBankKvar.toDouble(),
        unit: 'kVAR',
      ),
      OutputMetric(
        symbol: 'S1',
        labelAr: 'القدرة الظاهرية قبل التحسين',
        labelEn: 'Apparent Power Before',
        value: s1Rounded.toDouble(),
        unit: 'kVA',
      ),
      OutputMetric(
        symbol: 'S2',
        labelAr: 'القدرة الظاهرية بعد التحسين',
        labelEn: 'Apparent Power After',
        value: s2Rounded.toDouble(),
        unit: 'kVA',
      ),
      OutputMetric(
        symbol: 'I1',
        labelAr: 'التيار قبل التحسين',
        labelEn: 'Current Before',
        value: roundTo(i1, 1),
        unit: 'A',
      ),
      OutputMetric(
        symbol: 'I2',
        labelAr: 'التيار بعد التحسين',
        labelEn: 'Current After',
        value: roundTo(i2, 1),
        unit: 'A',
      ),
      OutputMetric(
        symbol: 'dI',
        labelAr: 'نسبة خفض التيار',
        labelEn: 'Current Reduction',
        value: roundTo(iRedPct, 1),
        unit: '%',
      ),
      OutputMetric(
        symbol: 'C_total',
        labelAr: 'السعة المكافئة الإجمالية',
        labelEn: 'Total Equivalent Capacitance',
        value: cTotRound.toDouble(),
        unit: 'µF',
      ),
      if (is3Ph)
        OutputMetric(
          symbol: 'C_delta_ph',
          labelAr: 'سعة كل فاز (توصيل دلتا Δ)',
          labelEn: 'Per-Phase Capacitance (Delta Δ)',
          value: cDeltaRound.toDouble(),
          unit: 'µF',
        ),
      OutputMetric(
        symbol: 'Ic',
        labelAr: 'تيار المكثف',
        labelEn: 'Capacitor Current',
        value: roundTo(capacitorCurrent, 1),
        unit: 'A',
      ),
    ];

    return PowerFactorOutput(
      requiredCapacitorKvar: qcKvar,
      recommendedBankStandardKvar: selectedBankKvar,
      capacitanceMicroFarads: cTotalMicroFarads,
      totalEquivalentCapacitanceMicroFarads: cTotalMicroFarads,
      deltaPerPhaseCapacitanceMicroFarads: cDeltaPerPhaseMicroFarads,
      starPerPhaseCapacitanceMicroFarads: cStarPerPhaseMicroFarads,
      capacitorCurrentA: capacitorCurrent,
      bankNominalCurrentA: bankNominalCurrent,
      kvaBefore: s1,
      kvaAfter: s2,
      kvaBeforeRounded: s1Rounded,
      kvaAfterRounded: s2Rounded,
      currentBeforeA: i1,
      currentAfterA: i2,
      currentReductionPercent: iRedPct,
      recommendedStepsCount: stepsCount,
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
          code: 'IEC 60831-1',
          edition: '2014',
          clause: 'Shunt Power Capacitors',
        ),
        confidenceLevel: ConfidenceLevel.deterministic,
      ),
    );
  }
}
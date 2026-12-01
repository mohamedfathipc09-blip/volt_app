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
    this.targetPf = 0.95,
    this.voltageV = 400.0,
    this.frequencyHz = 50.0,
    this.isThreePhase = true,
  });
}

class PowerFactorOutput {
  final double requiredCapacitorKvar;
  final int recommendedBankStandardKvar;
  final double capacitanceMicroFarads; // لكل طور
  final double capacitorCurrentA; // تيار المكثف
  final double kvaBefore;
  final double kvaAfter;
  final double currentBeforeA;
  final double currentAfterA;
  final double currentReductionPercent;
  final int recommendedStepsCount;
  final CalculationResult report;

  const PowerFactorOutput({
    required this.requiredCapacitorKvar,
    required this.recommendedBankStandardKvar,
    required this.capacitanceMicroFarads,
    required this.capacitorCurrentA,
    required this.kvaBefore,
    required this.kvaAfter,
    required this.currentBeforeA,
    required this.currentAfterA,
    required this.currentReductionPercent,
    required this.recommendedStepsCount,
    required this.report,
  });
}

class PowerFactorEngine {
  static const double sqrt3 = 1.7320508075688772;
  
  // بنوك مكثفات قياسية (kVAR)
  static const List<int> standardBankRatingsKvar = [
    5, 10, 15, 20, 25, 30, 40, 50, 60, 75, 100, 125, 150, 200, 250, 300, 400, 500, 600
  ];

  static PowerFactorOutput calculate(PowerFactorInput input,
      {String standardCode = 'IEC 60831 / IEEE 18'}) {
    // 1. التحقق من صحة المدخلات
    final pf1 = input.existingPf.clamp(0.30, 0.99);
    final pf2 = math.max(pf1, input.targetPf.clamp(0.50, 0.999));
    final v = input.voltageV > 0 ? input.voltageV : 400.0;
    final p = input.activePowerKw > 0 ? input.activePowerKw : 1.0;

    // 2. حساب القدرة غير الفعالة المطلوبة (kVAR)
    final tan1 = math.tan(math.acos(pf1));
    final tan2 = math.tan(math.acos(pf2));
    final qcKvar = p * (tan1 - tan2);

    // 3. اختيار البنك القياسي (أقرب قيمة أعلى)
    int selectedBankKvar = standardBankRatingsKvar.last;
    for (final b in standardBankRatingsKvar) {
      if (b >= qcKvar) {
        selectedBankKvar = b;
        break;
      }
    }

    // 4. حساب السعة المطلوبة لكل طور (µF)
    // في حالة 3 فاز، نستخدم جهد الطور (V / √3)
    final double phaseVoltage = input.isThreePhase ? (v / sqrt3) : v;
    final double cFarads = (qcKvar * 1000.0) /
        (input.isThreePhase ? 3.0 : 1.0) /
        (2 * math.pi * input.frequencyHz * phaseVoltage * phaseVoltage);
    final double cMicroFarads = cFarads * 1e6;

    // 5. حساب تيار المكثف (Capacitor Current)
    // I_c = Qc / (√3 × V) في حالة 3 فاز، أو Qc / V في حالة 1 فاز
    final double phaseFactor = input.isThreePhase ? sqrt3 : 1.0;
    final double capacitorCurrent = (qcKvar * 1000.0) / (phaseFactor * v);

    // 6. حساب القدرة الظاهرية والتيار قبل وبعد التحسين
    final s1 = p / pf1;
    final s2 = p / pf2;
    final i1 = (s1 * 1000.0) / (phaseFactor * v);
    final i2 = (s2 * 1000.0) / (phaseFactor * v);
    final iRedPct = i1 > 0 ? ((i1 - i2) / i1) * 100.0 : 0.0;

    // 7. تحديد عدد المراحل (Steps) للبنك
    final stepsCount = selectedBankKvar <= 50
        ? 4
        : (selectedBankKvar <= 150 ? 6 : 12);

    // 8. بناء خطوات الحل
    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'حساب القدرة غير الفعالة المطلوبة (Qc)',
        titleEn: 'Calculate Required Reactive Power (Qc)',
        formulaUsed: 'Qc = P × (tan φ1 - tan φ2)',
        substitution: '${p.toStringAsFixed(1)} × (${tan1.toStringAsFixed(3)} - ${tan2.toStringAsFixed(3)})',
        resultWithUnit: '${qcKvar.toStringAsFixed(2)} kVAR',
      ),
      CalculationStep(
        titleAr: 'اختيار بنك المكثفات القياسي',
        titleEn: 'Select Standard Capacitor Bank',
        formulaUsed: 'Q_bank ≥ Qc',
        substitution: '${qcKvar.toStringAsFixed(2)} kVAR',
        resultWithUnit: '$selectedBankKvar kVAR ($stepsCount steps)',
      ),
      CalculationStep(
        titleAr: 'حساب السعة المطلوبة لكل طور (µF)',
        titleEn: 'Calculate Capacitance per Phase (µF)',
        formulaUsed: 'C = Qc / (3 × 2πf × V_phase²)',
        substitution: '${qcKvar.toStringAsFixed(2)} / (3 × 2π × ${input.frequencyHz} × ${phaseVoltage.toStringAsFixed(0)}²)',
        resultWithUnit: '${cMicroFarads.toStringAsFixed(1)} µF',
      ),
      CalculationStep(
        titleAr: 'حساب تيار المكثف (Ic)',
        titleEn: 'Calculate Capacitor Current (Ic)',
        formulaUsed: 'Ic = Qc / (√3 × V)',
        substitution: '${(qcKvar * 1000).toStringAsFixed(0)} / (1.732 × ${v.toStringAsFixed(0)})',
        resultWithUnit: '${capacitorCurrent.toStringAsFixed(2)} A',
      ),
    ];

    return PowerFactorOutput(
      requiredCapacitorKvar: qcKvar,
      recommendedBankStandardKvar: selectedBankKvar,
      capacitanceMicroFarads: cMicroFarads,
      capacitorCurrentA: capacitorCurrent,
      kvaBefore: s1,
      kvaAfter: s2,
      currentBeforeA: i1,
      currentAfterA: i2,
      currentReductionPercent: iRedPct,
      recommendedStepsCount: stepsCount,
      report: CalculationResult(
        isSuccess: true,
        steps: steps,
        standardRef: standardCode,
      ),
    );
  }
}
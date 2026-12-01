import 'dart:math' as math;
import '../models/calculation_result.dart';

class TransformerCalcInput {
  final bool isThreePhase;
  final double ratedKva;
  final double primaryVoltageV;
  final double secondaryVoltageV;
  final double impedancePercentZ;
  final double actualLoadKw;
  final double loadPowerFactor;
  final double efficiencyPercent;

  const TransformerCalcInput({
    this.isThreePhase = true,
    required this.ratedKva,
    this.primaryVoltageV = 11000.0,
    this.secondaryVoltageV = 400.0,
    this.impedancePercentZ = 5.0,
    required this.actualLoadKw,
    this.loadPowerFactor = 0.85,
    this.efficiencyPercent = 98.5,
  });
}

class TransformerCalcOutput {
  final double ratedKva;
  final double primaryCurrentA;
  final double secondaryCurrentA;
  final double voltageRatio;
  final double secondaryShortCircuitKa;
  final double primaryShortCircuitKa; // ✅ تيار القصر في الابتدائي
  final double shortCircuitMva;
  final double actualLoadKva;
  final double loadingPercent;
  final double voltageRegulationPercent;
  final double maxRecommendedContinuousKva;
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
    required this.report,
  });
}

class TransformerCalcEngine {
  static const double sqrt3 = 1.7320508075688772;
  static const List<double> standardRatingsKva = [
    50, 100, 160, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000, 2500, 3150
  ];

  static TransformerCalcOutput calculate(TransformerCalcInput input, {String standardCode = 'IEC 60076'}) {
    // 1. التحقق من صحة المدخلات
    final v1 = input.primaryVoltageV > 0 ? input.primaryVoltageV : 11000.0;
    final v2 = input.secondaryVoltageV > 0 ? input.secondaryVoltageV : 400.0;
    final kva = input.ratedKva > 0 ? input.ratedKva : 1.0;
    final zPct = input.impedancePercentZ.clamp(1.0, 25.0);

    // 2. حساب التيارات المقننة (Rated Currents)
    final phaseFactor = input.isThreePhase ? sqrt3 : 1.0;
    final i1 = (kva * 1000.0) / (phaseFactor * v1);
    final i2 = (kva * 1000.0) / (phaseFactor * v2);
    final ratio = v1 / v2;

    // 3. حساب تيار القصر (Short-Circuit Current) - IEC 60909
    final zPu = zPct / 100.0;
    final iscSecondaryKa = (i2 / zPu) / 1000.0;
    final iscPrimaryKa = (i1 / zPu) / 1000.0;
    final scMva = (kva / 1000.0) / zPu;

    // 4. حساب التحميل (Loading)
    final pf = input.loadPowerFactor.clamp(0.1, 1.0);
    final loadKva = input.actualLoadKw / pf;
    final loadingPct = (loadKva / kva) * 100.0;

    // 5. حساب تنظيم الجهد (Voltage Regulation)
    // قيم تقريبية للمحولات التوزيعية: R% ≈ 20% من Z%، X% ≈ 98% من Z%
    final sinPhi = math.sqrt(math.max(0.0, 1.0 - (pf * pf)));
    final rPct = zPct * 0.20;
    final xPct = zPct * 0.98;
    final loadingRatio = loadingPct / 100.0;
    final vrPct = loadingRatio * (rPct * pf + xPct * sinPhi);

    // 6. بناء التقرير
    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'حساب تيار الابتدائي (I1)',
        titleEn: 'Primary Rated Current (I1)',
        formulaUsed: 'I1 = S / (√3 × V1)',
        substitution: '${kva.toStringAsFixed(0)} kVA / (1.732 × ${v1.toStringAsFixed(0)} V)',
        resultWithUnit: '${i1.toStringAsFixed(2)} A',
      ),
      CalculationStep(
        titleAr: 'حساب تيار الثانوي (I2)',
        titleEn: 'Secondary Rated Current (I2)',
        formulaUsed: 'I2 = S / (√3 × V2)',
        substitution: '${kva.toStringAsFixed(0)} kVA / (1.732 × ${v2.toStringAsFixed(0)} V)',
        resultWithUnit: '${i2.toStringAsFixed(2)} A',
      ),
      CalculationStep(
        titleAr: 'حساب تيار القصر الثانوي (Isc)',
        titleEn: 'Secondary Short-Circuit Current (Isc)',
        formulaUsed: 'Isc = I2 / Z_pu',
        substitution: '${i2.toStringAsFixed(2)} / ${zPu.toStringAsFixed(3)}',
        resultWithUnit: '${iscSecondaryKa.toStringAsFixed(2)} kA',
      ),
      CalculationStep(
        titleAr: 'حساب تنظيم الجهد (Vr%)',
        titleEn: 'Voltage Regulation (Vr%)',
        formulaUsed: 'Vr% = Loading × (R% × cosφ + X% × sinφ)',
        substitution: '${loadingRatio.toStringAsFixed(2)} × (${rPct.toStringAsFixed(2)} × ${pf.toStringAsFixed(2)} + ${xPct.toStringAsFixed(2)} × ${sinPhi.toStringAsFixed(2)})',
        resultWithUnit: '${vrPct.toStringAsFixed(2)} %',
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
      maxRecommendedContinuousKva: kva * 0.80,
      report: CalculationResult(
        isSuccess: true,
        steps: steps,
        standardRef: standardCode,
      ),
    );
  }
}
import 'dart:math' as math;
import '../models/calculation_result.dart';

enum MotorPhaseType { singlePhase, threePhase }
enum MotorMachineType { induction, synchronous }
enum MotorStarterType { dol, starDelta, softStarter, vfd }

class StandardMotorPreset {
  final double powerKw;
  final double powerHp;
  final double defaultEfficiency;
  final double defaultPf;
  final int defaultRpm;

  const StandardMotorPreset({
    required this.powerKw,
    required this.powerHp,
    required this.defaultEfficiency,
    required this.defaultPf,
    required this.defaultRpm,
  });

  static const List<StandardMotorPreset> iecMotors = [
    StandardMotorPreset(powerKw: 0.75, powerHp: 1.0, defaultEfficiency: 0.80, defaultPf: 0.78, defaultRpm: 1410),
    StandardMotorPreset(powerKw: 1.5, powerHp: 2.0, defaultEfficiency: 0.84, defaultPf: 0.80, defaultRpm: 1425),
    StandardMotorPreset(powerKw: 2.2, powerHp: 3.0, defaultEfficiency: 0.86, defaultPf: 0.81, defaultRpm: 1430),
    StandardMotorPreset(powerKw: 4.0, powerHp: 5.5, defaultEfficiency: 0.88, defaultPf: 0.82, defaultRpm: 1440),
    StandardMotorPreset(powerKw: 5.5, powerHp: 7.5, defaultEfficiency: 0.89, defaultPf: 0.83, defaultRpm: 1445),
    StandardMotorPreset(powerKw: 7.5, powerHp: 10.0, defaultEfficiency: 0.90, defaultPf: 0.84, defaultRpm: 1450),
    StandardMotorPreset(powerKw: 11.0, powerHp: 15.0, defaultEfficiency: 0.91, defaultPf: 0.85, defaultRpm: 1455),
    StandardMotorPreset(powerKw: 15.0, powerHp: 20.0, defaultEfficiency: 0.92, defaultPf: 0.85, defaultRpm: 1460),
    StandardMotorPreset(powerKw: 22.0, powerHp: 30.0, defaultEfficiency: 0.93, defaultPf: 0.86, defaultRpm: 1465),
    StandardMotorPreset(powerKw: 30.0, powerHp: 40.0, defaultEfficiency: 0.935, defaultPf: 0.86, defaultRpm: 1470),
    StandardMotorPreset(powerKw: 45.0, powerHp: 60.0, defaultEfficiency: 0.94, defaultPf: 0.87, defaultRpm: 1475),
    StandardMotorPreset(powerKw: 55.0, powerHp: 75.0, defaultEfficiency: 0.945, defaultPf: 0.87, defaultRpm: 1480),
    StandardMotorPreset(powerKw: 75.0, powerHp: 100.0, defaultEfficiency: 0.95, defaultPf: 0.88, defaultRpm: 1482),
    StandardMotorPreset(powerKw: 110.0, powerHp: 150.0, defaultEfficiency: 0.955, defaultPf: 0.89, defaultRpm: 1485),
  ];
}

class MotorCalcInput {
  final MotorPhaseType phaseType;
  final MotorMachineType machineType;
  final MotorStarterType starterType;
  final double powerValue;
  final bool isPowerInHp;
  final double voltageV;
  final double efficiencyPercent;
  final double powerFactor;
  final double frequencyHz;
  final int polesCount;
  final double actualRotorRpm;

  const MotorCalcInput({
    this.phaseType = MotorPhaseType.threePhase,
    this.machineType = MotorMachineType.induction,
    this.starterType = MotorStarterType.starDelta,
    required this.powerValue,
    this.isPowerInHp = false,
    this.voltageV = 400.0,
    this.efficiencyPercent = 93.0,
    this.powerFactor = 0.86,
    this.frequencyHz = 50.0,
    this.polesCount = 4,
    this.actualRotorRpm = 1470.0,
  });
}

class MotorCalcOutput {
  final double shaftPowerKw;
  final double shaftPowerHp;
  final double inputElectricalKw;
  final double fullLoadCurrentA;
  final double startingCurrentA;
  final double synchronousSpeedRpm;
  final double slipPercent;
  final double ratedTorqueNm;
  final double mainContactorMinA;
  final double deltaContactorMinA;
  final double starContactorMinA;
  final double overloadRelaySettingA;
  final int recommendedBreakerA;
  final CalculationResult report;

  const MotorCalcOutput({
    required this.shaftPowerKw,
    required this.shaftPowerHp,
    required this.inputElectricalKw,
    required this.fullLoadCurrentA,
    required this.startingCurrentA,
    required this.synchronousSpeedRpm,
    required this.slipPercent,
    required this.ratedTorqueNm,
    required this.mainContactorMinA,
    required this.deltaContactorMinA,
    required this.starContactorMinA,
    required this.overloadRelaySettingA,
    required this.recommendedBreakerA,
    required this.report,
  });
}

class MotorCalcEngine {
  static const double sqrt3 = 1.7320508075688772;
  static const List<int> standardBreakers = [
    10, 16, 20, 25, 32, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630
  ];

  static MotorCalcOutput calculate(MotorCalcInput input, {String standardCode = 'IEC 60034 / IEC 60947-4-1'}) {
    // 1. تحويل القدرة إلى كيلو واط (القدرة الخارجة الميكانيكية)
    final pKw = input.isPowerInHp ? (input.powerValue * 0.7457) : input.powerValue;
    final pHp = input.isPowerInHp ? input.powerValue : (input.powerValue / 0.7457);

    // 2. التحقق من صحة المدخلات
    final eff = (input.efficiencyPercent / 100.0).clamp(0.40, 0.99);
    final pf = input.powerFactor.clamp(0.40, 1.0);
    final v = input.voltageV > 0 ? input.voltageV : 400.0;

    // 3. حساب القدرة الكهربائية الداخلة (Input Electrical Power)
    // P_in = P_out / η
    final pElecKw = pKw / eff;

    // 4. حساب تيار الحمل الكامل (FLC)
    // FLC = P_in / (√3 × V × PF)  ← هذا صحيح رياضياً
    // أو FLC = P_out / (√3 × V × η × PF) ← نفس النتيجة
    final phaseFactor = input.phaseType == MotorPhaseType.threePhase ? sqrt3 : 1.0;
    final flc = (pElecKw * 1000.0) / (phaseFactor * v * pf);

    // 5. حساب تيار البدء (Starting Current)
    double startMultiplier = 6.5;
    if (input.starterType == MotorStarterType.starDelta) {
      startMultiplier = 2.2; // تيار بدء ستار-دلتا ~ 33% من التيار المباشر
    } else if (input.starterType == MotorStarterType.softStarter) {
      startMultiplier = 3.0;
    } else if (input.starterType == MotorStarterType.vfd) {
      startMultiplier = 1.2;
    }
    final iStart = flc * startMultiplier;

    // 6. حساب السرعة والعزم
    final syncRpm = (120.0 * input.frequencyHz) / math.max(2, input.polesCount);
    final rotorRpm = input.machineType == MotorMachineType.synchronous
        ? syncRpm
        : math.min(syncRpm, input.actualRotorRpm);
    final slipPct = syncRpm > 0 ? ((syncRpm - rotorRpm) / syncRpm) * 100.0 : 0.0;
    final torqueNm = rotorRpm > 0 ? (9550.0 * pKw) / rotorRpm : 0.0;

    // 7. حساب مهمات البدء (Contactors & Overload)
    // الافتراضي DOL
    double kMain = flc * 1.15;
    double kDelta = 0.0;
    double kStar = 0.0;
    double overloadA = flc;

    if (input.starterType == MotorStarterType.starDelta) {
      // ✅ تصحيح هندسي: الكونتاكتور الرئيسي يجب أن يتحمل FLC كاملة
      kMain = flc; 
      // كونتاكتور الدلتا والنجمة يتحملان 58% و 33% على التوالي
      kDelta = flc * 0.58;
      kStar = flc * 0.33;
      // الأوفرلود يوضع في خط الدلتا (يتحمل 58% من التيار)
      overloadA = flc * 0.58;
    } else if (input.starterType == MotorStarterType.softStarter || input.starterType == MotorStarterType.vfd) {
      // في السوفت ستارتر والـ VFD، الكونتاكتور الرئيسي يتحمل FLC
      kMain = flc;
      // لا يوجد كونتاكتور دلتا أو نجمة
      kDelta = 0.0;
      kStar = 0.0;
      // الأوفرلود يضبط على FLC
      overloadA = flc;
    }

    // 8. اختيار القاطع (Breaker)
    int breakerIn = standardBreakers.last;
    final targetBreaker = flc * 1.25;
    for (final b in standardBreakers) {
      if (b >= targetBreaker) {
        breakerIn = b;
        break;
      }
    }

    // 9. الخطوات والتقرير
    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'حساب القدرة الكهربائية الداخلة',
        titleEn: 'Calculate Electrical Input Power',
        formulaUsed: 'P_in = P_out / η',
        substitution: '${pKw.toStringAsFixed(2)} / ${eff.toStringAsFixed(3)}',
        resultWithUnit: '${pElecKw.toStringAsFixed(2)} kW',
      ),
      CalculationStep(
        titleAr: 'حساب تيار الحمل الكامل (FLC)',
        titleEn: 'Motor Full Load Current (FLC)',
        formulaUsed: 'I_FLC = (P_in × 1000) / (√3 × V × PF)',
        substitution: '(${pElecKw.toStringAsFixed(2)} × 1000) / (1.732 × ${v.toInt()} × ${pf.toStringAsFixed(2)})',
        resultWithUnit: '${flc.toStringAsFixed(2)} A',
      ),
      CalculationStep(
        titleAr: 'حساب تيار البدء المتوقع',
        titleEn: 'Expected Starting Current',
        formulaUsed: 'I_start = I_FLC × multiplier',
        substitution: '${flc.toStringAsFixed(2)} × ${startMultiplier.toStringAsFixed(2)}',
        resultWithUnit: '${iStart.toStringAsFixed(1)} A',
      ),
    ];

    final warnings = <EngineWarning>[
      const EngineWarning(
        code: 'NAMEPLATE_PRIORITY',
        messageAr: 'تنبيه هندسي: تيار البدء والـ FLC الفعلي يعتمد على بيانات لوحة المحرك (Nameplate).',
        messageEn: 'Engineering Note: Actual FLC and starting current depend on the motor nameplate.',
      ),
    ];

    return MotorCalcOutput(
      shaftPowerKw: pKw,
      shaftPowerHp: pHp,
      inputElectricalKw: pElecKw,
      fullLoadCurrentA: flc,
      startingCurrentA: iStart,
      synchronousSpeedRpm: syncRpm,
      slipPercent: slipPct,
      ratedTorqueNm: torqueNm,
      mainContactorMinA: kMain,
      deltaContactorMinA: kDelta,
      starContactorMinA: kStar,
      overloadRelaySettingA: overloadA,
      recommendedBreakerA: breakerIn,
      report: CalculationResult(
        isSuccess: true,
        steps: steps,
        structuredWarnings: warnings,
        warningsAr: warnings.map((w) => w.messageAr).toList(),
        warningsEn: warnings.map((w) => w.messageEn).toList(),
        standardRef: standardCode,
      ),
    );
  }
}
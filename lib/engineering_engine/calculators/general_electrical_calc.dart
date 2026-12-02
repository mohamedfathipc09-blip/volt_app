import 'dart:math' as math;
import '../models/calculation_result.dart';

enum CircuitSystemType { dc, singlePhaseAc, threePhaseAc }

class ElectricalCalcInput {
  final CircuitSystemType systemType;
  final double? voltageV; // V
  final double? currentA; // I (A)
  final double? resistanceOhm; // R (Ω)
  final double? activePowerKw; // P (kW) - كهربائية داخلة أو ميكانيكية خارجة
  final double? apparentPowerKva; // S (kVA)
  final double? reactivePowerKvar; // Q (kVAR)
  final double? powerFactor; // PF (0.01 - 1.0)
  final double? frequencyHz; // f (Hz)
  final double? inductanceMh; // L (mH)
  final double? capacitanceUf; // C (µF)
  final double? operatingHours; // t (Hours) لحساب الطاقة kWh
  final double? efficiency; // η (0.01 - 1.0)
  final bool isMechanicalOutput;
  final double? tariffPerKwh; // سعر الكيلوواط ساعة (اختياري)
  final String currencyCode; // العملة (SAR, EGP, USD, ...)

  const ElectricalCalcInput({
    required this.systemType,
    this.voltageV,
    this.currentA,
    this.resistanceOhm,
    this.activePowerKw,
    this.apparentPowerKva,
    this.reactivePowerKvar,
    this.powerFactor,
    this.frequencyHz,
    this.inductanceMh,
    this.capacitanceUf,
    this.operatingHours,
    this.efficiency,
    this.isMechanicalOutput = false,
    this.tariffPerKwh,
    this.currencyCode = 'SAR',
  });
}

class GeneralElectricalCalc {
  static const double sqrt3 = 1.7320508075688772;

  static double roundTo(double value, int decimals) {
    final factor = math.pow(10, decimals).toDouble();
    return (value * factor).round() / factor;
  }

  static CalculationResult solve(ElectricalCalcInput input) {
    final steps = <CalculationStep>[];
    final metrics = <OutputMetric>[];
    final warningsAr = <String>[];
    final warningsEn = <String>[];
    final assumptions = <Assumption>[];

    double? v = input.voltageV;
    double? i = input.currentA;
    double? r = input.resistanceOhm;
    double? pKw = input.activePowerKw;
    double? sKva = input.apparentPowerKva;
    double? qKvar = input.reactivePowerKvar;
    double? pf = input.powerFactor;
    final double f = input.frequencyHz ?? 50.0;
    final double hours = input.operatingHours ?? 1.0;
    final double eff = input.efficiency ?? 1.0;

    final bool isDc = input.systemType == CircuitSystemType.dc;
    final bool is3Ph = input.systemType == CircuitSystemType.threePhaseAc;
    final double phaseFactor = is3Ph ? sqrt3 : 1.0;
    final String phasePrefix = is3Ph ? '√3 × ' : '';

    // 0. التحقق الصارم من المدخلات
    if (v != null && v <= 0) {
      return CalculationResult.error(
        'يجب أن يكون الجهد (V) أكبر من الصفر.',
        'Voltage (V) must be greater than zero.',
      );
    }
    if (i != null && i <= 0) {
      return CalculationResult.error(
        'يجب أن يكون التيار (A) أكبر من الصفر.',
        'Current (A) must be greater than zero.',
      );
    }
    if (r != null && r <= 0) {
      return CalculationResult.error(
        'يجب أن تكون المقاومة (Ω) أكبر من الصفر.',
        'Resistance (Ω) must be greater than zero.',
      );
    }
    if (pKw != null && pKw <= 0) {
      return CalculationResult.error(
        'يجب أن تكون القدرة الفعالة (kW) أكبر من الصفر.',
        'Active Power (kW) must be greater than zero.',
      );
    }
    if (sKva != null && sKva <= 0) {
      return CalculationResult.error(
        'يجب أن تكون القدرة الظاهرية (kVA) أكبر من الصفر.',
        'Apparent Power (kVA) must be greater than zero.',
      );
    }
    if (!isDc && pf != null && (pf <= 0 || pf > 1.0)) {
      return CalculationResult.error(
        'معامل القدرة (PF) يجب أن يكون بين 0.01 و 1.00.',
        'Power Factor (PF) must be between 0.01 and 1.00.',
      );
    }
    if (eff <= 0 || eff > 1.0) {
      return CalculationResult.error(
        'الكفاءة (η) يجب أن تكون أكبر من 0 ولا تتجاوز 1.00.',
        'Efficiency (η) must be in (0, 1.00].',
      );
    }
    if (f <= 0) {
      return CalculationResult.error(
        'يجب أن يكون التردد (Hz) أكبر من الصفر.',
        'Frequency (Hz) must be greater than zero.',
      );
    }
    if (hours < 0) {
      return CalculationResult.error(
        'ساعات التشغيل لا يمكن أن تكون سالبة.',
        'Operating hours cannot be negative.',
      );
    }
    if (input.tariffPerKwh != null && input.tariffPerKwh! < 0) {
      return CalculationResult.error(
        'سعر التعرفة لا يمكن أن يكون سالباً.',
        'Tariff per kWh cannot be negative.',
      );
    }

    if (isDc) {
      pf = 1.0;
    }

    // تحويل قدرة الخرج الميكانيكية إلى قدرة كهربائية داخلة عند تفعيل الخيار
    if (input.isMechanicalOutput && pKw != null) {
      final double electricalInputKw = pKw / eff;
      steps.add(
        CalculationStep(
          titleAr: 'حساب القدرة الكهربائية الداخلة (P_in)',
          titleEn: 'Calculate Electrical Input Power (P_in)',
          formulaUsed: 'P_in = P_out / η',
          substitution: '${pKw.toStringAsFixed(2)} / ${eff.toStringAsFixed(2)}',
          resultWithUnit: '${electricalInputKw.toStringAsFixed(3)} kW',
        ),
      );
      pKw = electricalInputKw;
    }

    // 1. حساب المفاعلة الحثية والسعوية والمعاوقة (إن توفرت L أو C في دوائر AC)
    double xl = 0.0;
    double xc = 0.0;
    double? z;

    if (!isDc && input.inductanceMh != null && input.inductanceMh! > 0) {
      final lHenries = input.inductanceMh! / 1000.0;
      xl = 2 * math.pi * f * lHenries;
      steps.add(
        CalculationStep(
          titleAr: 'حساب المفاعلة الحثية (XL)',
          titleEn: 'Inductive Reactance (XL)',
          formulaUsed: 'XL = 2 × π × f × L',
          substitution:
              '2 × 3.1416 × ${f.toStringAsFixed(1)} × ${lHenries.toStringAsFixed(5)}',
          resultWithUnit: '${xl.toStringAsFixed(3)} Ω',
        ),
      );
      metrics.add(
        OutputMetric(
          symbol: 'XL',
          labelAr: 'المفاعلة الحثية',
          labelEn: 'Inductive Reactance',
          value: xl,
          unit: 'Ω',
        ),
      );
    }

    if (!isDc && input.capacitanceUf != null && input.capacitanceUf! > 0) {
      final cFarads = input.capacitanceUf! / 1e6;
      xc = 1.0 / (2 * math.pi * f * cFarads);
      steps.add(
        CalculationStep(
          titleAr: 'حساب المفاعلة السعوية (XC)',
          titleEn: 'Capacitive Reactance (XC)',
          formulaUsed: 'XC = 1 / (2 × π × f × C)',
          substitution:
              '1 / (2 × 3.1416 × ${f.toStringAsFixed(1)} × ${cFarads.toStringAsExponential(2)})',
          resultWithUnit: '${xc.toStringAsFixed(3)} Ω',
        ),
      );
      metrics.add(
        OutputMetric(
          symbol: 'XC',
          labelAr: 'المفاعلة السعوية',
          labelEn: 'Capacitive Reactance',
          value: xc,
          unit: 'Ω',
        ),
      );
    }

    if (!isDc && (xl > 0 || xc > 0) && r != null) {
      final netX = (xl - xc).abs();
      z = math.sqrt((r * r) + (netX * netX));
      steps.add(
        CalculationStep(
          titleAr: 'حساب المعاوقة الكلية (Z)',
          titleEn: 'Total Impedance (Z)',
          formulaUsed: 'Z = √(R² + (XL - XC)²)',
          substitution:
              '√(${r.toStringAsFixed(2)}² + (${xl.toStringAsFixed(2)} - ${xc.toStringAsFixed(2)})²)',
          resultWithUnit: '${z.toStringAsFixed(3)} Ω',
        ),
      );
      if (pf == null && z > 0) {
        pf = r / z;
        steps.add(
          CalculationStep(
            titleAr: 'استنتاج معامل القدرة من المعاوقة (PF)',
            titleEn: 'Derive Power Factor from Impedance (PF)',
            formulaUsed: 'PF = R / Z',
            substitution: '${r.toStringAsFixed(2)} / ${z.toStringAsFixed(3)}',
            resultWithUnit: pf.toStringAsFixed(3),
          ),
        );
      }
    }

    // 2. حل مثلث القدرة (P, S, Q, PF)
    if (pKw != null && sKva != null && pf == null && sKva > 0) {
      if (pKw > sKva) {
        return CalculationResult.error(
          'القدرة الفعالة (kW) لا يمكن أن تكون أكبر من القدرة الظاهرية (kVA).',
          'Active Power (kW) cannot exceed Apparent Power (kVA).',
        );
      }
      pf = pKw / sKva;
      steps.add(
        CalculationStep(
          titleAr: 'حساب معامل القدرة (PF)',
          titleEn: 'Calculate Power Factor (PF)',
          formulaUsed: 'PF = P / S',
          substitution: '${pKw.toStringAsFixed(3)} / ${sKva.toStringAsFixed(3)}',
          resultWithUnit: pf.toStringAsFixed(3),
        ),
      );
    }

    if (pKw != null && qKvar != null && sKva == null) {
      sKva = math.sqrt((pKw * pKw) + (qKvar * qKvar));
      pf ??= sKva > 0 ? pKw / sKva : 1.0;
      steps.add(
        CalculationStep(
          titleAr: 'حساب القدرة الظاهرية (S)',
          titleEn: 'Calculate Apparent Power (S)',
          formulaUsed: 'S = √(P² + Q²)',
          substitution:
              '√(${pKw.toStringAsFixed(2)}² + ${qKvar.toStringAsFixed(2)}²)',
          resultWithUnit: '${sKva.toStringAsFixed(3)} kVA',
        ),
      );
    }

    // 3. استنتاج الجهد أو التيار أو المقاومة/المعاوقة
    final effectivePf = pf ?? (isDc ? 1.0 : 0.85);
    if (!isDc && pf == null) {
      warningsAr.add('تم افتراض معامل القدرة (PF = 0.85) لعدم إدخاله.');
      warningsEn.add(
        'Power Factor assumed as (PF = 0.85) since it was not provided.',
      );
      assumptions.add(
        const Assumption(
          parameter: 'Power Factor (PF)',
          assumedValue: '0.85',
          reasonAr: 'تم افتراض PF = 0.85 لعدم إدخاله في دائرة التيار المتردد.',
          reasonEn: 'Assumed PF = 0.85 since it was omitted in an AC circuit.',
        ),
      );
      pf = effectivePf;
    }

    // أ) إذا توفر الجهد والتيار
    if (v != null && i != null) {
      if (isDc && r == null && i > 0) {
        r = v / i;
        steps.add(
          CalculationStep(
            titleAr: 'حساب المقاومة (R)',
            titleEn: 'Calculate Resistance (R)',
            formulaUsed: 'R = V / I',
            substitution: '${v.toStringAsFixed(1)} / ${i.toStringAsFixed(2)}',
            resultWithUnit: '${r.toStringAsFixed(3)} Ω',
          ),
        );
      } else if (!isDc && z == null && i > 0) {
        z = is3Ph ? (v / (sqrt3 * i)) : (v / i);
        steps.add(
          CalculationStep(
            titleAr: 'حساب المعاوقة المكافئة للطور (Z)',
            titleEn: 'Calculate Equivalent Phase Impedance (Z)',
            formulaUsed: is3Ph ? 'Z = V / (√3 × I)' : 'Z = V / I',
            substitution: is3Ph
                ? '${v.toStringAsFixed(1)} / (1.732 × ${i.toStringAsFixed(2)})'
                : '${v.toStringAsFixed(1)} / ${i.toStringAsFixed(2)}',
            resultWithUnit: '${z.toStringAsFixed(3)} Ω',
          ),
        );
      }
      if (pKw == null) {
        pKw = (phaseFactor * v * i * effectivePf) / 1000.0;
        steps.add(
          CalculationStep(
            titleAr: 'حساب القدرة الفعالة (P)',
            titleEn: 'Calculate Active Power (P)',
            formulaUsed: isDc
                ? 'P = (V × I) / 1000'
                : 'P = ($phasePrefix V × I × PF) / 1000',
            substitution: isDc
                ? '(${v.toStringAsFixed(1)} × ${i.toStringAsFixed(2)}) / 1000'
                : '($phasePrefix${v.toStringAsFixed(1)} × ${i.toStringAsFixed(2)} × ${effectivePf.toStringAsFixed(2)}) / 1000',
            resultWithUnit: '${pKw.toStringAsFixed(3)} kW',
          ),
        );
      }
    }

    // ب) إذا توفر الجهد والمقاومة/المعاوقة
    if (v != null && (z ?? r) != null && i == null) {
      final imp = z ?? r!;
      if (imp > 0) {
        i = is3Ph ? (v / (sqrt3 * imp)) : (v / imp);
        steps.add(
          CalculationStep(
            titleAr: 'حساب التيار الكهربائي (I)',
            titleEn: 'Calculate Current (I)',
            formulaUsed: is3Ph ? 'I = V / (√3 × Z)' : 'I = V / Z',
            substitution: is3Ph
                ? '${v.toStringAsFixed(1)} / (1.732 × ${imp.toStringAsFixed(2)})'
                : '${v.toStringAsFixed(1)} / ${imp.toStringAsFixed(2)}',
            resultWithUnit: '${i.toStringAsFixed(3)} A',
          ),
        );
        pKw ??= (phaseFactor * v * i * effectivePf) / 1000.0;
      }
    }

    // ج) إذا توفر التيار والمقاومة/المعاوقة
    if (i != null && (z ?? r) != null && v == null) {
      final imp = z ?? r!;
      v = is3Ph ? (sqrt3 * i * imp) : (i * imp);
      steps.add(
        CalculationStep(
          titleAr: 'حساب الجهد الكهربائي (V)',
          titleEn: 'Calculate Voltage (V)',
          formulaUsed: is3Ph ? 'V = √3 × I × Z' : 'V = I × Z',
          substitution: is3Ph
              ? '1.732 × ${i.toStringAsFixed(2)} × ${imp.toStringAsFixed(2)}'
              : '${i.toStringAsFixed(2)} × ${imp.toStringAsFixed(2)}',
          resultWithUnit: '${v.toStringAsFixed(2)} V',
        ),
      );
      pKw ??= (phaseFactor * v * i * effectivePf) / 1000.0;
    }

    // د) إذا توفر الجهد والقدرة الفعالة (P)
    if (v != null && pKw != null && i == null && v > 0) {
      i = (pKw * 1000.0) / (phaseFactor * v * effectivePf);
      steps.add(
        CalculationStep(
          titleAr: 'حساب التيار من القدرة الفعالة (I)',
          titleEn: 'Calculate Current from Active Power (I)',
          formulaUsed: isDc
              ? 'I = (P × 1000) / V'
              : 'I = (P × 1000) / ($phasePrefix V × PF)',
          substitution: isDc
              ? '(${pKw.toStringAsFixed(3)} × 1000) / ${v.toStringAsFixed(1)}'
              : '(${pKw.toStringAsFixed(3)} × 1000) / ($phasePrefix${v.toStringAsFixed(1)} × ${effectivePf.toStringAsFixed(2)})',
          resultWithUnit: '${i.toStringAsFixed(2)} A',
        ),
      );
      if (isDc && r == null && i > 0) {
        r = v / i;
      } else if (!isDc && z == null && i > 0) {
        z = is3Ph ? (v / (sqrt3 * i)) : (v / i);
        steps.add(
          CalculationStep(
            titleAr: 'حساب المعاوقة المكافئة للطور (Z)',
            titleEn: 'Calculate Equivalent Phase Impedance (Z)',
            formulaUsed: is3Ph ? 'Z = V / (√3 × I)' : 'Z = V / I',
            substitution: is3Ph
                ? '${v.toStringAsFixed(1)} / (1.732 × ${i.toStringAsFixed(2)})'
                : '${v.toStringAsFixed(1)} / ${i.toStringAsFixed(2)}',
            resultWithUnit: '${z.toStringAsFixed(2)} Ω',
          ),
        );
      }
    }

    // هـ) إذا توفر الجهد والقدرة الظاهرية (S)
    if (v != null && sKva != null && i == null && v > 0) {
      i = (sKva * 1000.0) / (phaseFactor * v);
      steps.add(
        CalculationStep(
          titleAr: 'حساب التيار من القدرة الظاهرية (I)',
          titleEn: 'Calculate Current from Apparent Power (I)',
          formulaUsed: 'I = (S × 1000) / ($phasePrefix V)',
          substitution:
              '(${sKva.toStringAsFixed(3)} × 1000) / ($phasePrefix${v.toStringAsFixed(1)})',
          resultWithUnit: '${i.toStringAsFixed(2)} A',
        ),
      );
      pKw ??= sKva * effectivePf;
      if (!isDc && z == null && i > 0) {
        z = is3Ph ? (v / (sqrt3 * i)) : (v / i);
      }
    }

    // و) إذا توفر التيار والقدرة الفعالة (P)
    if (i != null && pKw != null && v == null && i > 0) {
      v = (pKw * 1000.0) / (phaseFactor * i * effectivePf);
      steps.add(
        CalculationStep(
          titleAr: 'حساب الجهد من القدرة والتيار (V)',
          titleEn: 'Calculate Voltage from Power & Current (V)',
          formulaUsed: 'V = (P × 1000) / ($phasePrefix I × PF)',
          substitution:
              '(${pKw.toStringAsFixed(3)} × 1000) / ($phasePrefix${i.toStringAsFixed(2)} × ${effectivePf.toStringAsFixed(2)})',
          resultWithUnit: '${v.toStringAsFixed(2)} V',
        ),
      );
    }

    if (v == null && i == null && pKw == null && sKva == null && z == null) {
      return CalculationResult.error(
        'الرجاء إدخال قيمتين على الأقل (مثال: الجهد والتيار، أو الجهد والقدرة) لإجراء الحساب.',
        'Please enter at least two known parameters (e.g., Voltage & Current, or Voltage & Power).',
      );
    }

    // 4. استكمال باقي عناصر القدرة والطاقة والتكلفة
    if (!isDc && pKw != null && sKva == null && effectivePf > 0) {
      sKva = pKw / effectivePf;
      steps.add(
        CalculationStep(
          titleAr: 'حساب القدرة الظاهرية (S)',
          titleEn: 'Calculate Apparent Power (S)',
          formulaUsed: 'S = P / PF',
          substitution:
              '${pKw.toStringAsFixed(3)} / ${effectivePf.toStringAsFixed(2)}',
          resultWithUnit: '${sKva.toStringAsFixed(2)} kVA',
        ),
      );
    }

    if (!isDc && sKva != null && pKw != null && qKvar == null) {
      final diff = (sKva * sKva) - (pKw * pKw);
      qKvar = diff > 0 ? math.sqrt(diff) : 0.0;
      steps.add(
        CalculationStep(
          titleAr: 'حساب القدرة غير الفعالة (Q)',
          titleEn: 'Calculate Reactive Power (Q)',
          formulaUsed: 'Q = √(S² - P²)',
          substitution:
              '√(${sKva.toStringAsFixed(2)}² - ${pKw.toStringAsFixed(2)}²)',
          resultWithUnit: '${qKvar.toStringAsFixed(2)} kVAR',
        ),
      );
    }

    double? energyKwh;
    double? energyCost;
    if (pKw != null) {
      energyKwh = pKw * hours;
      steps.add(
        CalculationStep(
          titleAr: 'حساب الطاقة الكهربائية المستهلكة (E)',
          titleEn: 'Calculate Electrical Energy (E)',
          formulaUsed: 'E = P (kW) × t (h)',
          substitution:
              '${pKw.toStringAsFixed(3)} × ${hours.toStringAsFixed(1)}',
          resultWithUnit: '${energyKwh.toStringAsFixed(1)} kWh',
        ),
      );
      if (input.tariffPerKwh != null) {
        energyCost = energyKwh * input.tariffPerKwh!;
        steps.add(
          CalculationStep(
            titleAr: 'حساب التكلفة التقديرية للطاقة',
            titleEn: 'Calculate Estimated Energy Cost',
            formulaUsed: 'Cost = E (kWh) × Tariff',
            substitution:
                '${energyKwh.toStringAsFixed(1)} × ${input.tariffPerKwh!.toStringAsFixed(3)}',
            resultWithUnit:
                '${energyCost.toStringAsFixed(2)} ${input.currencyCode}',
          ),
        );
      }
    }

    // 5. تعبئة المخرجات النهائية
    if (v != null) {
      metrics.add(OutputMetric(symbol: 'V', labelAr: 'الجهد الكهربائي', labelEn: 'Voltage', value: v, unit: 'V'));
    }
    if (i != null) {
      metrics.add(OutputMetric(symbol: 'I', labelAr: 'شدة التيار', labelEn: 'Current', value: i, unit: 'A'));
    }
    if (r != null) {
      metrics.add(OutputMetric(symbol: 'R', labelAr: 'المقاومة الأومية', labelEn: 'Resistance', value: r, unit: 'Ω'));
    }
    if (z != null) {
      metrics.add(OutputMetric(symbol: 'Z', labelAr: 'المعاوقة الكلية', labelEn: 'Impedance', value: z, unit: 'Ω'));
    }
    if (pKw != null) {
      metrics.add(OutputMetric(symbol: 'P (W)', labelAr: 'القدرة بالواط', labelEn: 'Power (Watts)', value: pKw * 1000, unit: 'W'));
      metrics.add(OutputMetric(symbol: 'P (kW)', labelAr: 'القدرة الفعالة (الداخلة)', labelEn: 'Active Power (Input)', value: pKw, unit: 'kW'));
    }
    if (!isDc && sKva != null) {
      metrics.add(OutputMetric(symbol: 'S', labelAr: 'القدرة الظاهرية', labelEn: 'Apparent Power', value: sKva, unit: 'kVA'));
    }
    if (!isDc && qKvar != null) {
      metrics.add(OutputMetric(symbol: 'Q', labelAr: 'القدرة غير الفعالة', labelEn: 'Reactive Power', value: qKvar, unit: 'kVAR'));
    }
    if (!isDc && pf != null) {
      metrics.add(OutputMetric(symbol: 'PF', labelAr: 'معامل القدرة (cos φ)', labelEn: 'Power Factor', value: pf, unit: ''));
    }
    if (energyKwh != null) {
      metrics.add(OutputMetric(symbol: 'E', labelAr: 'الطاقة المستهلكة', labelEn: 'Energy', value: energyKwh, unit: 'kWh'));
    }
    if (energyCost != null) {
      metrics.add(
        OutputMetric(
          symbol: 'Cost',
          labelAr: 'التكلفة التقديرية',
          labelEn: 'Estimated Cost',
          value: energyCost,
          unit: input.currencyCode,
        ),
      );
    }

    return CalculationResult(
      isSuccess: true,
      metrics: metrics,
      steps: steps,
      warningsAr: warningsAr,
      warningsEn: warningsEn,
      assumptions: assumptions,
      standardRef: 'IEC 60027-1 / IEEE Std 1459',
      confidenceLevel: ConfidenceLevel.deterministic,
    );
  }
}
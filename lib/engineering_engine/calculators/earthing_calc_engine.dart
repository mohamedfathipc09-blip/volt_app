import 'dart:math' as math;
import '../models/calculation_result.dart';

class EarthingSystemInfo {
  final String code;
  final String titleAr;
  final String titleEn;
  final String descriptionAr;
  final String descriptionEn;
  final String usageAr;
  final String usageEn;

  const EarthingSystemInfo({
    required this.code,
    required this.titleAr,
    required this.titleEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.usageAr,
    required this.usageEn,
  });

  static const List<EarthingSystemInfo> systems = [
    EarthingSystemInfo(
      code: 'TN-S',
      titleAr: 'نظام TN-S (خط التعادل N وخط الأرضي PE منفصلان بالكامل)',
      titleEn: 'TN-S System (Separate Neutral & Protective Earth)',
      descriptionAr: 'يمتد موصل التعادل (N) وموصل الحماية (PE) بشكل منفصل تماماً من المحول حتى آخر حمل.',
      descriptionEn: 'Neutral (N) and Protective Earth (PE) are separate conductors throughout the network.',
      usageAr: 'الأكثر أماناً، يُستخدم في المباني الحديثة، المستشفيات، ومراكز البيانات.',
      usageEn: 'Safest standard system; used in modern buildings, hospitals, and data centers.',
    ),
    EarthingSystemInfo(
      code: 'TN-C-S',
      titleAr: 'نظام TN-C-S (مشترك في الشبكة ومنفصل داخل المبنى - PME)',
      titleEn: 'TN-C-S System (Combined PEN in Supply, Separated in Building)',
      descriptionAr: 'يدمج التعادل والأرضي في موصل واحد (PEN) من المحول ثم ينفصلان في اللوحة الرئيسية (MDB) إلى N و PE.',
      descriptionEn: 'Combined PEN in distribution main, split into separate N and PE at the building MDB.',
      usageAr: 'شائع جداً في شبكات التوزيع العامة والمباني السكنية والتجارية.',
      usageEn: 'Widely used in public utility distribution networks and commercial buildings.',
    ),
    EarthingSystemInfo(
      code: 'TT',
      titleAr: 'نظام TT (أرضي المحول مستقل عن بئر أرضي المستهلك)',
      titleEn: 'TT System (Independent Consumer Earth Electrode)',
      descriptionAr: 'نقطة تعادل المحول مؤرضة، والمستهلك يمتلك بئر تأريض محلي مستقل تماماً.',
      descriptionEn: 'Source is earthed, and consumer installation has its own independent earth electrode.',
      usageAr: 'المواقع المؤقتة، الإنارة الخارجية، والمناطق الريفية (يشترط وجود RCD إلزامياً).',
      usageEn: 'Outdoor lighting, construction sites, and rural networks (RCD protection is mandatory).',
    ),
    EarthingSystemInfo(
      code: 'IT',
      titleAr: 'نظام IT (نقطة تعادل المصدر معزولة أو مؤرضة عبر معاوقة عالية)',
      titleEn: 'IT System (Isolated or High-Impedance Earthed Source)',
      descriptionAr: 'لا تفصل التغذية عند العطل الأرضي الأول بل يعطي جهاز مراقبة العزل (IMD) إنذاراً فقط.',
      descriptionEn: 'First earth fault does not trip supply; Insulation Monitoring Device (IMD) triggers an alarm.',
      usageAr: 'غرف العمليات الجراحية، العناية المركزة، والمصانع الكيميائية الحرجة.',
      usageEn: 'Hospital operating theaters, ICUs, and critical continuous process plants.',
    ),
  ];
}

class EarthingCalcInput {
  final double soilResistivityOhmM;
  final double rodLengthM;
  final double rodDiameterMm;
  final int rodsCount;
  final double phaseConductorMm2;
  final double earthFaultCurrentKa;
  final double clearingTimeSec;
  final double maxAllowedResistanceOhm; // ✅ إضافة حد المقاومة المسموح به

  const EarthingCalcInput({
    this.soilResistivityOhmM = 100.0,
    this.rodLengthM = 2.4,
    this.rodDiameterMm = 16.0,
    this.rodsCount = 3,
    this.phaseConductorMm2 = 35.0,
    this.earthFaultCurrentKa = 8.0,
    this.clearingTimeSec = 0.2,
    this.maxAllowedResistanceOhm = 5.0,
  });
}

class EarthingCalcOutput {
  final double singleRodResistanceOhm;
  final double totalEarthResistanceOhm;
  final double minPeAdiabaticMm2;
  final double recommendedPeTableMm2;
  final double maxPermissibleTouchVoltageV;
  final double maxPermissibleStepVoltageV;
  final bool isResistanceCompliant;
  final CalculationResult report;

  const EarthingCalcOutput({
    required this.singleRodResistanceOhm,
    required this.totalEarthResistanceOhm,
    required this.minPeAdiabaticMm2,
    required this.recommendedPeTableMm2,
    required this.maxPermissibleTouchVoltageV,
    required this.maxPermissibleStepVoltageV,
    required this.isResistanceCompliant,
    required this.report,
  });
}

class EarthingCalcEngine {
  static const List<double> standardSizes = [
    1.5, 2.5, 4.0, 6.0, 10.0, 16.0, 25.0, 35.0, 50.0, 70.0, 95.0, 120.0, 150.0
  ];

  static EarthingCalcOutput calculate(EarthingCalcInput input, {String standardCode = 'IEC 60364-5-54 / IEEE Std 80'}) {
    final dMeters = (input.rodDiameterMm / 1000.0).clamp(0.008, 0.1);
    final l = input.rodLengthM.clamp(1.0, 30.0);

    // 1. حساب مقاومة القضيب الواحد (Dwight Formula)
    final r1 = (input.soilResistivityOhmM / (2 * math.pi * l)) * (math.log((8 * l) / dMeters) - 1.0);

    // 2. حساب مقاومة النظام (معامل التباعد)
    final n = math.max(1, input.rodsCount);
    double spacingFactor;
    if (n == 1) {
      spacingFactor = 1.0;
    } else if (n == 2) {
      spacingFactor = 1.16;
    } else if (n <= 4) {
      spacingFactor = 1.28;
    } else {
      spacingFactor = 1.40;
    }
    final rTotal = (r1 / n) * spacingFactor;

    // 3. حساب الحد الأدنى لمقطع PE (Adiabatic Equation)
    // S = Isc × √t / k (k = 143 للنحاس XLPE)
    final sAdiabatic = (input.earthFaultCurrentKa * 1000.0 * math.sqrt(input.clearingTimeSec)) / 143.0;

    // 4. حساب مقطع PE وفق جدول IEC 60364-5-54 (بناءً على مقطع الطور)
    double sTableRaw;
    if (input.phaseConductorMm2 <= 16.0) {
      sTableRaw = input.phaseConductorMm2;
    } else if (input.phaseConductorMm2 <= 35.0) {
      sTableRaw = 16.0;
    } else {
      sTableRaw = input.phaseConductorMm2 / 2.0;
    }

    // 5. اختيار مقطع PE القياسي
    final targetPe = math.max(sAdiabatic, sTableRaw);
    double finalPeMm2 = standardSizes.last;
    for (final s in standardSizes) {
      if (s >= targetPe) {
        finalPeMm2 = s;
        break;
      }
    }

    // 6. حساب جهد اللمس والخطوة (IEEE 80)
    final sqrtT = math.sqrt(input.clearingTimeSec.clamp(0.03, 3.0));
    final vTouchMax = (1000.0 + 1.5 * input.soilResistivityOhmM) * (0.116 / sqrtT);
    final vStepMax = (1000.0 + 6.0 * input.soilResistivityOhmM) * (0.116 / sqrtT);

    // 7. التحقق من الامتثال
    final isCompliant = rTotal <= input.maxAllowedResistanceOhm;

    return EarthingCalcOutput(
      singleRodResistanceOhm: r1,
      totalEarthResistanceOhm: rTotal,
      minPeAdiabaticMm2: sAdiabatic,
      recommendedPeTableMm2: finalPeMm2,
      maxPermissibleTouchVoltageV: vTouchMax,
      maxPermissibleStepVoltageV: vStepMax,
      isResistanceCompliant: isCompliant,
      report: CalculationResult(
        isSuccess: true,
        standardRef: standardCode,
        steps: [
          CalculationStep(
            titleAr: 'مقاومة القضيب الواحد (معادلة دوايت)',
            titleEn: 'Single Rod Resistance (Dwight Formula)',
            formulaUsed: 'R1 = (ρ / 2πL) × (ln(8L/d) - 1)',
            substitution: '(${input.soilResistivityOhmM} / 2π × $l) × (ln(8 × $l / ${dMeters.toStringAsFixed(3)}) - 1)',
            resultWithUnit: '${r1.toStringAsFixed(2)} Ω',
          ),
          CalculationStep(
            titleAr: 'المقاومة الكلية للنظام ($n قضبان)',
            titleEn: 'Total System Resistance ($n Rods)',
            formulaUsed: 'R_total = (R1 / n) × Spacing Factor',
            substitution: '(${r1.toStringAsFixed(2)} / $n) × ${spacingFactor.toStringAsFixed(2)}',
            resultWithUnit: '${rTotal.toStringAsFixed(2)} Ω',
          ),
          CalculationStep(
            titleAr: 'المقطع الحراري الأدنى لـ PE (Adiabatic)',
            titleEn: 'Minimum PE Thermal Withstand (Adiabatic)',
            formulaUsed: 'S = Isc × √t / k',
            substitution: '(${(input.earthFaultCurrentKa * 1000).toStringAsFixed(0)} × √${input.clearingTimeSec}) / 143',
            resultWithUnit: '${sAdiabatic.toStringAsFixed(2)} mm²',
          ),
        ],
        warningsAr: isCompliant ? [] : ['مقاومة التأريض الكلية تتجاوز الحد المسموح (${input.maxAllowedResistanceOhm}Ω)، يلزم زيادة عدد أو طول القضبان.'],
        warningsEn: isCompliant ? [] : ['Total earthing resistance exceeds limit (${input.maxAllowedResistanceOhm}Ω); increase rod count or length.'],
      ),
    );
  }
}
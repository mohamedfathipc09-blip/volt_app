import 'dart:math' as math;
import '../models/calculation_result.dart';

/// وزن جسم الإنسان المرجعي في معادلات IEEE Std 80 (Clause 8.3 & 8.4)
enum EarthingBodyWeight {
  kg50(50, 0.116),
  kg70(70, 0.157);

  final int weightKg;
  final double dalzielConstant; // ثابت دالزيل (0.116 لوزن 50 كجم، 0.157 لوزن 70 كجم)

  const EarthingBodyWeight(this.weightKg, this.dalzielConstant);
}

/// قيم معامل k الموثقة لموصل الحماية PE وفق IEC 60364-5-54 (Table 54.2 & Table 54.3)
enum PeInsulationPreset {
  copperXlpeInCable(
    kValue: 143.0,
    labelAr: 'نحاس معزول XLPE/EPR داخل كابل (90°C ← 250°C)',
    labelEn: 'Copper XLPE/EPR in cable (90°C → 250°C)',
    reference: 'IEC 60364-5-54 Table 54.3',
  ),
  copperPvcInCable(
    kValue: 115.0,
    labelAr: 'نحاس معزول PVC داخل كابل (70°C ← 160°C)',
    labelEn: 'Copper PVC in cable (70°C → 160°C)',
    reference: 'IEC 60364-5-54 Table 54.3',
  ),
  copperPvcSeparate(
    kValue: 143.0,
    labelAr: 'نحاس معزول PVC منفصل عن الكابل (30°C ← 160°C)',
    labelEn: 'Copper PVC separate conductor (30°C → 160°C)',
    reference: 'IEC 60364-5-54 Table 54.2',
  ),
  copperXlpeSeparate(
    kValue: 176.0,
    labelAr: 'نحاس معزول XLPE/EPR منفصل عن الكابل (30°C ← 250°C)',
    labelEn: 'Copper XLPE/EPR separate conductor (30°C → 250°C)',
    reference: 'IEC 60364-5-54 Table 54.2',
  ),
  aluminumXlpeInCable(
    kValue: 94.0,
    labelAr: 'ألومنيوم معزول XLPE/EPR داخل كابل (90°C ← 250°C)',
    labelEn: 'Aluminum XLPE/EPR in cable (90°C → 250°C)',
    reference: 'IEC 60364-5-54 Table 54.3',
  ),
  aluminumPvcInCable(
    kValue: 76.0,
    labelAr: 'ألومنيوم معزول PVC داخل كابل (70°C ← 160°C)',
    labelEn: 'Aluminum PVC in cable (70°C → 160°C)',
    reference: 'IEC 60364-5-54 Table 54.3',
  );

  final double kValue;
  final String labelAr;
  final String labelEn;
  final String reference;

  const PeInsulationPreset({
    required this.kValue,
    required this.labelAr,
    required this.labelEn,
    required this.reference,
  });
}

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
      descriptionAr:
          'يمتد موصل التعادل (N) وموصل الحماية (PE) بشكل منفصل تماماً من المحول حتى آخر حمل.',
      descriptionEn:
          'Neutral (N) and Protective Earth (PE) are separate conductors throughout the network.',
      usageAr: 'الأكثر أماناً، يُستخدم في المباني الحديثة، المستشفيات، ومراكز البيانات.',
      usageEn:
          'Safest standard system; used in modern buildings, hospitals, and data centers.',
    ),
    EarthingSystemInfo(
      code: 'TN-C-S',
      titleAr: 'نظام TN-C-S (مشترك في الشبكة ومنفصل داخل المبنى - PME)',
      titleEn: 'TN-C-S System (Combined PEN in Supply, Separated in Building)',
      descriptionAr:
          'يدمج التعادل والأرضي في موصل واحد (PEN) من المحول ثم ينفصلان في اللوحة الرئيسية (MDB) إلى N و PE.',
      descriptionEn:
          'Combined PEN in distribution main, split into separate N and PE at the building MDB.',
      usageAr: 'شائع جداً في شبكات التوزيع العامة والمباني السكنية والتجارية.',
      usageEn:
          'Widely used in public utility distribution networks and commercial buildings.',
    ),
    EarthingSystemInfo(
      code: 'TT',
      titleAr: 'نظام TT (أرضي المحول مستقل عن بئر أرضي المستهلك)',
      titleEn: 'TT System (Independent Consumer Earth Electrode)',
      descriptionAr:
          'نقطة تعادل المحول مؤرضة، والمستهلك يمتلك بئر تأريض محلي مستقل تماماً.',
      descriptionEn:
          'Source is earthed, and consumer installation has its own independent earth electrode.',
      usageAr:
          'المواقع المؤقتة، الإنارة الخارجية، والمناطق الريفية (يشترط وجود RCD إلزامياً).',
      usageEn:
          'Outdoor lighting, construction sites, and rural networks (RCD protection is mandatory).',
    ),
    EarthingSystemInfo(
      code: 'IT',
      titleAr: 'نظام IT (نقطة تعادل المصدر معزولة أو مؤرضة عبر معاوقة عالية)',
      titleEn: 'IT System (Isolated or High-Impedance Earthed Source)',
      descriptionAr:
          'لا تفصل التغذية عند العطل الأرضي الأول بل يعطي جهاز مراقبة العزل (IMD) إنذاراً فقط.',
      descriptionEn:
          'First earth fault does not trip supply; Insulation Monitoring Device (IMD) triggers an alarm.',
      usageAr: 'غرف العمليات الجراحية، العناية المركزة، والمصانع الكيميائية الحرجة.',
      usageEn:
          'Hospital operating theaters, ICUs, and critical continuous process plants.',
    ),
  ];
}

class EarthingCalcInput {
  final double soilResistivityOhmM;
  final double rodLengthM;
  final double rodDiameterMm;
  final int rodsCount;

  /// المسافة بين القضبان بالمتر (مطلوبة عندما يكون عدد القضبان > 1 ولم يُمرر معامل تداخل صريح)
  final double? rodSpacingM;

  /// معامل التداخل الصريح (اختياري؛ إذا لم يُمرر يُحسب صراحةً من المسافة بين القضبان)
  final double? interferenceFactorOverride;

  final double phaseConductorMm2;
  final double earthFaultCurrentKa;
  final double clearingTimeSec;

  /// معامل k الحراري لموصل PE حسب نوع العزل والموصل (IEC 60364-5-54 Table 54.2 / 54.3)
  final double peKFactor;

  /// وصف اختياري لنوع عزل PE للعرض في خطوات الحساب
  final String? peInsulationLabel;

  /// حد مقاومة التأريض المسموح به (Ω)
  final double maxAllowedResistanceOhm;

  /// وزن الجسم المرجعي لمعادلات IEEE Std 80 (50 كجم أو 70 كجم)
  final EarthingBodyWeight bodyWeight;

  /// مقاومة الطبقة السطحية ρs (Ω·m) — اختيارية؛ إذا كانت فارغة تُستخدم مقاومة التربة الأصلية ρ مع Cs=1.0
  final double? surfaceLayerResistivityOhmM;

  const EarthingCalcInput({
    required this.soilResistivityOhmM,
    required this.rodLengthM,
    required this.rodDiameterMm,
    required this.rodsCount,
    this.rodSpacingM,
    this.interferenceFactorOverride,
    required this.phaseConductorMm2,
    required this.earthFaultCurrentKa,
    required this.clearingTimeSec,
    required this.peKFactor,
    this.peInsulationLabel,
    required this.maxAllowedResistanceOhm,
    required this.bodyWeight,
    this.surfaceLayerResistivityOhmM,
  });
}

class EarthingCalcOutput {
  final double singleRodResistanceOhm;
  final double totalEarthResistanceOhm;
  final double interferenceFactor;
  final double? rodSpacingM;
  final double minPeAdiabaticMm2;
  final double peTableRawMm2;
  final double recommendedPeTableMm2;
  final String peGoverningMethodAr;
  final String peGoverningMethodEn;
  final double maxPermissibleTouchVoltageV;
  final double maxPermissibleStepVoltageV;

  /// جهد ارتفاع الأرض الفعلي GPR = I_fault × R_total (V)
  final double groundPotentialRiseV;

  final bool isResistanceCompliant;
  final bool isGprWithinTouchLimit;
  final bool isGprWithinStepLimit;
  final bool isOverallSafe;
  final double surfaceResistivityUsedOhmM;
  final int bodyWeightKg;
  final CalculationResult report;

  const EarthingCalcOutput({
    required this.singleRodResistanceOhm,
    required this.totalEarthResistanceOhm,
    required this.interferenceFactor,
    required this.rodSpacingM,
    required this.minPeAdiabaticMm2,
    required this.peTableRawMm2,
    required this.recommendedPeTableMm2,
    required this.peGoverningMethodAr,
    required this.peGoverningMethodEn,
    required this.maxPermissibleTouchVoltageV,
    required this.maxPermissibleStepVoltageV,
    required this.groundPotentialRiseV,
    required this.isResistanceCompliant,
    required this.isGprWithinTouchLimit,
    required this.isGprWithinStepLimit,
    required this.isOverallSafe,
    required this.surfaceResistivityUsedOhmM,
    required this.bodyWeightKg,
    required this.report,
  });

  factory EarthingCalcOutput.invalid(String errorAr, String errorEn) {
    return EarthingCalcOutput(
      singleRodResistanceOhm: 0,
      totalEarthResistanceOhm: 0,
      interferenceFactor: 0,
      rodSpacingM: null,
      minPeAdiabaticMm2: 0,
      peTableRawMm2: 0,
      recommendedPeTableMm2: 0,
      peGoverningMethodAr: '',
      peGoverningMethodEn: '',
      maxPermissibleTouchVoltageV: 0,
      maxPermissibleStepVoltageV: 0,
      groundPotentialRiseV: 0,
      isResistanceCompliant: false,
      isGprWithinTouchLimit: false,
      isGprWithinStepLimit: false,
      isOverallSafe: false,
      surfaceResistivityUsedOhmM: 0,
      bodyWeightKg: 0,
      report: CalculationResult.error(errorAr, errorEn),
    );
  }
}

class EarthingCalcEngine {
  /// المقاطع القياسية للموصلات وفق IEC 60228 (mm²)
  static const List<double> standardSizes = [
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
    400.0,
    500.0,
    630.0,
  ];

  static double roundTo(double value, int decimals) {
    final factor = math.pow(10, decimals).toDouble();
    return (value * factor).round() / factor;
  }

  /// معامل المجموع التوافقي λ_n لصف مستقيم من n قضيب بمسافات متساوية (Dwight / BS 7430)
  /// λ_n = (2 / n) × Σ_{k=1}^{n-1} ((n - k) / k)
  /// مثال: n=1 → 0 , n=2 → 1.0 , n=3 → 1.667 , n=4 → 2.167
  static double linearArrayLambda(int n) {
    if (n <= 1) return 0.0;
    var sum = 0.0;
    for (var k = 1; k < n; k++) {
      sum += (n - k) / k;
    }
    return (2.0 / n) * sum;
  }

  static EarthingCalcOutput calculate(
    EarthingCalcInput input, {
    String standardCode = 'IEC 60364-5-54 / IEEE Std 80 / BS 7430',
  }) {
    // 1. التحقق الصارم من المدخلات بدون افتراضات أو تعديل صامت للقيم
    if (input.soilResistivityOhmM <= 0) {
      return EarthingCalcOutput.invalid(
        'يجب أن تكون المقاومة النوعية للتربة (ρ) أكبر من الصفر.',
        'Soil resistivity (ρ) must be greater than zero.',
      );
    }
    if (input.rodLengthM <= 0) {
      return EarthingCalcOutput.invalid(
        'يجب أن يكون طول القضيب (L) أكبر من الصفر.',
        'Rod length (L) must be greater than zero.',
      );
    }
    if (input.rodDiameterMm <= 0) {
      return EarthingCalcOutput.invalid(
        'يجب أن يكون قطر القضيب (d) أكبر من الصفر.',
        'Rod diameter (d) must be greater than zero.',
      );
    }

    final dMeters = input.rodDiameterMm / 1000.0;
    final l = input.rodLengthM;
    final dwightRatio = (8.0 * l) / dMeters;
    if (dwightRatio <= math.e) {
      return EarthingCalcOutput.invalid(
        'نسبة طول القضيب إلى قطره غير منطقية لمعادلة دوايت (يجب أن يكون 8L/d > e).',
        'Rod length-to-diameter ratio is invalid for Dwight formula (requires 8L/d > e).',
      );
    }

    if (input.rodsCount < 1) {
      return EarthingCalcOutput.invalid(
        'يجب أن يكون عدد القضبان 1 على الأقل.',
        'Number of rods must be at least 1.',
      );
    }
    if (input.interferenceFactorOverride != null &&
        input.interferenceFactorOverride! < 1.0) {
      return EarthingCalcOutput.invalid(
        'معامل التداخل بين القضبان يجب أن يكون أكبر من أو يساوي 1.0.',
        'Rod interference factor must be greater than or equal to 1.0.',
      );
    }
    if (input.rodsCount > 1 &&
        input.interferenceFactorOverride == null &&
        (input.rodSpacingM == null || input.rodSpacingM! <= 0)) {
      return EarthingCalcOutput.invalid(
        'عند استخدام أكثر من قضيب، يجب إدخال المسافة بين القضبان (s) أو معامل التداخل الصريح.',
        'When using multiple rods, provide rod spacing (s) > 0 or an explicit interference factor.',
      );
    }
    if (input.phaseConductorMm2 <= 0) {
      return EarthingCalcOutput.invalid(
        'يجب أن يكون مقطع موصل الطور (mm²) أكبر من الصفر.',
        'Phase conductor cross-section (mm²) must be greater than zero.',
      );
    }
    if (input.earthFaultCurrentKa <= 0) {
      return EarthingCalcOutput.invalid(
        'يجب أن يكون تيار العطل الأرضي (kA) أكبر من الصفر.',
        'Earth fault current (kA) must be greater than zero.',
      );
    }
    if (input.clearingTimeSec <= 0) {
      return EarthingCalcOutput.invalid(
        'يجب أن يكون زمن فصل الحماية (t) أكبر من الصفر.',
        'Fault clearing time (t) must be greater than zero.',
      );
    }
    if (input.peKFactor <= 0) {
      return EarthingCalcOutput.invalid(
        'يجب أن يكون معامل k لموصل الحماية PE أكبر من الصفر.',
        'PE conductor k-factor must be greater than zero.',
      );
    }
    if (input.maxAllowedResistanceOhm <= 0) {
      return EarthingCalcOutput.invalid(
        'يجب أن يكون حد المقاومة المسموح به أكبر من الصفر.',
        'Maximum allowed earth resistance must be greater than zero.',
      );
    }
    if (input.surfaceLayerResistivityOhmM != null &&
        input.surfaceLayerResistivityOhmM! <= 0) {
      return EarthingCalcOutput.invalid(
        'يجب أن تكون مقاومة الطبقة السطحية (ρs) أكبر من الصفر.',
        'Surface layer resistivity (ρs) must be greater than zero.',
      );
    }

    final rho = input.soilResistivityOhmM;
    final n = input.rodsCount;
    final t = input.clearingTimeSec;
    final iFaultA = input.earthFaultCurrentKa * 1000.0;
    final kFactor = input.peKFactor;

    final warningsAr = <String>[];
    final warningsEn = <String>[];
    final structuredWarnings = <EngineWarning>[];
    final assumptions = <Assumption>[];

    // 2. مقاومة القضيب الواحد — معادلة دوايت (Dwight Formula)
    // R1 = (ρ / (2πL)) × (ln(8L / d) − 1)
    final r1 = (rho / (2.0 * math.pi * l)) * (math.log(dwightRatio) - 1.0);

    // 3. مقاومة النظام ومعامل التداخل الصريح
    double interferenceFactor;
    String interferenceMethodFormula;
    String interferenceSubstitution;

    if (n == 1) {
      interferenceFactor = 1.0;
      interferenceMethodFormula = 'R_total = R1 (Single Rod, F = 1.0)';
      interferenceSubstitution = '${r1.toStringAsFixed(2)} × 1.00';
    } else if (input.interferenceFactorOverride != null) {
      interferenceFactor = input.interferenceFactorOverride!;
      interferenceMethodFormula = 'R_total = (R1 / n) × F_explicit';
      interferenceSubstitution =
          '(${r1.toStringAsFixed(2)} / $n) × ${interferenceFactor.toStringAsFixed(3)}';
      assumptions.add(
        Assumption(
          parameter: 'Interference Factor / معامل التداخل',
          assumedValue: 'F = ${interferenceFactor.toStringAsFixed(3)} (مدخل صريح / Explicit)',
          reasonAr: 'تم استخدام معامل التداخل الصريح المدخل من المستخدم مباشرة.',
          reasonEn: 'User-specified explicit interference factor applied directly.',
        ),
      );
    } else {
      // معادلة التداخل المتبادل لقضبان متوازية في صف مستقيم (Dwight / BS 7430):
      // F = 1 + (ρ / (2π · R1 · s)) · λ_n
      // TODO(BS 7430 / IEEE Std 80): للتشكيلات الشبكية (Grid / Ring / Square) أو عند s < L يُنصح بمراجعة جداول BS 7430 أو نمذجة IEEE Std 80.
      final s = input.rodSpacingM!;
      final alpha = rho / (2.0 * math.pi * r1 * s);
      final lambdaN = linearArrayLambda(n);
      interferenceFactor = 1.0 + alpha * lambdaN;
      interferenceMethodFormula =
          'F = 1 + (ρ / (2π·R1·s)) × λ_n ,  R_total = (R1 / n) × F';
      interferenceSubstitution =
          'F = 1 + (${alpha.toStringAsFixed(4)} × ${lambdaN.toStringAsFixed(3)}) = ${interferenceFactor.toStringAsFixed(3)}  →  (${r1.toStringAsFixed(2)} / $n) × ${interferenceFactor.toStringAsFixed(3)}';

      assumptions.add(
        Assumption(
          parameter: 'Rod Array Layout / ترتيب القضبان',
          assumedValue:
              'صف مستقيم (s = ${s.toStringAsFixed(2)} m, F = ${interferenceFactor.toStringAsFixed(3)})',
          reasonAr:
              'تم حساب معامل التداخل صراحةً من المسافة بين القضبان لصف مستقيم وفق Dwight / BS 7430.',
          reasonEn:
              'Interference factor computed explicitly from spacing for a linear array per Dwight / BS 7430.',
        ),
      );

      if (s < l) {
        final ar =
            'تنبيه: المسافة بين القضبان (${s.toStringAsFixed(2)} م) أقل من طول القضيب (${l.toStringAsFixed(2)} م)؛ يُوصى بأن تكون s ≥ L (ويُفضل 2L) لتقليل التداخل وفق IEEE 142 / BS 7430.';
        final en =
            'Warning: Rod spacing (${s.toStringAsFixed(2)} m) is less than rod length (${l.toStringAsFixed(2)} m); s ≥ L (preferably 2L) is recommended per IEEE 142 / BS 7430.';
        warningsAr.add(ar);
        warningsEn.add(en);
        structuredWarnings.add(
          EngineWarning(
            code: 'EARTHING_CLOSE_SPACING',
            messageAr: ar,
            messageEn: en,
          ),
        );
      }
    }

    final rTotal = (r1 / n) * interferenceFactor;

    // 4. حساب مقطع موصل الحماية PE
    // (أ) المعادلة الأديباتية الحرارية: S = I · √t / k (IEC 60364-5-54 Clause 543.1.2)
    final sAdiabatic = (iFaultA * math.sqrt(t)) / kFactor;

    // (ب) جدول IEC 60364-5-54 (Table 54.2):
    // S_phase <= 16 → S_phase | 16 < S_phase <= 35 → 16 | S_phase > 35 → S_phase / 2
    final double sTableRaw;
    if (input.phaseConductorMm2 <= 16.0) {
      sTableRaw = input.phaseConductorMm2;
    } else if (input.phaseConductorMm2 <= 35.0) {
      sTableRaw = 16.0;
    } else {
      sTableRaw = input.phaseConductorMm2 / 2.0;
    }

    // (ج) الأكبر بين الطريقتين ثم أقرب مقطع قياسي (بعد تقريب رياضي لخانة عشرية واحدة لتفادي قفزات خطأ التقريب مثل 25.019 → 25.0)
    final governingRaw = math.max(sAdiabatic, sTableRaw);
    final targetPeForLookup = roundTo(governingRaw, 1);
    final isAdiabaticGoverning = sAdiabatic >= sTableRaw;

    double finalPeMm2 = standardSizes.last;
    var exceedsMaxStandardSize = true;
    for (final s in standardSizes) {
      if (s >= targetPeForLookup) {
        finalPeMm2 = s;
        exceedsMaxStandardSize = false;
        break;
      }
    }

    if (exceedsMaxStandardSize) {
      final ar =
          'تحذير حرج: مقطع PE المطلوب (${governingRaw.toStringAsFixed(1)} mm²) يتجاوز أكبر مقطع قياسي منفرد (${standardSizes.last.toStringAsFixed(0)} mm²)؛ يلزم استخدام موصلات متوازية.';
      final en =
          'Critical Warning: Required PE size (${governingRaw.toStringAsFixed(1)} mm²) exceeds largest standard single conductor (${standardSizes.last.toStringAsFixed(0)} mm²); parallel conductors required.';
      warningsAr.add(ar);
      warningsEn.add(en);
      structuredWarnings.add(
        EngineWarning(
          code: 'PE_EXCEEDS_MAX_STANDARD_SIZE',
          messageAr: ar,
          messageEn: en,
          isCritical: true,
        ),
      );
    }

    final peGoverningAr = isAdiabaticGoverning
        ? 'المعادلة الحرارية (Adiabatic)'
        : 'جدول IEC 60364-5-54';
    final peGoverningEn = isAdiabaticGoverning
        ? 'Adiabatic Thermal Equation'
        : 'IEC 60364-5-54 Table 54.2';

    assumptions.add(
      Assumption(
        parameter: 'PE Thermal Factor / معامل k وزمن الفصل',
        assumedValue:
            'k = ${kFactor.toStringAsFixed(0)}, t = ${t.toStringAsFixed(3)} s${input.peInsulationLabel != null ? " (${input.peInsulationLabel})" : ""}',
        reasonAr: 'القيم المدخلة لحساب المقطع الحراري لموصل الحماية وفق IEC 60364-5-54.',
        reasonEn: 'Entered k-factor and clearing time for PE adiabatic sizing per IEC 60364-5-54.',
      ),
    );

    // 5. حدود جهد اللمس والخطوة المسموحة (IEEE Std 80 Clause 8.3 & 8.4)
    // TODO(IEEE Std 80 Clause 7.4): في حال وجود طبقة حصى/سطح بسمك محدد hs يجب حساب معامل التخفيض Cs بدلاً من Cs = 1.0.
    final rhoS = input.surfaceLayerResistivityOhmM ?? rho;
    const csFactor = 1.0;
    final kb = input.bodyWeight.dalzielConstant;
    final sqrtT = math.sqrt(t);

    final vTouchMax = (1000.0 + 1.5 * csFactor * rhoS) * (kb / sqrtT);
    final vStepMax = (1000.0 + 6.0 * csFactor * rhoS) * (kb / sqrtT);

    assumptions.add(
      Assumption(
        parameter: 'IEEE Std 80 Safety Limits / افتراضات حدود اللمس والخطوة',
        assumedValue:
            'وزن الجسم ${input.bodyWeight.weightKg} kg (kb=$kb)، t=${t.toStringAsFixed(3)} s، ρs=${rhoS.toStringAsFixed(1)} Ω·m، Cs=1.0',
        reasonAr: input.surfaceLayerResistivityOhmM == null
            ? 'تم اعتبار مقاومة الطبقة السطحية مساوية لمقاومة التربة الأصلية (ρs = ρ، بدون طبقة حصى مع Cs = 1.0).'
            : 'تم استخدام مقاومة الطبقة السطحية المدخلة ρs مع Cs = 1.0 (راجع IEEE Std 80 لتصحيح سمك الطبقة hs).',
        reasonEn: input.surfaceLayerResistivityOhmM == null
            ? 'Surface resistivity taken equal to native soil (ρs = ρ, no crushed-rock layer, Cs = 1.0).'
            : 'Entered surface resistivity ρs used with Cs = 1.0 (refer to IEEE Std 80 Clause 7.4 for thin layer Cs).',
      ),
    );

    if (t < 0.03 || t > 3.0) {
      final ar =
          'تنبيه: زمن الفصل (${t.toStringAsFixed(3)} s) خارج النطاق القياسي لمعادلة دالزيل في IEEE Std 80 (0.03 s إلى 3.0 s).';
      final en =
          'Warning: Clearing time (${t.toStringAsFixed(3)} s) is outside IEEE Std 80 Dalziel validity range (0.03 s to 3.0 s).';
      warningsAr.add(ar);
      warningsEn.add(en);
      structuredWarnings.add(
        EngineWarning(
          code: 'IEEE80_TIME_OUT_OF_RANGE',
          messageAr: ar,
          messageEn: en,
        ),
      );
    }

    // 6. حساب جهد ارتفاع الأرض الفعلي GPR = I · Re ومقارنته بالحدود المسموحة
    // TODO(IEEE Std 80 Clause 15): في المحطات الفرعية يمكن تطبيق معامل تقسيم التيار (Sf < 1.0)؛ هنا Sf = 1.0 كحالة أمان قصوى.
    final gprV = iFaultA * rTotal;
    final isGprWithinTouch = gprV <= vTouchMax;
    final isGprWithinStep = gprV <= vStepMax;
    final isCompliant = rTotal <= input.maxAllowedResistanceOhm;
    final isOverallSafe = isCompliant && isGprWithinTouch;

    assumptions.add(
      const Assumption(
        parameter: 'GPR Split Factor / معامل تقسيم تيار العطل',
        assumedValue: 'Sf = 1.0 (أسوأ حالة / Worst-case)',
        reasonAr:
            'تم حساب جهد ارتفاع الأرض GPR = I_fault × Re بكامل تيار العطل كحالة تصميم محافظة وفق IEEE Std 80.',
        reasonEn:
            'GPR = I_fault × Re evaluated with full fault current (Sf = 1.0) as conservative IEEE Std 80 screening.',
      ),
    );

    if (!isCompliant) {
      final ar =
          'مقاومة التأريض الكلية (${roundTo(rTotal, 2).toStringAsFixed(2)} Ω) تتجاوز الحد المسموح (${input.maxAllowedResistanceOhm.toStringAsFixed(2)} Ω)؛ يلزم زيادة عدد القضبان أو طولها أو تحسين التربة.';
      final en =
          'Total earth resistance (${roundTo(rTotal, 2).toStringAsFixed(2)} Ω) exceeds limit (${input.maxAllowedResistanceOhm.toStringAsFixed(2)} Ω); add rods, increase length, or treat soil.';
      warningsAr.add(ar);
      warningsEn.add(en);
      structuredWarnings.add(
        EngineWarning(
          code: 'EARTHING_RESISTANCE_EXCEEDED',
          messageAr: ar,
          messageEn: en,
          isCritical: true,
        ),
      );
    }

    if (!isGprWithinTouch) {
      final ar =
          'تحذير أمان حرج: جهد ارتفاع الأرض الفعلي GPR (${roundTo(gprV, 1).toStringAsFixed(1)} V) يتجاوز الحد المسموح لجهد اللمس (${roundTo(vTouchMax, 1).toStringAsFixed(1)} V) وفق IEEE 80؛ يلزم خفض المقاومة Re أو زمن الفصل t أو إجراء تحليل جهد شبكة تفصيلي (Mesh Voltage) وإضافة طبقة سطحية عالية المقاومة.';
      final en =
          'Critical Safety Warning: Ground Potential Rise GPR (${roundTo(gprV, 1).toStringAsFixed(1)} V) exceeds IEEE 80 permissible touch voltage (${roundTo(vTouchMax, 1).toStringAsFixed(1)} V); reduce Re or clearing time t, add high-resistivity surface layer, or perform full IEEE 80 mesh voltage analysis.';
      warningsAr.add(ar);
      warningsEn.add(en);
      structuredWarnings.add(
        EngineWarning(
          code: 'GPR_EXCEEDS_TOUCH_LIMIT',
          messageAr: ar,
          messageEn: en,
          isCritical: true,
        ),
      );
    }

    if (!isGprWithinStep) {
      final ar =
          'تحذير أمان: جهد ارتفاع الأرض GPR (${roundTo(gprV, 1).toStringAsFixed(1)} V) يتجاوز أيضاً الحد المسموح لجهد الخطوة (${roundTo(vStepMax, 1).toStringAsFixed(1)} V).';
      final en =
          'Safety Warning: GPR (${roundTo(gprV, 1).toStringAsFixed(1)} V) also exceeds IEEE 80 permissible step voltage (${roundTo(vStepMax, 1).toStringAsFixed(1)} V).';
      warningsAr.add(ar);
      warningsEn.add(en);
      structuredWarnings.add(
        EngineWarning(
          code: 'GPR_EXCEEDS_STEP_LIMIT',
          messageAr: ar,
          messageEn: en,
          isCritical: true,
        ),
      );
    }

    // 7. بناء خطوات الحساب والمؤشرات الموثقة
    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'مقاومة القضيب الواحد (معادلة دوايت)',
        titleEn: 'Single Rod Resistance (Dwight Formula)',
        formulaUsed: 'R1 = (ρ / (2πL)) × (ln(8L / d) − 1)',
        substitution:
            '(${rho.toStringAsFixed(1)} / (2π × ${l.toStringAsFixed(2)})) × (ln(${dwightRatio.toStringAsFixed(1)}) − 1)',
        resultWithUnit: '${roundTo(r1, 2).toStringAsFixed(2)} Ω',
      ),
      CalculationStep(
        titleAr: 'المقاومة الكلية لنظام التأريض ($n قضيب)',
        titleEn: 'Total Earthing System Resistance ($n Rods)',
        formulaUsed: interferenceMethodFormula,
        substitution: interferenceSubstitution,
        resultWithUnit: '${roundTo(rTotal, 2).toStringAsFixed(2)} Ω',
      ),
      CalculationStep(
        titleAr: 'مقطع PE بالمعادلة الحرارية (Adiabatic)',
        titleEn: 'PE Thermal Sizing (Adiabatic)',
        formulaUsed: 'S_adiabatic = (I × √t) / k',
        substitution:
            '(${iFaultA.toStringAsFixed(0)} × √${t.toStringAsFixed(3)}) / ${kFactor.toStringAsFixed(0)}',
        resultWithUnit: '${roundTo(sAdiabatic, 2).toStringAsFixed(2)} mm²',
      ),
      CalculationStep(
        titleAr: 'مقطع PE النهائي (الأكبر مع جدول IEC 60364-5-54)',
        titleEn: 'Final PE Cross-Section (Max with IEC 60364-5-54)',
        formulaUsed: 'S_PE = StandardSize(max(S_adiabatic, S_IEC_table))',
        substitution:
            'max(${roundTo(sAdiabatic, 2).toStringAsFixed(2)}, ${sTableRaw.toStringAsFixed(1)}) → ${finalPeMm2.toStringAsFixed(0)} mm²',
        resultWithUnit: '${finalPeMm2.toStringAsFixed(0)} mm²',
      ),
      CalculationStep(
        titleAr: 'حدود جهد اللمس والخطوة المسموحة (IEEE Std 80)',
        titleEn: 'Permissible Touch & Step Voltage Limits (IEEE Std 80)',
        formulaUsed:
            'E_touch,max = (1000 + 1.5·Cs·ρs)·(kb/√t) | E_step,max = (1000 + 6·Cs·ρs)·(kb/√t)',
        substitution:
            'kb=$kb (${input.bodyWeight.weightKg}kg), ρs=${rhoS.toStringAsFixed(1)} Ω·m, t=${t.toStringAsFixed(3)} s',
        resultWithUnit:
            'Touch ≤ ${roundTo(vTouchMax, 1).toStringAsFixed(1)} V | Step ≤ ${roundTo(vStepMax, 1).toStringAsFixed(1)} V',
      ),
      CalculationStep(
        titleAr: 'جهد ارتفاع الأرض الفعلي ومقارنته بالحد المسموح (GPR)',
        titleEn: 'Ground Potential Rise (GPR) Verification',
        formulaUsed: 'GPR = I_fault × Re',
        substitution:
            '${iFaultA.toStringAsFixed(0)} A × ${roundTo(rTotal, 2).toStringAsFixed(2)} Ω',
        resultWithUnit:
            '${roundTo(gprV, 1).toStringAsFixed(1)} V (${isGprWithinTouch ? "≤ E_touch" : "> E_touch!"})',
      ),
    ];

    final metrics = <OutputMetric>[
      OutputMetric(
        symbol: 'R1',
        labelAr: 'مقاومة القضيب الواحد',
        labelEn: 'Single Rod Resistance',
        value: roundTo(r1, 2),
        unit: 'Ω',
      ),
      OutputMetric(
        symbol: 'Re',
        labelAr: 'مقاومة التأريض الكلية',
        labelEn: 'Total Earth Resistance',
        value: roundTo(rTotal, 2),
        unit: 'Ω',
      ),
      OutputMetric(
        symbol: 'F_int',
        labelAr: 'معامل التداخل بين القضبان',
        labelEn: 'Rod Interference Factor',
        value: roundTo(interferenceFactor, 3),
        unit: '×',
      ),
      OutputMetric(
        symbol: 'S_PE',
        labelAr: 'مقطع موصل الحماية PE',
        labelEn: 'Recommended PE Size',
        value: finalPeMm2,
        unit: 'mm²',
      ),
      OutputMetric(
        symbol: 'S_ad',
        labelAr: 'المقطع الحراري الأدنى لـ PE',
        labelEn: 'Min Adiabatic PE Size',
        value: roundTo(sAdiabatic, 2),
        unit: 'mm²',
      ),
      OutputMetric(
        symbol: 'E_touch_max',
        labelAr: 'حد جهد اللمس المسموح (IEEE 80)',
        labelEn: 'Permissible Touch Voltage (IEEE 80)',
        value: roundTo(vTouchMax, 1),
        unit: 'V',
      ),
      OutputMetric(
        symbol: 'E_step_max',
        labelAr: 'حد جهد الخطوة المسموح (IEEE 80)',
        labelEn: 'Permissible Step Voltage (IEEE 80)',
        value: roundTo(vStepMax, 1),
        unit: 'V',
      ),
      OutputMetric(
        symbol: 'GPR',
        labelAr: 'جهد ارتفاع الأرض الفعلي (GPR)',
        labelEn: 'Actual Ground Potential Rise (GPR)',
        value: roundTo(gprV, 1),
        unit: 'V',
      ),
    ];

    return EarthingCalcOutput(
      singleRodResistanceOhm: r1,
      totalEarthResistanceOhm: rTotal,
      interferenceFactor: interferenceFactor,
      rodSpacingM: input.rodSpacingM,
      minPeAdiabaticMm2: sAdiabatic,
      peTableRawMm2: sTableRaw,
      recommendedPeTableMm2: finalPeMm2,
      peGoverningMethodAr: peGoverningAr,
      peGoverningMethodEn: peGoverningEn,
      maxPermissibleTouchVoltageV: vTouchMax,
      maxPermissibleStepVoltageV: vStepMax,
      groundPotentialRiseV: gprV,
      isResistanceCompliant: isCompliant,
      isGprWithinTouchLimit: isGprWithinTouch,
      isGprWithinStepLimit: isGprWithinStep,
      isOverallSafe: isOverallSafe,
      surfaceResistivityUsedOhmM: rhoS,
      bodyWeightKg: input.bodyWeight.weightKg,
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
          code: 'IEC 60364-5-54 / IEEE Std 80',
          edition: '2013',
          clause: 'Table 54.2-54.3 & Clause 8',
        ),
        confidenceLevel: ConfidenceLevel.deterministic,
      ),
    );
  }
}
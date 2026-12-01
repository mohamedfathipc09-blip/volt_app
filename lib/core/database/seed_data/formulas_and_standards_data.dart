class FormulaSymbol {
  final String symbol;
  final String meaningAr;
  final String meaningEn;
  final String unit;

  const FormulaSymbol({
    required this.symbol,
    required this.meaningAr,
    required this.meaningEn,
    required this.unit,
  });
}

class ElectricalFormulaItem {
  final String id;
  final String categoryId;
  final String categoryAr;
  final String categoryEn;
  final String titleAr;
  final String titleEn;
  final String equation;
  final List<FormulaSymbol> symbols;
  final String exampleProblemAr;
  final String exampleProblemEn;
  final List<String> solutionStepsAr;
  final List<String> solutionStepsEn;
  final String? diagramAscii;
  final String standardRef;

  const ElectricalFormulaItem({
    required this.id,
    required this.categoryId,
    required this.categoryAr,
    required this.categoryEn,
    required this.titleAr,
    required this.titleEn,
    required this.equation,
    required this.symbols,
    required this.exampleProblemAr,
    required this.exampleProblemEn,
    required this.solutionStepsAr,
    required this.solutionStepsEn,
    this.diagramAscii,
    required this.standardRef,
  });
}

class StandardReferenceEntry {
  final String organization; // IEC, NEC, BS, IEEE, NFPA
  final String codeAndEdition;
  final String titleAr;
  final String titleEn;
  final String scopeAr;
  final String scopeEn;
  final String usedInModulesAr;
  final String usedInModulesEn;

  const StandardReferenceEntry({
    required this.organization,
    required this.codeAndEdition,
    required this.titleAr,
    required this.titleEn,
    required this.scopeAr,
    required this.scopeEn,
    required this.usedInModulesAr,
    required this.usedInModulesEn,
  });
}

class FormulasAndStandardsData {
  FormulasAndStandardsData._();

  static const categories = [
    {'id': 'ALL', 'ar': 'الكل (13 فئة)', 'en': 'All (13 Categories)'},
    {'id': 'BASIC_OHM', 'ar': '1. القوانين الأساسية وقانون أوم', 'en': '1. Basic & Ohm Laws'},
    {'id': 'POWER_ENERGY', 'ar': '2. القدرة والطاقة الكهربائية', 'en': '2. Power & Energy'},
    {'id': 'AC_DC', 'ar': '3. دوائر التيار المستمر والمتردد', 'en': '3. AC & DC Circuits'},
    {'id': 'THREE_PHASE', 'ar': '4. قوانين الثلاثة فاز (Y / Δ)', 'en': '4. Three-Phase Systems'},
    {'id': 'TRANSFORMERS', 'ar': '5. قوانين المحولات الكهربائية', 'en': '5. Transformers'},
    {'id': 'MOTORS', 'ar': '6. قوانين المحركات الكهربائية', 'en': '6. Electrical Motors'},
    {'id': 'CABLES', 'ar': '7. قوانين الكابلات وسعة التحميل', 'en': '7. Cable Sizing & Ampacity'},
    {'id': 'VOLTAGE_DROP', 'ar': '8. قوانين هبوط الجهد', 'en': '8. Voltage Drop'},
    {'id': 'POWER_FACTOR', 'ar': '9. قوانين معامل القدرة والمكثفات', 'en': '9. Power Factor Correction'},
    {'id': 'RLC_REACTANCE', 'ar': '10. المكثفات والملفات والرنين', 'en': '10. Capacitors & Inductors'},
    {'id': 'SHORT_CIRCUIT', 'ar': '11. قوانين القصر الكهربائي', 'en': '11. Short-Circuit Calculations'},
    {'id': 'EARTHING', 'ar': '12. قوانين التأريض والحماية', 'en': '12. Earthing & Grounding'},
  ];

  static const List<ElectricalFormulaItem> formulas = [
    // 1. القوانين الأساسية وقانون أوم والمقاومة النوعية
    ElectricalFormulaItem(
      id: 'f_ohm_law',
      categoryId: 'BASIC_OHM',
      categoryAr: 'القوانين الأساسية وقانون أوم',
      categoryEn: 'Basic & Ohm Laws',
      titleAr: 'قانون أوم ومقاومة الموصلات (Ohm’s Law & Conductor Resistance)',
      titleEn: 'Ohm’s Law & Specific Resistance of Conductors',
      equation: 'V = I × R   |   R = (ρ × L) / A',
      symbols: [
        FormulaSymbol(symbol: 'V', meaningAr: 'فرق الجهد الكهربائي', meaningEn: 'Voltage', unit: 'Volt (V)'),
        FormulaSymbol(symbol: 'I', meaningAr: 'شدة التيار الكهربائي', meaningEn: 'Current', unit: 'Ampere (A)'),
        FormulaSymbol(symbol: 'R', meaningAr: 'المقاومة الكهربائية', meaningEn: 'Resistance', unit: 'Ohm (Ω)'),
        FormulaSymbol(symbol: 'ρ', meaningAr: 'المقاومية النوعية للمعدن (نحاس = 0.0172)', meaningEn: 'Resistivity (Cu = 0.0172)', unit: 'Ω·mm²/m'),
        FormulaSymbol(symbol: 'L', meaningAr: 'طول الموصل', meaningEn: 'Conductor Length', unit: 'Meter (m)'),
        FormulaSymbol(symbol: 'A', meaningAr: 'مساحة مقطع الموصل', meaningEn: 'Cross-Sectional Area', unit: 'mm²'),
      ],
      exampleProblemAr: 'سخان كهربائي مقاومته 23 Ω يعمل على جهد 230 V. احسب التيار المسحوب، واحسب مقاومة سلك نحاسي طوله 100 m ومقطعه 10 mm².',
      exampleProblemEn: 'A heater with R = 23 Ω operates at 230 V. Find the current I, and calculate the resistance of a 100 m copper wire of 10 mm².',
      solutionStepsAr: [
        '1. حساب تيار السخان من قانون أوم: I = V / R = 230 / 23 = 10 A.',
        '2. حساب مقاومة السلك النحاسي: R = (ρ × L) / A = (0.0172 × 100) / 10 = 0.172 Ω.',
      ],
      solutionStepsEn: [
        '1. Heater current: I = V / R = 230 / 23 = 10 A.',
        '2. Copper wire resistance: R = (0.0172 × 100) / 10 = 0.172 Ω.',
      ],
      diagramAscii: '''
   ┌───────[ R (Ω) ]───────┐
   │                       │
  (+) V (Volt)            (I) Ampere
   │                       │
   └───────────────────────┘
''',
      standardRef: 'IEC 60027-1 / IEC 60228',
    ),

    // 2. قوانين القدرة والطاقة
    ElectricalFormulaItem(
      id: 'f_power_triangle',
      categoryId: 'POWER_ENERGY',
      categoryAr: 'القدرة والطاقة الكهربائية',
      categoryEn: 'Power & Energy',
      titleAr: 'مثلث القدرة الكهربائية والطاقة المستهلكة (P, Q, S & Energy)',
      titleEn: 'Power Triangle (Active, Reactive, Apparent) & Energy',
      equation: 'S = √(P² + Q²)   |   P = S × cos(φ)   |   E = P × t',
      symbols: [
        FormulaSymbol(symbol: 'P', meaningAr: 'القدرة الفعالة (الحقيقية)', meaningEn: 'Active Power', unit: 'kW'),
        FormulaSymbol(symbol: 'Q', meaningAr: 'القدرة غير الفعالة', meaningEn: 'Reactive Power', unit: 'kVAR'),
        FormulaSymbol(symbol: 'S', meaningAr: 'القدرة الظاهرية الكلية', meaningEn: 'Apparent Power', unit: 'kVA'),
        FormulaSymbol(symbol: 'E', meaningAr: 'الطاقة الكهربائية المستهلكة', meaningEn: 'Electrical Energy', unit: 'kWh'),
        FormulaSymbol(symbol: 't', meaningAr: 'زمن التشغيل بالساعات', meaningEn: 'Operating Time', unit: 'Hours (h)'),
      ],
      exampleProblemAr: 'منشأة تستهلك قدرة فعالة 80 kW وقدرة غير فعالة 60 kVAR لمدة 10 ساعات يومياً. احسب القدرة الظاهرية، معامل القدرة، والاستهلاك اليومي.',
      exampleProblemEn: 'A plant consumes P = 80 kW and Q = 60 kVAR for 10 hours/day. Find Apparent Power (S), PF, and Daily Energy (E).',
      solutionStepsAr: [
        '1. القدرة الظاهرية: S = √(80² + 60²) = √(6400 + 3600) = √10000 = 100 kVA.',
        '2. معامل القدرة: PF = P / S = 80 / 100 = 0.80.',
        '3. الطاقة اليومية المستهلكة: E = P × t = 80 kW × 10 h = 800 kWh.',
      ],
      solutionStepsEn: [
        '1. Apparent Power: S = √(80² + 60²) = 100 kVA.',
        '2. Power Factor: PF = P / S = 80 / 100 = 0.80.',
        '3. Daily Energy: E = 80 kW × 10 h = 800 kWh.',
      ],
      diagramAscii: '''
          /|
         / |
  S(kVA)/  | Q (kVAR)
       / φ |
      /____|
      P (kW)
''',
      standardRef: 'IEEE Std 1459',
    ),

    // 3. قوانين دوائر AC و DC
    ElectricalFormulaItem(
      id: 'f_ac_dc_impedance',
      categoryId: 'AC_DC',
      categoryAr: 'دوائر التيار المستمر والمتردد',
      categoryEn: 'AC & DC Circuits',
      titleAr: 'المعاوقة الكلية والقيمة الفعالة للجهد المتردد (Impedance & RMS)',
      titleEn: 'AC Impedance (RLC Series) & RMS-Peak Conversion',
      equation: 'Z = √(R² + (XL - XC)²)   |   V_rms = V_peak / √2',
      symbols: [
        FormulaSymbol(symbol: 'Z', meaningAr: 'المعاوقة الكلية للدائرة', meaningEn: 'Total Impedance', unit: 'Ω'),
        FormulaSymbol(symbol: 'XL', meaningAr: 'المفاعلة الحثية للملف', meaningEn: 'Inductive Reactance', unit: 'Ω'),
        FormulaSymbol(symbol: 'XC', meaningAr: 'المفاعلة السعوية للمكثف', meaningEn: 'Capacitive Reactance', unit: 'Ω'),
        FormulaSymbol(symbol: 'V_rms', meaningAr: 'القيمة الفعالة للجهد', meaningEn: 'RMS Voltage', unit: 'V'),
        FormulaSymbol(symbol: 'V_peak', meaningAr: 'القيمة العظمى لموجة الجهد', meaningEn: 'Peak Voltage', unit: 'V'),
      ],
      exampleProblemAr: 'دائرة تيار متردد بها مقاومة R = 6 Ω ومفاعلة حثية XL = 12 Ω ومفاعلة سعوية XC = 4 Ω على جهد فعال 230 V. احسب المعاوقة Z والتيار I والقيمة العظمى للجهد.',
      exampleProblemEn: 'An AC circuit has R = 6 Ω, XL = 12 Ω, XC = 4 Ω connected to 230 V RMS. Find Z, I, and V_peak.',
      solutionStepsAr: [
        '1. صافي المفاعلة: X = XL - XC = 12 - 4 = 8 Ω.',
        '2. المعاوقة الكلية: Z = √(6² + 8²) = √(36 + 64) = 10 Ω.',
        '3. التيار المسحوب: I = V / Z = 230 / 10 = 23 A.',
        '4. القيمة العظمى للجهد: V_peak = 230 × √2 = 325.27 V.',
      ],
      solutionStepsEn: [
        '1. Net reactance: X = 12 - 4 = 8 Ω.',
        '2. Total Impedance: Z = √(6² + 8²) = 10 Ω.',
        '3. Current: I = 230 / 10 = 23 A.',
        '4. Peak Voltage: V_peak = 230 × 1.4142 = 325.27 V.',
      ],
      standardRef: 'IEC 60050',
    ),

    // 4. قوانين الثلاثة فاز
    ElectricalFormulaItem(
      id: 'f_three_phase_laws',
      categoryId: 'THREE_PHASE',
      categoryAr: 'قوانين الثلاثة فاز (Y / Δ)',
      categoryEn: 'Three-Phase Systems',
      titleAr: 'علاقات توصيل النجمة والدلتا وقدرة الثلاثة فاز (Star / Delta & 3Φ Power)',
      titleEn: 'Star (Y) vs Delta (Δ) Relations & 3-Phase Power',
      equation: 'P_3Φ = √3 × V_L × I_L × PF   |   Star: V_L = √3 × V_ph   |   Delta: I_L = √3 × I_ph',
      symbols: [
        FormulaSymbol(symbol: 'V_L', meaningAr: 'جهد الخط إلى الخط (Line Voltage)', meaningEn: 'Line-to-Line Voltage', unit: 'V'),
        FormulaSymbol(symbol: 'V_ph', meaningAr: 'جهد الفازة إلى التعادل (Phase Voltage)', meaningEn: 'Phase Voltage', unit: 'V'),
        FormulaSymbol(symbol: 'I_L', meaningAr: 'تيار الخط الرئيسي', meaningEn: 'Line Current', unit: 'A'),
        FormulaSymbol(symbol: 'I_ph', meaningAr: 'تيار الملف الداخلي للطور', meaningEn: 'Phase Winding Current', unit: 'A'),
      ],
      exampleProblemAr: 'حمل ثلاثي الطور متزن يعمل على جهد خط 400 V ويسحب تيار خط 50 A بمعامل قدرة 0.85. احسب القدرة الفعالة بالـ kW وجهد الطور في حالة توصيلة النجمة (Y).',
      exampleProblemEn: 'A balanced 3Φ load at 400 V draws 50 A at PF = 0.85. Calculate Active Power (kW) and Phase Voltage in Star connection.',
      solutionStepsAr: [
        '1. جهد الطور في توصيلة النجمة: V_ph = V_L / √3 = 400 / 1.732 = 230.9 V.',
        '2. القدرة الفعالة الكلية: P = (1.732 × 400 × 50 × 0.85) / 1000 = 29.44 kW.',
      ],
      solutionStepsEn: [
        '1. Star phase voltage: V_ph = 400 / 1.732 = 230.9 V.',
        '2. Total Active Power: P = (1.732 × 400 × 50 × 0.85) / 1000 = 29.44 kW.',
      ],
      standardRef: 'IEC 60038',
    ),

    // 5. قوانين المحولات
    ElectricalFormulaItem(
      id: 'f_transformers_laws',
      categoryId: 'TRANSFORMERS',
      categoryAr: 'قوانين المحولات الكهربائية',
      categoryEn: 'Transformers',
      titleAr: 'نسبة التحويل وتيار المحول وتيار القصر بالثانوي (Transformer Sizing & Isc)',
      titleEn: 'Turns Ratio, Full-Load Current & Short-Circuit Current',
      equation: 'V1 / V2 = N1 / N2 = I2 / I1   |   I_2 = (kVA × 1000) / (√3 × V_2)   |   I_sc = I_2 / (%Z / 100)',
      symbols: [
        FormulaSymbol(symbol: 'kVA', meaningAr: 'القدرة الظاهرية المقننة للمحول', meaningEn: 'Rated Apparent Power', unit: 'kVA'),
        FormulaSymbol(symbol: 'V1, V2', meaningAr: 'جهد الملف الابتدائي والثانوي', meaningEn: 'Primary & Secondary Voltage', unit: 'V'),
        FormulaSymbol(symbol: '%Z', meaningAr: 'النسبة المئوية لمعاوقة المحول', meaningEn: 'Percentage Impedance', unit: '%'),
        FormulaSymbol(symbol: 'I_sc', meaningAr: 'تيار القصر الثلاثي على أطراف الثانوي', meaningEn: 'Secondary Short-Circuit Current', unit: 'A / kA'),
      ],
      exampleProblemAr: 'محول توزيع قدرته 1000 kVA، جهده 11000 / 400 V، ومعاوقته Z% = 5%. احسب تيار الثانوي المقنن وتيار القصر على أطراف الثانوي.',
      exampleProblemEn: 'A 1000 kVA, 11000/400 V transformer has %Z = 5%. Find rated secondary current I2 and symmetrical short-circuit current Isc.',
      solutionStepsAr: [
        '1. تيار الثانوي المقنن: I2 = (1000 × 1000) / (1.732 × 400) = 1443.4 A.',
        '2. تيار القصر على الثانوي: I_sc = 1443.4 / (5 / 100) = 28,868 A = 28.87 kA.',
      ],
      solutionStepsEn: [
        '1. Rated secondary current: I2 = 1,000,000 / (1.732 × 400) = 1443.4 A.',
        '2. Symmetrical fault current: I_sc = 1443.4 / 0.05 = 28.87 kA.',
      ],
      standardRef: 'IEC 60076-1 / IEC 60909',
    ),

    // 6. قوانين المحركات
    ElectricalFormulaItem(
      id: 'f_motors_laws',
      categoryId: 'MOTORS',
      categoryAr: 'قوانين المحركات الكهربائية',
      categoryEn: 'Electrical Motors',
      titleAr: 'تيار المحرك، السرعة التزامنية، الانزلاق، والعزم الميكانيكي (Motor Laws)',
      titleEn: 'Motor FLC, Synchronous Speed, Slip & Shaft Torque',
      equation: 'I_FLC = (P_kW × 1000) / (√3 × V × η × PF)   |   Ns = (120 × f) / P   |   T = (9550 × P_kW) / Nr',
      symbols: [
        FormulaSymbol(symbol: 'P_kW', meaningAr: 'قدرة الخرج الميكانيكية على عمود المحرك', meaningEn: 'Mechanical Shaft Power', unit: 'kW'),
        FormulaSymbol(symbol: 'η', meaningAr: 'كفاءة المحرك (Efficiency)', meaningEn: 'Motor Efficiency', unit: 'Decimal'),
        FormulaSymbol(symbol: 'Ns, Nr', meaningAr: 'السرعة التزامنية وسرعة العضو الدوار', meaningEn: 'Synchronous & Rotor Speed', unit: 'RPM'),
        FormulaSymbol(symbol: 'P', meaningAr: 'عدد أقطاب المحرك (Poles)', meaningEn: 'Number of Poles', unit: 'Poles'),
        FormulaSymbol(symbol: 'T', meaningAr: 'العزم الميكانيكي المقنن', meaningEn: 'Rated Torque', unit: 'N·m'),
      ],
      exampleProblemAr: 'محرك حثي 3 فاز قدرته 30 kW، 4 أقطاب، يعمل على 400 V / 50 Hz، كفاءته 93%، ومعامل قدرته 0.86، وسرعته الفعلية 1470 RPM. احسب FLC والانزلاق والعزم.',
      exampleProblemEn: 'A 30 kW, 4-pole, 400V/50Hz motor has η = 93%, PF = 0.86, Nr = 1470 RPM. Calculate FLC, Slip %, and Torque.',
      solutionStepsAr: [
        '1. تيار الحمل الكامل: I_FLC = 30000 / (1.732 × 400 × 0.93 × 0.86) = 54.15 A.',
        '2. السرعة التزامنية: Ns = (120 × 50) / 4 = 1500 RPM.',
        '3. نسبة الانزلاق: s% = ((1500 - 1470) / 1500) × 100 = 2.0%.',
        '4. العزم المقنن: T = (9550 × 30) / 1470 = 194.9 N·m.',
      ],
      solutionStepsEn: [
        '1. Full Load Current: I_FLC = 30000 / (1.732 × 400 × 0.93 × 0.86) = 54.15 A.',
        '2. Synchronous Speed: Ns = (120 × 50) / 4 = 1500 RPM.',
        '3. Slip: s% = ((1500 - 1470) / 1500) × 100 = 2.0%.',
        '4. Shaft Torque: T = (9550 × 30) / 1470 = 194.9 N·m.',
      ],
      standardRef: 'IEC 60034-1',
    ),

    // 7. قوانين الكابلات وسعة التحميل
    ElectricalFormulaItem(
      id: 'f_cable_derating',
      categoryId: 'CABLES',
      categoryAr: 'قوانين الكابلات وسعة التحميل',
      categoryEn: 'Cable Sizing & Ampacity',
      titleAr: 'تصحيح سعة تحميل الكابل وقاعدة التنسيق مع القاطع (Cable Ampacity & Protection)',
      titleEn: 'Cable Derated Ampacity & Protection Coordination Rule',
      equation: 'I_z = I_z0 × C_a × C_g × C_i   |   I_b ≤ I_n ≤ I_z   |   I_z0_req ≥ I_n / (C_a × C_g × C_i)',
      symbols: [
        FormulaSymbol(symbol: 'I_b', meaningAr: 'تيار التصميم الفعلي للحمل', meaningEn: 'Design Load Current', unit: 'A'),
        FormulaSymbol(symbol: 'I_n', meaningAr: 'التيار المقنن للقاطع الكهربائي', meaningEn: 'Breaker Nominal Rating', unit: 'A'),
        FormulaSymbol(symbol: 'I_z', meaningAr: 'السعة الفعلية للكابل في ظروف الموقع', meaningEn: 'Derated Cable Ampacity', unit: 'A'),
        FormulaSymbol(symbol: 'I_z0', meaningAr: 'السعة الجدولية للكابل في الظروف القياسية', meaningEn: 'Tabulated Base Ampacity', unit: 'A'),
        FormulaSymbol(symbol: 'Ca, Cg, Ci', meaningAr: 'معاملات تصحيح الحرارة والتجميع وطريقة التركيب', meaningEn: 'Temp, Grouping & Installation Factors', unit: '-'),
      ],
      exampleProblemAr: 'دائرة تيارها التصميمي Ib = 72 A محمية بقاطع In = 80 A. الكابل ممدد في درجة حرارة 45°C (Ca = 0.87) مع دائرة أخرى مجاورة (Cg = 0.80). احسب أقل سعة جدولية مطلوبة للكابل Iz0.',
      exampleProblemEn: 'A circuit with Ib = 72 A is protected by an In = 80 A breaker at 45°C (Ca = 0.87) grouped with 2 circuits (Cg = 0.80). Find required base ampacity Iz0.',
      solutionStepsAr: [
        '1. معامل التصحيح الكلي: C_total = 0.87 × 0.80 = 0.696.',
        '2. السعة الجدولية المطلوبة لحماية الكابل: Iz0 ≥ In / C_total = 80 / 0.696 = 114.9 A.',
        '3. نختار من جدول كابلات النحاس XLPE المقطع القياسي الذي يحقق سعة جدولية ≥ 115 A (وهو 35 mm² بسعة جدولية 138 A).',
      ],
      solutionStepsEn: [
        '1. Total Derating Factor: C_total = 0.87 × 0.80 = 0.696.',
        '2. Required Tabulated Ampacity: Iz0 ≥ 80 / 0.696 = 114.9 A.',
        '3. Select standard Cu/XLPE cable with Iz0 ≥ 115 A (35 mm² with Iz0 = 138 A).',
      ],
      standardRef: 'IEC 60364-5-52 / IEC 60364-4-43',
    ),

    // 8. قوانين هبوط الجهد
    ElectricalFormulaItem(
      id: 'f_voltage_drop',
      categoryId: 'VOLTAGE_DROP',
      categoryAr: 'قوانين هبوط الجهد',
      categoryEn: 'Voltage Drop',
      titleAr: 'معادلة هبوط الجهد في الكابلات (Voltage Drop Formula 1Φ & 3Φ)',
      titleEn: 'Single-Phase & Three-Phase Cable Voltage Drop',
      equation: 'ΔV = [ k × L × I × (R·cosφ + X·sinφ) ] / 1000   |   ΔV% = (ΔV / V_nominal) × 100',
      symbols: [
        FormulaSymbol(symbol: 'k', meaningAr: 'معامل الدائرة (2 للأحادي والـ DC، و √3 للثلاثي الطور)', meaningEn: '2 for 1Φ/DC, √3 for 3Φ', unit: '-'),
        FormulaSymbol(symbol: 'L', meaningAr: 'طول مسار الكابل بالمتر', meaningEn: 'Route Length', unit: 'm'),
        FormulaSymbol(symbol: 'R, X', meaningAr: 'مقاومة ومفاعلة الكابل لكل كيلومتر', meaningEn: 'Resistance & Reactance per km', unit: 'Ω/km'),
      ],
      exampleProblemAr: 'كابل نحاس 3 فاز مقطعه 25 mm² (R = 0.889 Ω/km, X = 0.085 Ω/km) طوله 90 m يغذي حملاً تياره 65 A بمعامل قدرة 0.85 على جهد 400 V. احسب هبوط الجهد.',
      exampleProblemEn: 'A 3Φ 25 mm² Cu cable (R=0.889, X=0.085 Ω/km) of 90 m length carries 65 A at PF=0.85, 400 V. Calculate Voltage Drop.',
      solutionStepsAr: [
        '1. حساب المعاوقة الفعالة: R·cosφ + X·sinφ = (0.889 × 0.85) + (0.085 × 0.527) = 0.800 Ω/km.',
        '2. هبوط الجهد بالفولت: ΔV = (1.732 × 90 × 65 × 0.800) / 1000 = 8.11 V.',
        '3. نسبة الهبوط: ΔV% = (8.11 / 400) × 100 = 2.03% (مقبول لأنه أقل من 3%).',
      ],
      solutionStepsEn: [
        '1. Effective Z: (0.889 × 0.85) + (0.085 × 0.527) = 0.800 Ω/km.',
        '2. Voltage Drop: ΔV = (1.732 × 90 × 65 × 0.800) / 1000 = 8.11 V.',
        '3. Drop %: (8.11 / 400) × 100 = 2.03% (< 3% Compliant).',
      ],
      standardRef: 'IEC 60364-5-52 Annex G / BS 7671',
    ),

    // 9. قوانين معامل القدرة
    ElectricalFormulaItem(
      id: 'f_pf_correction',
      categoryId: 'POWER_FACTOR',
      categoryAr: 'قوانين معامل القدرة والمكثفات',
      categoryEn: 'Power Factor Correction',
      titleAr: 'حساب سعة بنك المكثفات لتحسين معامل القدرة (Capacitor Bank Sizing)',
      titleEn: 'Reactive Power Compensation (Capacitor Bank kVAR)',
      equation: 'Q_c = P × (tan φ1 - tan φ2)   |   C = (Q_c × 10⁹) / (2 × π × f × V²)',
      symbols: [
        FormulaSymbol(symbol: 'Q_c', meaningAr: 'القدرة التفاعلية المطلوبة لبنك المكثفات', meaningEn: 'Required Capacitor Bank Rating', unit: 'kVAR'),
        FormulaSymbol(symbol: 'P', meaningAr: 'القدرة الفعالة للحمل', meaningEn: 'Active Power', unit: 'kW'),
        FormulaSymbol(symbol: 'φ1, φ2', meaningAr: 'زاوية الطور الحالية والمستهدفة', meaningEn: 'Initial & Target Phase Angles', unit: 'Degrees / Rad'),
        FormulaSymbol(symbol: 'C', meaningAr: 'السعة المكافئة بالميكروفاراد', meaningEn: 'Equivalent Capacitance', unit: 'µF'),
      ],
      exampleProblemAr: 'مصنع قدرته الفعالة 200 kW ومعامل قدرته الحالي 0.75، يراد رفعه إلى 0.95. احسب سعة بنك المكثفات المطلوب بالـ kVAR.',
      exampleProblemEn: 'A factory has P = 200 kW at PF1 = 0.75. Find required capacitor bank kVAR to reach PF2 = 0.95.',
      solutionStepsAr: [
        '1. حساب tan φ1 لـ (PF1 = 0.75): tan(arccos(0.75)) = 0.882.',
        '2. حساب tan φ2 لـ (PF2 = 0.95): tan(arccos(0.95)) = 0.329.',
        '3. قدرة المكثفات المطلوبة: Qc = 200 × (0.882 - 0.329) = 110.6 kVAR (يُختار بنك قياسي 125 kVAR).',
      ],
      solutionStepsEn: [
        '1. tan φ1 (0.75) = 0.882.',
        '2. tan φ2 (0.95) = 0.329.',
        '3. Required Qc = 200 × (0.882 - 0.329) = 110.6 kVAR (Select 125 kVAR standard bank).',
      ],
      standardRef: 'IEC 60831 / IEEE Std 18',
    ),

    // 10. قوانين المكثفات والملفات
    ElectricalFormulaItem(
      id: 'f_reactance_resonance',
      categoryId: 'RLC_REACTANCE',
      categoryAr: 'المكثفات والملفات والرنين',
      categoryEn: 'Capacitors & Inductors',
      titleAr: 'المفاعلة الحثية والسعوية وتردد الرنين (Reactance & Resonance)',
      titleEn: 'Inductive & Capacitive Reactance and Resonant Frequency',
      equation: 'X_L = 2·π·f·L   |   X_C = 1 / (2·π·f·C)   |   f_r = 1 / (2·π·√(L·C))',
      symbols: [
        FormulaSymbol(symbol: 'L', meaningAr: 'معامل الحث الذاتي للملف', meaningEn: 'Inductance', unit: 'Henry (H)'),
        FormulaSymbol(symbol: 'C', meaningAr: 'سعة المكثف', meaningEn: 'Capacitance', unit: 'Farad (F)'),
        FormulaSymbol(symbol: 'f_r', meaningAr: 'تردد الرنين الكهربائي (عندما XL = XC)', meaningEn: 'Resonant Frequency', unit: 'Hz'),
      ],
      exampleProblemAr: 'ملف حثه 0.1 H ومكثف سعته 100 µF متصلان على تردد 50 Hz. احسب XL و XC وتردد الرنين للدائرة.',
      exampleProblemEn: 'An inductor L = 0.1 H and capacitor C = 100 µF are connected at 50 Hz. Find XL, XC, and resonant frequency fr.',
      solutionStepsAr: [
        '1. المفاعلة الحثية: XL = 2 × 3.1416 × 50 × 0.1 = 31.42 Ω.',
        '2. المفاعلة السعوية: XC = 1 / (2 × 3.1416 × 50 × 0.0001) = 31.83 Ω.',
        '3. تردد الرنين: fr = 1 / (2 × 3.1416 × √(0.1 × 0.0001)) = 50.33 Hz.',
      ],
      solutionStepsEn: [
        '1. Inductive Reactance: XL = 2 × π × 50 × 0.1 = 31.42 Ω.',
        '2. Capacitive Reactance: XC = 1 / (2 × π × 50 × 100e-6) = 31.83 Ω.',
        '3. Resonant Frequency: fr = 50.33 Hz.',
      ],
      standardRef: 'IEC 60050-131',
    ),

    // 11. قوانين القصر الكهربائي
    ElectricalFormulaItem(
      id: 'f_short_circuit_adiabatic',
      categoryId: 'SHORT_CIRCUIT',
      categoryAr: 'قوانين القصر الكهربائي',
      categoryEn: 'Short-Circuit Calculations',
      titleAr: 'التحمل الحراري للكابلات أثناء القصر (Adiabatic Short-Circuit Equation)',
      titleEn: 'Adiabatic Cable Thermal Withstand Equation',
      equation: 'I² × t ≤ k² × S²   ➔   S_min = (I_sc × √t) / k',
      symbols: [
        FormulaSymbol(symbol: 'S_min', meaningAr: 'أقل مساحة مقطع تتحمل طاقة القصر الحرارية', meaningEn: 'Minimum Cross-Section', unit: 'mm²'),
        FormulaSymbol(symbol: 'I_sc', meaningAr: 'تيار القصر المتوقع بالأمبير', meaningEn: 'Prospective Fault Current', unit: 'Ampere (A)'),
        FormulaSymbol(symbol: 't', meaningAr: 'زمن فصل القاطع بالثواني', meaningEn: 'Fault Clearing Time', unit: 'Seconds (s)'),
        FormulaSymbol(symbol: 'k', meaningAr: 'ثابت مادة العزل والموصل (143 لنحاس XLPE، و115 لنحاس PVC)', meaningEn: 'Material Factor (143 Cu/XLPE)', unit: 'A·√s/mm²'),
      ],
      exampleProblemAr: 'نقطة توزيع تيار القصر المتوقع عندها Isc = 15 kA وزمن فصل القاطع t = 0.1 s. احسب أقل مقطع كابل نحاس معزول بـ XLPE يتحمل هذا القصر.',
      exampleProblemEn: 'Fault current Isc = 15 kA with breaker clearing time t = 0.1 s. Find minimum Cu/XLPE cable size (k = 143).',
      solutionStepsAr: [
        '1. التعويض في المعادلة الأديباتية: S_min = (15000 × √0.1) / 143.',
        '2. الحساب: S_min = (15000 × 0.3162) / 143 = 33.17 mm².',
        '3. المقطع القياسي الأدنى المطابق هو 35 mm².',
      ],
      solutionStepsEn: [
        '1. Adiabatic formula: S_min = (15000 × √0.1) / 143 = 33.17 mm².',
        '2. Select next standard cable size: 35 mm².',
      ],
      standardRef: 'IEC 60364-4-43 Clause 434.5.2 / IEC 60909',
    ),

    // 12. قوانين التأريض
    ElectricalFormulaItem(
      id: 'f_earthing_dwight',
      categoryId: 'EARTHING',
      categoryAr: 'قوانين التأريض والحماية',
      categoryEn: 'Earthing & Grounding',
      titleAr: 'معادلة دوايت لمقاومة قضيب التأريض وجهد اللمس (Earth Rod Resistance)',
      titleEn: 'Dwight’s Earth Electrode Formula & Touch Voltage',
      equation: 'R_e = (ρ / (2·π·L)) × [ ln((8·L) / d) - 1 ]   |   V_touch ≤ 50 V (Dry AC)',
      symbols: [
        FormulaSymbol(symbol: 'R_e', meaningAr: 'مقاومة قضيب التأريض للأرض', meaningEn: 'Earth Electrode Resistance', unit: 'Ω'),
        FormulaSymbol(symbol: 'ρ', meaningAr: 'المقاومة النوعية للتربة', meaningEn: 'Soil Resistivity', unit: 'Ω·m'),
        FormulaSymbol(symbol: 'L', meaningAr: 'طول قضيب التأريض المدفون', meaningEn: 'Buried Rod Length', unit: 'm'),
        FormulaSymbol(symbol: 'd', meaningAr: 'قطر قضيب التأريض بالمتر', meaningEn: 'Rod Diameter', unit: 'm'),
      ],
      exampleProblemAr: 'قضيب تأريض نحاسي طوله L = 2.4 m وقطره d = 16 mm (0.016 m) مدفون في تربة مقاوميتها ρ = 60 Ω·m. احسب مقاومة القضيب.',
      exampleProblemEn: 'A copper earth rod L = 2.4 m, diameter d = 0.016 m is driven in soil with ρ = 60 Ω·m. Find earth resistance Re.',
      solutionStepsAr: [
        '1. حساب الحد اللوغاريتمي: ln((8 × 2.4) / 0.016) - 1 = ln(1200) - 1 = 7.09 - 1 = 6.09.',
        '2. مقاومة القضيب الواحد: Re = (60 / (2 × 3.1416 × 2.4)) × 6.09 = 3.98 × 6.09 = 24.23 Ω.',
      ],
      solutionStepsEn: [
        '1. Logarithmic factor: ln((8 × 2.4) / 0.016) - 1 = 6.09.',
        '2. Single rod resistance: Re = (60 / 15.08) × 6.09 = 24.23 Ω.',
      ],
      standardRef: 'IEEE Std 80 / IEC 60364-5-54',
    ),
  ];

  // مرجع المعايير والأكواد الدولية المعتمدة في التطبيق
  static const List<StandardReferenceEntry> standardsList = [
    StandardReferenceEntry(
      organization: 'IEC',
      codeAndEdition: 'IEC 60364-5-52 & 4-43 (Ed. 2020)',
      titleAr: 'التركيبات الكهربائية للمباني - اختيار الكابلات والحماية ضد التيار الزائد',
      titleEn: 'Low-Voltage Electrical Installations – Cable Sizing & Overcurrent Protection',
      scopeAr: 'يحدد طرق التمديد المرجعية (A1–F)، معاملات تصحيح الحرارة والتجميع، حدود هبوط الجهد، ومتباينة تنسيق القواطع والكابلات (Ib ≤ In ≤ Iz).',
      scopeEn: 'Defines installation methods, ambient/grouping derating factors, voltage drop limits, and cable overload/short-circuit coordination.',
      usedInModulesAr: 'حساب الكابلات، هبوط الجهد، الحمايات والقواطع، وتوزيع الأحمال.',
      usedInModulesEn: 'Cable Sizing, Voltage Drop, Protection Coordination, Load Distribution.',
    ),
    StandardReferenceEntry(
      organization: 'NEC / NFPA',
      codeAndEdition: 'NFPA 70 (NEC 2023) & NFPA 70E',
      titleAr: 'الكود الوطني الأمريكي للكهرباء ومعيار السلامة الكهربائية في مواقع العمل',
      titleEn: 'National Electrical Code (NEC) & Electrical Safety in the Workplace',
      scopeAr: 'يحدد جداول سعات الموصلات بقياسات AWG/kcmil (Article 310)، حماية المحركات (Article 430)، وإجراءات العزل الآمن للطاقة LOTO (NFPA 70E).',
      scopeEn: 'Covers AWG/kcmil conductor ampacities (Art. 310), motor branch circuits (Art. 430), and Lockout/Tagout safety procedures (NFPA 70E).',
      usedInModulesAr: 'محول AWG، الكابلات، المحركات، وتشخيص الأعطال والسلامة.',
      usedInModulesEn: 'AWG Converter, Cable Sizing, Motors, Troubleshooting & LOTO Safety.',
    ),
    StandardReferenceEntry(
      organization: 'BS',
      codeAndEdition: 'BS 7671:2018+A2:2022 (18th Edition)',
      titleAr: 'لوائح التمديدات الكهربائية البريطانية (IET Wiring Regulations)',
      titleEn: 'IET Wiring Regulations (18th Edition)',
      scopeAr: 'المرجع الهندسي لتصميم الدوائر النهائية، أنظمة التأريض (TN-S, TN-C-S, TT)، وحسابات ممانعة حلقة العطل الأرضي (Zs) وفصل قواطع RCD.',
      scopeEn: 'Covers final circuit design, earthing arrangements, earth fault loop impedance (Zs), and RCD disconnection times.',
      usedInModulesAr: 'التأريض، لوحات التوزيع، الحمايات، وهبوط الجهد.',
      usedInModulesEn: 'Earthing Systems, Distribution Boards, Protection, Voltage Drop.',
    ),
    StandardReferenceEntry(
      organization: 'IEC',
      codeAndEdition: 'IEC 60034 & IEC 60947-4-1',
      titleAr: 'الآلات الكهربائية الدوارة ومهمات قوى وتحكم المحركات (Contactors & Overloads)',
      titleEn: 'Rotating Electrical Machines & Motor Contactors/Starters',
      scopeAr: 'يحدد فئات كفاءة المحركات (IE1–IE4)، فئات تشغيل الكونتاكتورات (AC-1, AC-3, AC-4)، وفئات فصل الأوفرلود (Class 10, 20).',
      scopeEn: 'Defines motor efficiency classes, contactor utilization categories (AC-1, AC-3), and overload trip classes.',
      usedInModulesAr: 'حاسبة المحركات، دوائر البدء (DOL / Y-Δ / VFD)، والتحكم الصناعي PLC.',
      usedInModulesEn: 'Motor Calculator, Starters (DOL / Star-Delta / VFD), PLC Control.',
    ),
    StandardReferenceEntry(
      organization: 'IEEE & IEC',
      codeAndEdition: 'IEEE Std 80 / IEC 60364-5-54',
      titleAr: 'دليل سلامة التأريض في المحطات واختيار موصلات الوقاية الأرضية (PE/CPC)',
      titleEn: 'Guide for Safety in AC Substation Grounding & Earthing Conductors',
      scopeAr: 'يحدد معادلات مقاومة الأوتاد الأرضية، حدود جهد الخطوة وجهد اللمس الآمن للإنسان، وحساب مقطع موصل التأريض.',
      scopeEn: 'Defines earth electrode resistance equations, safe step and touch voltage limits, and protective earth conductor sizing.',
      usedInModulesAr: 'قسم التأريض والحماية من الصواعق والأعطال الأرضية.',
      usedInModulesEn: 'Grounding & Earthing Calculator.',
    ),
  ];
}


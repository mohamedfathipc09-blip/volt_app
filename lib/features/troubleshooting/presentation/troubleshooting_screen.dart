import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/safety_warnings.dart';
import '../../../core/localization/app_localizations.dart';

class FaultDiagnosticCase {
  final String id;
  final String titleAr;
  final String titleEn;
  final List<String> causesAr;
  final List<String> causesEn;
  final List<String> inspectionStepsAr;
  final List<String> inspectionStepsEn;
  final String measurementsAr;
  final String measurementsEn;
  final String toolsAr;
  final String toolsEn;
  final List<String> solutionsAr;
  final List<String> solutionsEn;

  const FaultDiagnosticCase({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.causesAr,
    required this.causesEn,
    required this.inspectionStepsAr,
    required this.inspectionStepsEn,
    required this.measurementsAr,
    required this.measurementsEn,
    required this.toolsAr,
    required this.toolsEn,
    required this.solutionsAr,
    required this.solutionsEn,
  });
}

class ElectricalDiagramSpec {
  final String id;
  final String titleAr;
  final String titleEn;
  final String schematicAscii;
  final List<String> componentsAr;
  final List<String> componentsEn;
  final String wiringMethodAr;
  final String wiringMethodEn;
  final String operationAr;
  final String operationEn;
  final String commonFaultsAr;
  final String commonFaultsEn;

  const ElectricalDiagramSpec({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.schematicAscii,
    required this.componentsAr,
    required this.componentsEn,
    required this.wiringMethodAr,
    required this.wiringMethodEn,
    required this.operationAr,
    required this.operationEn,
    required this.commonFaultsAr,
    required this.commonFaultsEn,
  });
}

class TroubleshootingScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const TroubleshootingScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<TroubleshootingScreen> createState() =>
      _TroubleshootingScreenState();
}

class _TroubleshootingScreenState extends ConsumerState<TroubleshootingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedFaultIndex = 0;
  int _selectedDiagramIndex = 0;

  static const List<FaultDiagnosticCase> _faultCases = [
    FaultDiagnosticCase(
      id: 'motor_not_starting',
      titleAr: '1. المحرك لا يبدأ الدوران (Motor Not Starting)',
      titleEn: '1. Motor Not Starting',
      causesAr: [
        'فصل في قاطع الحماية الرئيسي أو تفعيل نقطة الأوفرلود الحراري (95-96).',
        'انقطاع جهد دائرة التحكم (Control Fuse) أو تلف ملف الكونتاكتور (A1-A2).',
        'سقوط أحد الفازات الثلاثة أو تفعيل جهاز حماية الفازات (Phase Sequence Relay).',
        'انحشار ميكانيكي في عمود المحرك أو الحمل المربوط به.',
      ],
      causesEn: [
        'Tripped main breaker or thermal overload relay contact (95-96) open.',
        'Loss of control circuit voltage, blown control fuse, or open contactor coil (A1-A2).',
        'Phase failure/reversal detected by Phase Monitoring Relay.',
        'Mechanical seizure in motor bearings or coupled driven load.',
      ],
      inspectionStepsAr: [
        'افصل التغذية وطبق إجراءات العزل (LOTO) قبل فتح اللوحة.',
        'افحص حالة زر الإيقاف الطارئ (E-Stop) وزر Reset على الأوفرلود الحراري.',
        'افحص استمرارية دائرة التحكم ومقاومة ملف الكونتاكتور.',
        'تأكد من حرية دوران عمود المحرك يدوياً بعد العزل التام.',
      ],
      inspectionStepsEn: [
        'Apply LOTO and verify mechanical state of breaker and overload reset button.',
        'Check E-Stop NC contact continuity and control circuit fuse.',
        'Measure contactor coil resistance (A1-A2) and check mechanical shaft rotation.',
      ],
      measurementsAr: 'جهد الخطوط (L1-L2, L2-L3, L3-L1 = 400V)، جهد دائرة التحكم (230VAC أو 24VDC)، مقاومة ملفات المحرك.',
      measurementsEn: 'Line-to-line voltages (400V ±5%), control voltage (230VAC/24VDC), winding continuity (Ω).',
      toolsAr: 'أفوميتر رقمي معتمد (True RMS Multimeter)، بنسة أمبير، مفك عزم معزول 1000V.',
      toolsEn: 'CAT III/IV True-RMS Multimeter, Clamp Meter, Insulated Screwdriver.',
      solutionsAr: [
        'معالجة سبب الفصل الحراري ثم إعادة ضبط الأوفرلود (Reset).',
        'استبدال فيوز التحكم أو ملف الكونتاكتور التالف.',
        'إصلاح الأطراف المرتخية وإعادة توازن الفازات.',
      ],
      solutionsEn: [
        'Clear overload cause and reset thermal relay.',
        'Replace faulty control fuse or contactor coil.',
        'Retighten loose terminals and restore missing phase.',
      ],
    ),
    FaultDiagnosticCase(
      id: 'motor_overheating',
      titleAr: '2. ارتفاع حرارة المحرك المفرط (Motor Overheating)',
      titleEn: '2. Motor Overheating',
      causesAr: [
        'زيادة الحمل الميكانيكي عن القدرة المقننة للمحرك.',
        'عدم اتزان الجهد بين الفازات الثلاثة (> 2% يسبب تيارات عكسية ترفع الحرارة بشدة).',
        'انسداد فتحات التبريد أو كسر مروحة التبريد الخلفية للمحرك.',
        'تشغيل المحرك على VFD بتردد منخفض جداً دون مروحة تبريد مستقلة (Forced Cooling).',
      ],
      causesEn: [
        'Mechanical overload exceeding rated shaft kW.',
        'Voltage unbalance > 2% causing negative-sequence rotor heating.',
        'Blocked cooling fins or damaged shaft cooling fan.',
        'Continuous low-frequency VFD operation without forced cooling blower.',
      ],
      inspectionStepsAr: [
        'قياس التيار المسحوب على الفازات الثلاثة ومقارنته بتيار اللوحة (FLC).',
        'فحص نظافة زعانف التبريد وسلامة رمان البلي (Bearings).',
      ],
      inspectionStepsEn: [
        'Measure R-Y-B running currents and compare with nameplate FLC.',
        'Inspect cooling fan, air vents, and bearing temperature.',
      ],
      measurementsAr: 'تيار الحمل (A)، درجة حرارة جسم المحرك بالكاميرا الحرارية (°C)، نسبة عدم اتزان الجهد (%).',
      measurementsEn: 'Phase currents (A), surface temp (°C via IR camera), voltage unbalance (%).',
      toolsAr: 'كاميرا حرارية (Thermal Imager)، بنسة أمبير True-RMS.',
      toolsEn: 'Thermal Imaging Camera, True-RMS Clamp Meter.',
      solutionsAr: [
        'تخفيف الحمل الميكانيكي أو تنظيف مسارات التبريد وتشحيم الكراسي.',
        'موازنة الفازات وضبط حد التردد الأدنى في الـ VFD.',
      ],
      solutionsEn: [
        'Reduce mechanical load, clean cooling ducts, and lubricate bearings.',
        'Correct phase unbalance and set VFD minimum frequency limit.',
      ],
    ),
    FaultDiagnosticCase(
      id: 'phase_failure',
      titleAr: '3. سقوط أو انعكاس فازة (Phase Failure / Sequence)',
      titleEn: '3. Phase Failure & Phase Reversal',
      causesAr: [
        'احتراق مصهر (Fuse) على فازة واحدة أو تلف نقطة تلامس رئيسية في الكونتاكتور.',
        'ارتخاء في أطراف ربط الكابل في القاطع الرئيسي أو علبة روزتة المحرك.',
      ],
      causesEn: [
        'Blown fuse on one phase or pitted/burnt main contactor pole.',
        'Loose cable lug termination at breaker or motor terminal box.',
      ],
      inspectionStepsAr: [
        'قياس الجهد بين كل فازتين قبل وبعد القاطع والكونتاكتور.',
        'فحص نقاط القوى الرئيسية للكونتاكتور (L1-T1, L2-T2, L3-T3).',
      ],
      inspectionStepsEn: [
        'Measure line-to-line voltages upstream and downstream of breaker/contactor.',
        'Inspect contactor main poles for pitting or open circuit.',
      ],
      measurementsAr: 'جهد L1-L2, L2-L3, L3-L1 (يجب أن يكون متساوياً ~400V) واتجاه تتابع الفازات.',
      measurementsEn: 'Line-to-line voltages (400V balanced) and phase rotation sequence (R-Y-B).',
      toolsAr: 'جهاز فحص تتابع الفازات (Phase Rotation Meter) + ملتي ميتر.',
      toolsEn: 'Phase Sequence Indicator + Digital Multimeter.',
      solutionsAr: [
        'تركيب ريلاي حماية رباعي الوظائف (Phase Failure, Sequence, Under/Over Voltage).',
        'تغيير الكونتاكتور المتآكل وإعادة كبس أطراف الكابلات.',
      ],
      solutionsEn: [
        'Install Phase Failure & Voltage Monitoring Relay.',
        'Replace worn contactor and re-torque cable lugs.',
      ],
    ),
    FaultDiagnosticCase(
      id: 'overload_trip',
      titleAr: '4. فصل الأوفرلود المتكرر (Overload Trip)',
      titleEn: '4. Frequent Overload Relay Trip',
      causesAr: [
        'ضبط تدريج الأوفرلود الحراري على قيمة أقل من تيار الحمل الكامل (FLC).',
        'زمن بدء طويل جداً في دائرة Star-Delta أو احتكاك ميكانيكي عالٍ.',
      ],
      causesEn: [
        'Overload dial set below actual motor Full Load Current (FLC).',
        'Excessive starting time or mechanical binding in driven equipment.',
      ],
      inspectionStepsAr: [
        'مراجعة قيمة ضبط الأوفرلود ومقارنتها بمكان تركيبه (على الخط الرئيسي = FLC، أو داخل الدلتا = 0.58 × FLC).',
      ],
      inspectionStepsEn: [
        'Verify overload setting (1.0 × FLC if in line, or 0.58 × FLC if inside delta loop).',
      ],
      measurementsAr: 'تيار البدء وزمن التسارع وتيار التشغيل المستقر.',
      measurementsEn: 'Inrush starting current, acceleration time (s), and steady-state current.',
      toolsAr: 'بنسة أمبير بخاصية تسجيل Inrush Current.',
      toolsEn: 'Clamp Meter with Inrush Current capture.',
      solutionsAr: [
        'معايرة تدريج الأوفرلود بدقة وفحص التوصيل الميكانيكي.',
      ],
      solutionsEn: [
        'Adjust overload setting accurately and inspect mechanical coupling.',
      ],
    ),
    FaultDiagnosticCase(
      id: 'earth_leakage',
      titleAr: '5. فصل قاطع التسرب الأرضي (Earth Leakage / RCD Trip)',
      titleEn: '5. Earth Leakage (RCCB / RCBO Tripping)',
      causesAr: [
        'انهيار عزل أحد الكابلات أو تسرب رطوبة ومياه إلى علب التوصيل أو السخانات.',
        'ربط خط التعادل (Neutral) بعد قاطع RCD مع بارة تعادل أخرى أو مع الأرضي (N-PE Link downstream).',
      ],
      causesEn: [
        'Cable insulation breakdown or moisture ingress in heaters/junction boxes.',
        'Neutral-to-Earth bridge downstream of the RCD.',
      ],
      inspectionStepsAr: [
        'فصل جميع القواطع الفرعية، ثم رفع الـ RCD وتشغيل الدوائر واحدة تلو الأخرى لتحديد الدائرة المسببة للتسرب.',
        'إجراء اختبار مقاومة العزل (Megger Test) للدائرة المعيبة بعد فصل الأحمال الحساسة.',
      ],
      inspectionStepsEn: [
        'Isolate all branch MCBs, reset RCD, and switch on MCBs one by one.',
        'Perform Insulation Resistance (Megger) test at 500V DC after disconnecting electronics.',
      ],
      measurementsAr: 'مقاومة العزل بالميجا أوم (يجب أن تكون ≥ 1 MΩ وفق IEC 60364-6)، وتيار التسرب بالمللي أمبير.',
      measurementsEn: 'Insulation Resistance (≥ 1.0 MΩ per IEC 60364-6) and leakage current (mA).',
      toolsAr: 'جهاز ميجر (Insulation Tester 500V/1000V) + بنسة تيار تسرب (mA Earth Leakage Clamp).',
      toolsEn: 'Insulation Resistance Tester (Megger) + mA Leakage Clamp Meter.',
      solutionsAr: [
        'عزل أو استبدال الكابل/السخان التالف، وفصل أي تلامس بين N و PE بعد القاطع.',
      ],
      solutionsEn: [
        'Replace damaged cable/heater and remove any downstream N-PE connection.',
      ],
    ),
    FaultDiagnosticCase(
      id: 'short_circuit',
      titleAr: '6. قصر كهربائي وفصل لحظي (Short Circuit Trip)',
      titleEn: '6. Instantaneous Short Circuit Trip',
      causesAr: [
        'تلامس مباشر بين فازتين (L-L) أو بين الفازة والتعادل/الأرضي (L-N / L-PE).',
        'خطأ في توصيل قناطر دائرة Star-Delta يسبب قصر ثلاثي الطور عند دخول كونتاكتور الدلتا.',
      ],
      causesEn: [
        'Direct metallic fault between phases (L-L) or phase-to-neutral/earth (L-N / L-PE).',
        'Incorrect Star-Delta busbar wiring causing phase-to-phase short on transition.',
      ],
      inspectionStepsAr: [
        'تحذير صارم: لا تقم أبداً بإعادة رفع القاطع على قصر صريح قبل فحص المقاومة بالميجر والأفوميتر!',
        'فحص المقاومة بين الفازات (L1-L2, L2-L3, L3-L1) ومع الأرضي بعد فصل المصدر.',
      ],
      inspectionStepsEn: [
        'CRITICAL: Never re-close a breaker onto a suspected short circuit before testing!',
        'Measure resistance between L1-L2-L3-N-PE with power isolated.',
      ],
      measurementsAr: 'فحص الاستمرارية ومقاومة العزل بين جميع الموصلات.',
      measurementsEn: 'Continuity and insulation resistance across all conductors.',
      toolsAr: 'جهاز ميجر 1000V + أفوميتر رقمي.',
      toolsEn: 'Insulation Tester (Megger) + Multimeter.',
      solutionsAr: [
        'تحديد موقع القصر وإصلاح العزل وفحص سلامة نقاط تلامس القاطع بعد الفصل.',
      ],
      solutionsEn: [
        'Locate and clear fault, repair cable, and verify breaker integrity.',
      ],
    ),
    FaultDiagnosticCase(
      id: 'voltage_drop_fault',
      titleAr: '7. انخفاض الجهد عند الحمل (Excessive Voltage Drop)',
      titleEn: '7. Excessive Voltage Drop at Load',
      causesAr: [
        'مساحة مقطع الكابل أصغر من المطلوب مقارنة بطول المسار وتيار الحمل.',
        'نقاط ربط مرتخية أو متأكسدة تسبب مقاومة تلامس عالية.',
      ],
      causesEn: [
        'Undersized cable cross-section for the run length and load current.',
        'High-resistance loose or oxidized terminations.',
      ],
      inspectionStepsAr: [
        'قياس الجهد عند اللوحة الرئيسية وقياسه في نفس اللحظة عند أطراف الحمل أثناء التشغيل.',
      ],
      inspectionStepsEn: [
        'Measure voltage at source panel and at load terminals under full load.',
      ],
      measurementsAr: 'نسبة هبوط الجهد ΔV% (يجب ألا تتجاوز 3% للإنارة و5% للقوى).',
      measurementsEn: 'Voltage drop percentage ΔV% (must be ≤ 3% lighting, ≤ 5% power).',
      toolsAr: 'فولتميتر True-RMS + حاسبة الكابلات في تطبيق VOLT.',
      toolsEn: 'True-RMS Voltmeter + VOLT Cable Sizing Calculator.',
      solutionsAr: [
        'ترقية مقطع الكابل أو إضافة كابل موازٍ، أو نقل المحول/اللوحة أقرب للحمل.',
      ],
      solutionsEn: [
        'Upsize cable cross-section or run parallel feeder.',
      ],
    ),
    FaultDiagnosticCase(
      id: 'unbalanced_loads',
      titleAr: '8. عدم اتزان الفازات وارتفاع تيار التعادل (Unbalanced Loads)',
      titleEn: '8. Phase Unbalance & High Neutral Current',
      causesAr: [
        'تكدس الأحمال أحادية الطور (مكيفات، إنارة، سخانات) على فازة واحدة.',
      ],
      causesEn: [
        'Uneven distribution of single-phase loads across phases R, Y, and B.',
      ],
      inspectionStepsAr: [
        'قياس تيار كل فازة (IR, IY, IB) وتيار خط التعادل (IN) في وقت الذروة.',
      ],
      inspectionStepsEn: [
        'Measure phase currents (IR, IY, IB) and Neutral current (IN) at peak load.',
      ],
      measurementsAr: 'نسبة عدم الاتزان (يجب أن تكون ≤ 10%).',
      measurementsEn: 'Phase current unbalance percentage (target ≤ 10%).',
      toolsAr: 'بنسة أمبير + أداة موازنة الفازات في تطبيق VOLT.',
      toolsEn: 'Clamp Meter + VOLT Phase Balancing Engine.',
      solutionsAr: [
        'نقل بعض الدوائر الفرعية من الفازة الأعلى تحميلاً إلى الفازة الأقل.',
      ],
      solutionsEn: [
        'Redistribute single-phase branch circuits from heaviest to lightest phase.',
      ],
    ),
    FaultDiagnosticCase(
      id: 'low_pf',
      titleAr: '9. انخفاض معامل القدرة وغرامات الشبكة (Low Power Factor)',
      titleEn: '9. Low Power Factor & High kVAR',
      causesAr: [
        'تشغيل محركات حثية كبيرة بحمل جزئي أو تلف مراحل في لوحة المكثفات (Capacitor Bank).',
      ],
      causesEn: [
        'Lightly loaded induction motors or blown fuses/contactors in Capacitor Bank.',
      ],
      inspectionStepsAr: [
        'فحص منظم معامل القدرة (Power Factor Controller) وقياس تيار كل خطوة مكثف.',
      ],
      inspectionStepsEn: [
        'Inspect PF Controller display and measure current of each capacitor step.',
      ],
      measurementsAr: 'معامل القدرة (cos φ)، سعة المكثفات بالميكروفاراد (µF)، وتشوه التوافقيات (THD%).',
      measurementsEn: 'Power Factor (cos φ), Capacitance (µF), and Harmonic Distortion (THD%).',
      toolsAr: 'محلل جودة الطاقة (Power Quality Analyzer) + مقياس سعة المكثفات.',
      toolsEn: 'Power Quality Analyzer + Capacitance Meter.',
      solutionsAr: [
        'استبدال المكثفات أو الكونتاكتورات التالفة وتركيب ملفات كبح التوافقيات (Detuned Reactors) عند الحاجة.',
      ],
      solutionsEn: [
        'Replace degraded capacitor cans/contactors and add detuned harmonic reactors if THD is high.',
      ],
    ),
  ];  static const List<ElectricalDiagramSpec> _diagrams = [
    ElectricalDiagramSpec(
      id: 'sld',
      titleAr: '1. المخطط الخطي الأحادي العام (Single Line Diagram - SLD)',
      titleEn: '1. Main Single Line Diagram (MV/LV Substation to DBs)',
      schematicAscii: '''
 [11kV Grid] ──► [RMU Breaker]
                      │
               (1000 kVA Dyn11)  11kV / 400V
                      │
                 [ACB 1600A]
                      │
      ================╪================  Main Busbar 400V (3Φ+N+PE)
      │               │               │
 [MCCB 400A]     [MCCB 250A]     [MCCB 250A]
      │               │               │
  [SMDB-01]      [MCC Panel]     [Cap. Bank 150kVAR]
      │
  [Final DBs]
''',
      componentsAr: [
        'وحدة الربط الحلقي (RMU): فصل وحماية جهة الجهد المتوسط 11kV.',
        'محول التوزيع (Dyn11): خفض الجهد من 11kV إلى 400/230V مع توفير نقطة التعادل.',
        'القاطع الهوائي العمومي (ACB): حماية اللوحة العمومية MDB ضد القصر وزيادة الحمل.',
        'قواطع قولبية (MCCB): تغذية اللوحات الفرعية SMDB ولوحة المحركات MCC وبنك المكثفات.',
      ],
      componentsEn: [
        'Ring Main Unit (RMU): MV 11kV switching and protection.',
        'Transformer (Dyn11): Steps down 11kV to 400/230V and provides earthed neutral.',
        'Main ACB: Primary overcurrent, short-circuit, and earth-fault protection.',
        'Feeder MCCBs: Protect outgoing cables to SMDBs, MCC, and Capacitor Bank.',
      ],
      wiringMethodAr: 'تمدد كابلات الجهد المنخفض من ثانوي المحول إلى القاطع الرئيسي ACB عبر البارات النحاسية (Busbars) المقسمة حسب سعة التيار.',
      wiringMethodEn: 'LV single-core parallel cables or busway connect transformer secondary to ACB and main copper busbars.',
      operationAr: 'يمثل مسار القدرة الكهربائية الكامل من المصدر حتى اللوحات النهائية بخط واحد مبسط مع قيم القواطع والكابلات.',
      operationEn: 'Represents the complete 3-phase power flow using simplified single-line symbols and ratings.',
      commonFaultsAr: 'عدم تنسيق القواطع (Non-Selectivity) يؤدي لفصل القاطع العمومي ACB عند حدوث قصر فرعي.',
      commonFaultsEn: 'Lack of selectivity causing main ACB trip on downstream feeder fault.',
    ),
    ElectricalDiagramSpec(
      id: 'star_delta',
      titleAr: '2. دائرة قوى وتحكم ستار - دلتا (Star-Delta Starter Y/Δ)',
      titleEn: '2. Star-Delta (Y/Δ) Motor Starter Power & Control',
      schematicAscii: '''
      L1   L2   L3
      │    │    │
     [MCCB / Fuse]
      │    │    │
     ├───►[KM1 Main]───► (U1, V1, W1)
      │                   [ MOTOR 3Φ ]
     └───►[KM3 Delta]──► (W2, U2, V2) ◄─── [KM2 Star (Short U2-V2-W2)]
''',
      componentsAr: [
        'KM1 (Main Contactor): يوصل التغذية لبدايات ملفات المحرك (U1, V1, W1).',
        'KM2 (Star Contactor): يقصر نهايات الملفات (U2, V2, W2) معاً في بداية التشغيل.',
        'KM3 (Delta Contactor): يوصل نهايات الملفات بالجهد الكامل بعد انتهاء زمن التايمر.',
        'T1 (On-Delay Timer) + Overload Relay: للتحويل الزمني والحماية الحرارية.',
      ],
      componentsEn: [
        'KM1 (Main): Energizes winding starts (U1, V1, W1).',
        'KM2 (Star): Shorts winding ends (U2, V2, W2) during starting.',
        'KM3 (Delta): Connects winding ends in Delta after timer expiry.',
        'Timer T1 & Thermal Overload Relay: Controls transition and thermal protection.',
      ],
      wiringMethodAr: 'يجب إزالة القناطر النحاسية من علبة المحرك وتمديد 6 أطراف (كابلين 3 فاز) مع وضع نقطة NC من KM2 في طريق KM3 والعكس (Interlock).',
      wiringMethodEn: 'Remove terminal links on motor box; run 6 wires (U1,V1,W1 & W2,U2,V2) with strict NC electrical & mechanical interlock between Star and Delta.',
      operationAr: 'يبدأ المحرك بتوصيلة النجمة (Y) بجهد وتيار يعادل ثلث (1/3) تيار البدء المباشر، وبعد وصول السرعة إلى 80% يحول التايمر إلى الدلتا (Δ).',
      operationEn: 'Starts in Star at 1/3 DOL starting current and torque, then transitions to Delta after 5–10 seconds.',
      commonFaultsAr: 'تلف نقطة الإنترلوك يسبب دخول ستار ودلتا معاً (قصر صريح)، أو عكس أطراف الدلتا يسبب فصل لحظي عند التحويل.',
      commonFaultsEn: 'Missing interlock causing dead short circuit, or wrong phase pairing (U1-W2) causing trip on transition.',
    ),
    ElectricalDiagramSpec(
      id: 'dol_fwd_rev',
      titleAr: '3. دائرة التشغيل المباشر وعكس الحركة (DOL & Forward-Reverse)',
      titleEn: '3. Direct-On-Line (DOL) & Forward-Reverse Starter',
      schematicAscii: '''
   L1 ─────────┬───────────────┐
   L2 ─────────┼───┬───────────┼───┐
   L3 ─────────┼───┼───┬──────────┼───┐
              [KM_FWD]         [KM_REV] (Swaps L1 & L3)
               │   │   │       │   │   │
               └───┼───┼───────┘   │   │
                  [Overload Relay F95-96]
                       │   │   │
                      (U1  V1  W1) 3Φ Motor
''',
      componentsAr: [
        'قاطع حماية المحرك (MPCB / MCCB) + كونتاكتور أمامي (KM_FWD) + كونتاكتور عكسي (KM_REV).',
        'ريلاي الأوفرلود الحراري + نقاط تعويض (NO 13-14) ونقاط مانع التداخل (NC 21-22 Interlock).',
      ],
      componentsEn: [
        'Motor Protection Breaker + Forward Contactor (KM_FWD) + Reverse Contactor (KM_REV).',
        'Thermal Overload Relay + NO Latching (13-14) + NC Interlock (21-22) contacts.',
      ],
      wiringMethodAr: 'يتم تثبيت الفازة الوسطى L2 وتبديل الفازتين L1 و L3 بين الكونتاكتور الأمامي والعكسي لعكس المجال المغناطيسي الدوار.',
      wiringMethodEn: 'Keep L2 fixed and swap L1 and L3 between Forward and Reverse contactors to reverse rotating magnetic field.',
      operationAr: 'عند ضغط زر الأمامي يعمل KM_FWD ويفتح نقطة NC في طريق العكسي لمنع دخولهما معاً.',
      operationEn: 'Pressing FWD energizes KM_FWD, latches via NO 13-14, and opens NC 21-22 in the REV coil path.',
      commonFaultsAr: 'عدم انتظار توقف المحرك ميكانيكياً قبل عكس الحركة يسبب تيار قصر عالي جداً.',
      commonFaultsEn: 'Reversing while motor is spinning at full speed causes severe mechanical and current shock.',
    ),
    ElectricalDiagramSpec(
      id: 'db_earthing_ wiring',
      titleAr: '4. توصيل لوحة التوزيع الثلاثية والتأريض (3Φ DB, RCD & Earthing)',
      titleEn: '4. 3-Phase Distribution Board, RCD & TN-S Earthing Wiring',
      schematicAscii: '''
  Incoming 3Φ+N+PE (R, Y, B, N, PE)
       │
   [Main Isolator / MCCB]
       ├───► [RCCB 4-Pole 30mA] ───► Neutral Bar (RCD Group)
       │            │
       │      [MCBs R / Y / B] ───► Lighting & Socket Circuits
       │
       └───► [PE Earth Bar] ◄────── Earth Pit (Re ≤ 5 Ω)
''',
      componentsAr: [
        'القاطع الرئيسي (Main Isolator/MCCB) + قاطع التسرب الأرضي (RCCB) + القواطع الفرعية (MCBs) + بارة التعادل N وبارة الأرضي PE.',
      ],
      componentsEn: [
        'Main Breaker + 4P/2P RCCB + Branch MCBs + Insulated Neutral Bar (N) + Protective Earth Bar (PE).',
      ],
      wiringMethodAr: 'توزع الفازات R-Y-B عبر الأمشاط النحاسية (Comb Busbar)، ويوصل راجع كل دائرة ببارة التعادل الخاصة بالـ RCD المغذي لها حصراً.',
      wiringMethodEn: 'Phases distribute via phase-comb busbar; each circuit neutral must return strictly to its own RCD neutral bar.',
      operationAr: 'يراقب الـ RCD توازن التيار بين الفازات والتعادل، ويفصل خلال أقل من 40ms إذا حدث تسرب للأرضي يتجاوز 30mA.',
      operationEn: 'RCCB monitors vector sum of phase and neutral currents, tripping within <40ms on earth leakage ≥30mA.',
      commonFaultsAr: 'خلط خطوط التعادل (Shared Neutral) بين دائرتين على قاطعي RCD مختلفين يؤدي لفصل فوري.',
      commonFaultsEn: 'Borrowed/shared neutrals across different RCD groups causing nuisance tripping.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(appSettingsProvider).isAr;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppStrings.tr(
            isAr,
            'تشخيص الأعطال ومكتبة الرسومات',
            'Troubleshooting & Diagrams',
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.electricCyan,
          labelColor: AppColors.electricCyan,
          tabs: [
            Tab(
              icon: const Icon(Icons.troubleshoot_outlined),
              text: AppStrings.tr(isAr, 'تشخيص الأعطال', 'Fault Diagnosis'),
            ),
            Tab(
              icon: const Icon(Icons.schema_outlined),
              text: AppStrings.tr(isAr, 'الرسومات', 'Diagrams'),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTroubleshootingTab(isAr),
          _buildDiagramsLibraryTab(isAr),
        ],
      ),
    );
  }

  Widget _buildTroubleshootingTab(bool isAr) {
    final fault = _faultCases[_selectedFaultIndex];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.statusDanger.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.statusDanger),
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: AppColors.statusDanger, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isAr
                      ? SafetyWarnings.lotoWarningAr
                      : SafetyWarnings.lotoWarningEn,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: DropdownButtonFormField<int>(
              initialValue: _selectedFaultIndex,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: AppStrings.tr(
                    isAr, 'اختر العطل الكهربائي:', 'Select Electrical Fault:'),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
              items: _faultCases.asMap().entries.map((entry) {
                return DropdownMenuItem(
                  value: entry.key,
                  child: Text(
                    isAr ? entry.value.titleAr : entry.value.titleEn,
                    style: const TextStyle(fontSize: 13.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (idx) {
                if (idx != null) setState(() => _selectedFaultIndex = idx);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? fault.titleAr : fault.titleEn,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.electricCyan,
                  ),
                ),
                const Divider(height: 24),
                _sectionHeader(
                  Icons.help_outline,
                  AppStrings.tr(isAr, 'الأسباب الهندسية المحتملة:', 'Possible Root Causes:'),
                  AppColors.statusWarning,
                ),
                ...(isAr ? fault.causesAr : fault.causesEn)
                    .map((c) => _bulletItem(c)),
                const SizedBox(height: 12),
                _sectionHeader(
                  Icons.fact_check_outlined,
                  AppStrings.tr(isAr, 'خطوات الفحص المنهجية:', 'Systematic Inspection Steps:'),
                  AppColors.electricCyan,
                ),
                ...(isAr ? fault.inspectionStepsAr : fault.inspectionStepsEn)
                    .map((s) => _bulletItem(s)),
                const SizedBox(height: 12),
                _sectionHeader(
                  Icons.speed_outlined,
                  AppStrings.tr(isAr, 'القياسات المطلوبة والأدوات المناسبة:', 'Required Measurements & Tools:'),
                  AppColors.electricBlue,
                ),
                _bulletItem(isAr ? fault.measurementsAr : fault.measurementsEn),
                _bulletItem(
                    '${AppStrings.tr(isAr, "الأدوات:", "Tools:")} ${isAr ? fault.toolsAr : fault.toolsEn}'),
                const SizedBox(height: 12),
                _sectionHeader(
                  Icons.build_circle_outlined,
                  AppStrings.tr(isAr, 'الحلول الهندسية المعتمدة:', 'Recommended Solutions:'),
                  AppColors.statusSafe,
                ),
                ...(isAr ? fault.solutionsAr : fault.solutionsEn)
                    .map((sol) => _bulletItem(sol)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDiagramsLibraryTab(bool isAr) {
    final diag = _diagrams[_selectedDiagramIndex];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: DropdownButtonFormField<int>(
              initialValue: _selectedDiagramIndex,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: AppStrings.tr(
                  isAr,
                  'اختر الرسم أو المخطط الكهربائي:',
                  'Select Interactive Electrical Schematic:',
                ),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              ),
              items: _diagrams.asMap().entries.map((e) {
                return DropdownMenuItem(
                  value: e.key,
                  child: Text(isAr ? e.value.titleAr : e.value.titleEn, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (idx) {
                if (idx != null) setState(() => _selectedDiagramIndex = idx);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? diag.titleAr : diag.titleEn,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.electricCyan,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.carbonBlack,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.electricCyan),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        diag.schematicAscii,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12.5,
                          color: AppColors.electricCyan,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ),
                const Divider(height: 24),
                _sectionHeader(
                  Icons.category_outlined,
                  AppStrings.tr(isAr, 'المكونات ووظيفة كل مكون:', 'Components & Functions:'),
                  AppColors.electricCyan,
                ),
                ...(isAr ? diag.componentsAr : diag.componentsEn)
                    .map((c) => _bulletItem(c)),
                const SizedBox(height: 10),
                _sectionHeader(
                  Icons.cable_outlined,
                  AppStrings.tr(isAr, 'طريقة التوصيل:', 'Wiring Method:'),
                  AppColors.statusSafe,
                ),
                _bulletItem(isAr ? diag.wiringMethodAr : diag.wiringMethodEn),
                const SizedBox(height: 10),
                _sectionHeader(
                  Icons.play_circle_outline,
                  AppStrings.tr(isAr, 'شرح نظرية التشغيل:', 'Operation Principle:'),
                  AppColors.electricBlue,
                ),
                _bulletItem(isAr ? diag.operationAr : diag.operationEn),
                const SizedBox(height: 10),
                _sectionHeader(
                  Icons.report_problem_outlined,
                  AppStrings.tr(isAr, 'الأعطال الشائعة في هذه الدائرة:', 'Common Circuit Faults:'),
                  AppColors.statusWarning,
                ),
                _bulletItem(isAr ? diag.commonFaultsAr : diag.commonFaultsEn),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(IconData icon, String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _bulletItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, right: 6, left: 6),
      child: Text('• $text', style: const TextStyle(fontSize: 13, height: 1.4)),
    );
  }
}
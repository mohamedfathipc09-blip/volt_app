import 'dart:math' as math;
import '../../../engineering_engine/calculators/earthing_calc_engine.dart';
import '../../../engineering_engine/calculators/motor_calc_engine.dart';
import '../../../engineering_engine/calculators/power_factor_engine.dart';
import '../../../engineering_engine/calculators/transformer_calc_engine.dart';
import '../../../engineering_engine/models/calculation_result.dart';
import 'models/volt_chat_models.dart';
import 'volt_ai_deterministic_router.dart';

class VoltAiExpertAnalysis {
  final String detectedDomain;
  final String? electricalSubSkill;
  final bool isElectricalQuery;
  final Map<String, dynamic> updatedContextMemory;
  final CalculationResult? deterministicResult;
  final String? designClassificationAr;
  final String? designClassificationEn;
  final List<String> missingDataPrompts;
  final List<MessageSourceCitation> citations;
  final String markdownResponse;
  final String backendSystemAugmentation;

  const VoltAiExpertAnalysis({
    required this.detectedDomain,
    this.electricalSubSkill,
    required this.isElectricalQuery,
    required this.updatedContextMemory,
    this.deterministicResult,
    this.designClassificationAr,
    this.designClassificationEn,
    this.missingDataPrompts = const [],
    this.citations = const [],
    required this.markdownResponse,
    required this.backendSystemAugmentation,
  });
}

class VoltAiExpertEngine {
  VoltAiExpertEngine._();

  static const String _fence = '\u0060\u0060\u0060';

  static String normalizeDigits(String input) {
    const arDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var out = input;
    for (var i = 0; i < arDigits.length; i++) {
      out = out.replaceAll(arDigits[i], i.toString());
    }
    return out;
  }

  static Map<String, dynamic> extractAndMergeParameters({
    required String query,
    required Map<String, dynamic> existingMemory,
  }) {
    final mem = Map<String, dynamic>.from(existingMemory);
    final q = normalizeDigits(query).toLowerCase();

    if (q.contains('3 فاز') ||
        q.contains('ثلاثي') ||
        q.contains('3 phase') ||
        q.contains('3-phase') ||
        q.contains('3ph')) {
      mem['isThreePhase'] = true;
      mem['systemType'] = '3PH';
    } else if (q.contains('1 فاز') ||
        q.contains('أحادي') ||
        q.contains('احادي') ||
        q.contains('single phase') ||
        q.contains('1ph')) {
      mem['isThreePhase'] = false;
      mem['systemType'] = '1PH';
    } else if (q.contains('تيار مستمر') || q.contains(' dc ')) {
      mem['isThreePhase'] = false;
      mem['systemType'] = 'DC';
    }

    final kwMatch = RegExp(
            r'(\d+(?:\.\d+)?)\s*(?:kw|كيلو\s*واط|كيلوواط|كيلو\s*وات|ك\.و)')
        .firstMatch(q);
    if (kwMatch != null) {
      mem['powerKw'] = double.tryParse(kwMatch.group(1)!);
      mem['isPowerInHp'] = false;
    }

    final hpMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(?:hp|حصان)').firstMatch(q);
    if (hpMatch != null) {
      final hp = double.tryParse(hpMatch.group(1)!);
      if (hp != null) {
        mem['powerHp'] = hp;
        mem['powerKw'] = hp * 0.7457;
        mem['isPowerInHp'] = true;
      }
    }

    final kvaMatch = RegExp(
            r'(\d+(?:\.\d+)?)\s*(?:kva|ك\.ف\.أ|كيلو\s*فولت\s*أمبير|كيلوفولت)')
        .firstMatch(q);
    if (kvaMatch != null) {
      mem['ratedKva'] = double.tryParse(kvaMatch.group(1)!);
    }

    final kvMatch =
        RegExp(r'(\d+(?:\.\d+)?)\s*(?:kv|كيلو\s*فولت)').firstMatch(q);
    if (kvMatch != null) {
      final kv = double.tryParse(kvMatch.group(1)!);
      if (kv != null) mem['primaryVoltageV'] = kv * 1000.0;
    }

    final vMatch =
        RegExp(r'(\d+(?:\.\d+)?)\s*(?:v|volt|فولت)(?!\s*a)').firstMatch(q);
    if (vMatch != null) {
      final v = double.tryParse(vMatch.group(1)!);
      if (v != null) {
        if (v >= 1000) {
          mem['primaryVoltageV'] = v;
        } else {
          mem['voltageV'] = v;
        }
      }
    }

    final hzMatch = RegExp(r'(\d+(?:\.\d+)?)\s*(?:hz|هرتز)').firstMatch(q);
    if (hzMatch != null) {
      mem['frequencyHz'] = double.tryParse(hzMatch.group(1)!);
    }

    final kaMatch = RegExp(
            r'(\d+(?:\.\d+)?)\s*(?:ka|كيلو\s*أمبير|كيلو\s*امبير)')
        .firstMatch(q);
    if (kaMatch != null) {
      mem['faultCurrentKa'] = double.tryParse(kaMatch.group(1)!);
    }

    final ampMatch =
        RegExp(r'(\d+(?:\.\d+)?)\s*(?:a|amp|أمبير|امبير)(?=\s|$|[,،.;])')
            .firstMatch(q);
    if (ampMatch != null) {
      mem['currentA'] = double.tryParse(ampMatch.group(1)!);
    }

    final lenMatch = RegExp(
            r'(?:طول|مسافة|بطول|لمسافة|length|distance)?\s*(\d+(?:\.\d+)?)\s*(?:m|meter|meters|متر)(?=\s|$|[,،.;])')
        .firstMatch(q);
    if (lenMatch != null) {
      mem['lengthM'] = double.tryParse(lenMatch.group(1)!);
    }

    final mm2Match =
        RegExp(r'(\d+(?:\.\d+)?)\s*(?:mm2|mm²|مم2|مم²|ملي|مللي)').firstMatch(q);
    if (mm2Match != null) {
      mem['conductorMm2'] = double.tryParse(mm2Match.group(1)!);
    }

    final pfMatches = RegExp(r'\b(0\.\d{1,3})\b')
        .allMatches(q)
        .map((m) => double.tryParse(m.group(1)!))
        .whereType<double>()
        .toList();
    if (pfMatches.length >= 2) {
      mem['existingPf'] = math.min(pfMatches[0], pfMatches[1]);
      mem['targetPf'] = math.max(pfMatches[0], pfMatches[1]);
      mem['powerFactor'] = mem['existingPf'];
    } else if (pfMatches.length == 1) {
      mem['powerFactor'] = pfMatches.first;
    }

    final rhoMatch =
        RegExp(r'(\d+(?:\.\d+)?)\s*(?:ohm\.m|Ω\.m|أوم\.متر|اوم\.متر|مقاومية)')
            .firstMatch(q);
    if (rhoMatch != null) {
      mem['soilResistivity'] = double.tryParse(rhoMatch.group(1)!);
    }

    final zMatch =
        RegExp(r'(?:z|معاوقة|impedance)\s*[:=]?\s*(\d+(?:\.\d+)?)\s*%?')
            .firstMatch(q);
    if (zMatch != null) {
      mem['impedanceZ'] = double.tryParse(zMatch.group(1)!);
    }

    if (q.contains('ستار') || q.contains('دلتا') || q.contains('star')) {
      mem['starterType'] = 'starDelta';
    } else if (q.contains('سوفت') || q.contains('soft')) {
      mem['starterType'] = 'softStarter';
    } else if (q.contains('انفرتر') ||
        q.contains('إنفرتر') ||
        q.contains('vfd') ||
        q.contains('inverter')) {
      mem['starterType'] = 'vfd';
    } else if (q.contains('مباشر') || q.contains('dol')) {
      mem['starterType'] = 'dol';
    }

    return mem;
  }

  static ({String domain, String? subSkill, bool isElectrical}) classifyQuery({
    required String query,
    required Map<String, dynamic> memory,
    required VoltAiDomainMode selectedMode,
    required bool hasAttachments,
  }) {
    final q = normalizeDigits(query).toLowerCase();

    if (hasAttachments || selectedMode == VoltAiDomainMode.documentAndVision) {
      if (_containsAny(q, [
        'مخطط', 'رسم', 'لوحة', 'كابل', 'قاطع', 'محرك', 'plc', 'ladder', 'sld', 'schematic', 'wiring'
      ])) {
        return (
          domain: 'electrical_expert',
          subSkill: 'drawing_and_ladder',
          isElectrical: true
        );
      }
      return (
        domain: 'document_vision',
        subSkill: 'document_analysis',
        isElectrical: false
      );
    }

    if (_containsAny(q, [
      'تأريض', 'أرضي', 'ارضي', 'دوايت', 'قضيب', 'مقاومية التربة', 'earthing', 'grounding', 'dwight', 'tn-s', 'tn-c-s', 'tt system'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'earthing_system',
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'معامل القدرة', 'معامل قدرة', 'مكثفات', 'بنك مكثفات', 'كيلوفار', 'power factor', 'capacitor bank', 'kvar'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'power_factor',
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'محول', 'محولات', 'تيار القصر', 'قصر المحول', 'transformer', 'short circuit', 'isc', '%z'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'transformer_calc',
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'محرك', 'موتور', 'ستار دلتا', 'كونتاكتور', 'أوفرلود', 'اوفرلود', 'عزم', 'motor', 'star delta', 'contactor', 'overload', 'flc'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'motor_calc',
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'توازن', 'عدم اتزان', 'موازنة', 'الأطوار الثلاثة', 'النيوترال', 'phase balance', 'unbalance', 'neutral current'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'phase_balancing',
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'كابل', 'مقطع', 'هبوط الجهد', 'فقد الجهد', 'مساحة مقطع', 'cable', 'voltage drop', 'sizing', 'awg', 'xlpe'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'cable_sizing',
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'قاطع', 'قواطع', 'سيركت بريكر', 'حماية', 'mcb', 'mccb', 'acb', 'rcd', 'rcbo', 'breaker'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'breaker_selection',
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'plc', '4-20ma', '0-10v', 'analog', 'سلم منطقي', 'ladder', 'scada', 'hmi', 'vfd', 'انفرتر', 'إنفرتر', 'كلاسيك كنترول', 'دائرة تحكم', 'interlock'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'plc_and_control',
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'عطل', 'أعطال', 'يفصل', 'يسخن', 'شورت', 'ميجر', 'عزل', 'تشخيص', 'troubleshooting', 'fault', 'tripping', 'megger', 'overheating'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'troubleshooting',
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'رموز كهربائية', 'مخطط أحادي', 'مخطط القوى', 'قراءة المخططات', 'single line diagram', 'sld', 'iec 60617'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'drawing_and_ladder',
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'حمل', 'أحمال', 'توزيع الأحمال', 'استهلاك', 'فاتورة', 'كيلوواط ساعة', 'قانون أوم', 'تيار', 'جهد', 'قدرة', 'load', 'kwh', 'ohm'
    ])) {
      return (
        domain: 'electrical_expert',
        subSkill: 'electrical_calc',
        isElectrical: true
      );
    }

    final isFollowUpQuestion = _containsAny(q, [
          'طيب لو', 'ماذا لو', 'لو كان', 'غير الطول', 'غير القدرة', 'احسب له', 'وماذا عن', 'what if', 'change to', 'if length'
        ]) &&
        memory['lastElectricalSkill'] != null;

    if (isFollowUpQuestion) {
      return (
        domain: 'electrical_expert',
        subSkill: memory['lastElectricalSkill'] as String,
        isElectrical: true
      );
    }

    if (_containsAny(q, [
      'كود', 'برمجة', 'تطبيق', 'فلاتر', 'بايثون', 'قاعدة بيانات', 'خوارزمية', 'سيرفر', 'api', 'flutter', 'dart', 'python', 'javascript', 'react', 'nextjs', 'sql', 'git', 'code', 'bug'
    ])) {
      return (domain: 'coding_tech', subSkill: null, isElectrical: false);
    }

    if (_containsAny(q, [
      'معادلة', 'تكامل', 'تفاضل', 'مصفوفة', 'فيزياء', 'كيمياء', 'احتمالات', 'إحصاء', 'رياضيات', 'math', 'physics', 'calculus', 'equation'
    ])) {
      return (domain: 'science_math', subSkill: null, isElectrical: false);
    }

    if (_containsAny(q, [
      'مشروع', 'دراسة جدوى', 'تسويق', 'إدارة', 'تكلفة', 'أرباح', 'مبيعات', 'شركة', 'استثمار', 'business', 'management', 'marketing', 'feasibility', 'finance'
    ])) {
      return (domain: 'business_mgmt', subSkill: null, isElectrical: false);
    }

    if (_containsAny(q, [
      'اشرح', 'بسط', 'علمني', 'خطة تعلم', 'دورة', 'ملخص', 'اختبار', 'explain', 'learn', 'study', 'course'
    ])) {
      return (
        domain: 'education_training',
        subSkill: null,
        isElectrical: false
      );
    }

    return (domain: 'general_knowledge', subSkill: null, isElectrical: false);
  }

  static VoltAiExpertAnalysis analyzeAndExecute({
    required String query,
    required Map<String, dynamic> sessionMemory,
    required bool isAr,
    String standardCode = 'IEC 60364',
    VoltAiDomainMode selectedMode = VoltAiDomainMode.autoDetect,
    List<ChatAttachment> attachments = const [],
  }) {
    final updatedMem = extractAndMergeParameters(
      query: query,
      existingMemory: sessionMemory,
    );

    final classification = classifyQuery(
      query: query,
      memory: updatedMem,
      selectedMode: selectedMode,
      hasAttachments: attachments.isNotEmpty,
    );

    if (classification.isElectrical && classification.subSkill != null) {
      updatedMem['lastElectricalSkill'] = classification.subSkill;
      return _executeElectricalExpertSkill(
        skill: classification.subSkill!,
        query: query,
        mem: updatedMem,
        isAr: isAr,
        standardCode: standardCode,
        attachments: attachments,
      );
    }

    return _buildMultiDomainResponse(
      domain: classification.domain,
      query: query,
      mem: updatedMem,
      isAr: isAr,
      attachments: attachments,
    );
  }

  static VoltAiExpertAnalysis _executeElectricalExpertSkill({
    required String skill,
    required String query,
    required Map<String, dynamic> mem,
    required bool isAr,
    required String standardCode,
    required List<ChatAttachment> attachments,
  }) {
    switch (skill) {
      case 'motor_calc':
        return _runMotorExpert(query, mem, isAr, standardCode);
      case 'transformer_calc':
        return _runTransformerExpert(query, mem, isAr, standardCode);
      case 'power_factor':
        return _runPowerFactorExpert(query, mem, isAr, standardCode);
      case 'earthing_system':
        return _runEarthingExpert(query, mem, isAr, standardCode);
      case 'plc_and_control':
        return _runPlcAndControlExpert(query, mem, isAr);
      case 'troubleshooting':
        return _runTroubleshootingExpert(query, mem, isAr);
      case 'drawing_and_ladder':
        return _runDrawingAndLadderExpert(query, mem, isAr, attachments);
      default:
        return _runCoreDeterministicRouterWithMemory(
          skill: skill,
          query: query,
          mem: mem,
          isAr: isAr,
          standardCode: standardCode,
        );
    }
  }

  static VoltAiExpertAnalysis _runMotorExpert(
    String query,
    Map<String, dynamic> mem,
    bool isAr,
    String standardCode,
  ) {
    final pKw = (mem['powerKw'] as num?)?.toDouble() ?? 30.0;
    final v = (mem['voltageV'] as num?)?.toDouble() ?? 400.0;
    final pf = (mem['powerFactor'] as num?)?.toDouble() ?? 0.85;
    final is3Ph = mem['isThreePhase'] as bool? ?? true;
    final starterStr = mem['starterType'] as String? ?? 'starDelta';

    final starter = starterStr == 'dol'
        ? MotorStarterType.dol
        : starterStr == 'softStarter'
            ? MotorStarterType.softStarter
            : starterStr == 'vfd'
                ? MotorStarterType.vfd
                : MotorStarterType.starDelta;

    final out = MotorCalcEngine.calculate(
      MotorCalcInput(
        phaseType:
            is3Ph ? MotorPhaseType.threePhase : MotorPhaseType.singlePhase,
        starterType: starter,
        powerValue: pKw,
        isPowerInHp: false,
        voltageV: v,
        powerFactor: pf,
      ),
      standardCode: standardCode,
    );

    final missing = <String>[];
    if (!mem.containsKey('powerKw')) {
      missing.add(isAr
          ? 'تم افتراض قدرة المحرك 30 kW (يمكنك كتابة القدرة الفعلية بالكيلوواط أو الحصان).'
          : 'Assumed 30 kW motor power (specify actual kW or HP if different).');
    }

    final md = isAr
        ? '''### ⚙️ التحليل الهندسي الحتمي للمحرك ودائرة البدء (`IEC 60034 / IEC 60947-4-1`)

بناءً على المعطيات المسجلة في سياق المحادثة (**القدرة:** `${out.shaftPowerKw.toStringAsFixed(1)} kW / ${out.shaftPowerHp.toStringAsFixed(1)} HP`، **الجهد:** `${v.toInt()} V`، **طريقة البدء:** `${starter.name.toUpperCase()}`):

| المعامل الهندسي | القيمة المحسوبة | المرجع / الملاحظة الفنية |
| :--- | :--- | :--- |
| **تيار الحمل الكامل (\$I_{FLC}\$)** | **`${out.fullLoadCurrentA.toStringAsFixed(2)} A`** | \$I = \\frac{P}{\\sqrt{3} \\times V \\times \\eta \\times PF}\$ |
| **تيار الإقلاع المتوقع (\$I_{start}\$)** | **`${out.startingCurrentA.toStringAsFixed(1)} A`** | يعتمد على طريقة البدء (${starter.name}) |
| **العزم المقنن (\$T_{rated}\$)** | **`${out.ratedTorqueNm.toStringAsFixed(1)} N·m`** | عند سرعة `${out.synchronousSpeedRpm.toInt()} RPM` |
| **القاطع المغناطيسي الحراري المقترح** | **`${out.recommendedBreakerA} A` (MCCB)** | \$I_n \\ge 1.25 \\times I_{FLC}\$ |
| **كونتاكتور الرئيسي / الدلتا (\$K_M / K_\\Delta\$)** | **`\\ge ${out.mainContactorMinA.toStringAsFixed(1)} A` (AC-3)** | فئة تشغيل الأحمال الحثية `AC-3` |
| **كونتاكتور النجمة (\$K_Y\$)** | **`${out.starContactorMinA > 0 ? "${out.starContactorMinA.toStringAsFixed(1)} A" : "غير مطلوب"}`** | \$33\\%\$ من تيار الحمل في ستار-دلتا |
| **مدى ضبط الأوفرلود الحراري** | **`${out.overloadRelaySettingA.toStringAsFixed(1)} A`** | يضبط على تيار الفرع المار به |

> ⚠️ **تنبيه أمان ومراجعة هندسية:** يجب مطابقة تيار الـ Nameplate الفعلي للمحرك ومراجعة قدرة قطع القاطع (\$I_{cu}\$) قبل التنفيذ الميداني.'''
        : '''### ⚙️ Deterministic Motor & Starter Engineering Analysis (`IEC 60034 / IEC 60947-4-1`)

Based on session context parameters (**Power:** `${out.shaftPowerKw.toStringAsFixed(1)} kW / ${out.shaftPowerHp.toStringAsFixed(1)} HP`, **Voltage:** `${v.toInt()} V`, **Starter:** `${starter.name.toUpperCase()}`):

| Engineering Parameter | Calculated Value | Technical Note |
| :--- | :--- | :--- |
| **Full Load Current (\$I_{FLC}\$)** | **`${out.fullLoadCurrentA.toStringAsFixed(2)} A`** | \$I = \\frac{P}{\\sqrt{3} \\times V \\times \\eta \\times PF}\$ |
| **Expected Starting Current (\$I_{start}\$)** | **`${out.startingCurrentA.toStringAsFixed(1)} A`** | Based on `${starter.name}` method |
| **Rated Shaft Torque (\$T_{rated}\$)** | **`${out.ratedTorqueNm.toStringAsFixed(1)} N·m`** | Sync speed `${out.synchronousSpeedRpm.toInt()} RPM` |
| **Recommended Circuit Breaker** | **`${out.recommendedBreakerA} A` (MCCB)** | \$I_n \\ge 1.25 \\times I_{FLC}\$ |
| **Main / Delta Contactor (\$K_M / K_\\Delta\$)** | **`\\ge ${out.mainContactorMinA.toStringAsFixed(1)} A` (AC-3)** | IEC 60947-4-1 AC-3 Duty |
| **Overload Relay Setting** | **`${out.overloadRelaySettingA.toStringAsFixed(1)} A`** | Phase/Line thermal protection |

> ⚠️ **Safety Notice:** Verify against actual motor nameplate data and certified engineer approval prior to installation.''';

    final calcResult = CalculationResult(
      isSuccess: true,
      standardRef: 'IEC 60034 / IEC 60947-4-1',
      metrics: [
        OutputMetric(
          symbol: 'I_FLC',
          labelAr: 'تيار الحمل الكامل',
          labelEn: 'Full Load Current',
          value: out.fullLoadCurrentA,
          unit: 'A',
        ),
        OutputMetric(
          symbol: 'I_start',
          labelAr: 'تيار البدء',
          labelEn: 'Starting Current',
          value: out.startingCurrentA,
          unit: 'A',
        ),
        OutputMetric(
          symbol: 'I_n',
          labelAr: 'القاطع المقترح',
          labelEn: 'Recommended Breaker',
          value: out.recommendedBreakerA.toDouble(),
          unit: 'A',
        ),
      ],
      steps: out.report.steps,
      warningsAr: out.report.warningsAr,
      warningsEn: out.report.warningsEn,
    );

    mem['currentA'] = out.fullLoadCurrentA;

    return VoltAiExpertAnalysis(
      detectedDomain: 'electrical_expert',
      electricalSubSkill: 'motor_calc',
      isElectricalQuery: true,
      updatedContextMemory: mem,
      deterministicResult: calcResult,
      designClassificationAr: 'حساب حتمي موثق (IEC 60947-4-1)',
      designClassificationEn: 'Verified Deterministic Sizing (IEC 60947-4-1)',
      missingDataPrompts: missing,
      citations: const [
        MessageSourceCitation(
          title: 'IEC 60947-4-1 Contactors and Motor-Starters',
          urlOrStandardCode: 'IEC 60947-4-1 / IEC 60034',
          snippet: 'AC-3 utilization category sizing for squirrel-cage induction motors.',
        ),
      ],
      markdownResponse: md,
      backendSystemAugmentation:
          'DETERMINISTIC_ENGINE_OUTPUT: Motor P=${out.shaftPowerKw}kW, V=$v V, FLC=${out.fullLoadCurrentA.toStringAsFixed(2)}A, Istart=${out.startingCurrentA.toStringAsFixed(1)}A, Breaker=${out.recommendedBreakerA}A, Contactor=${out.mainContactorMinA.toStringAsFixed(1)}A, Overload=${out.overloadRelaySettingA.toStringAsFixed(1)}A. DO NOT alter these calculated numbers.',
    );
  }

  static VoltAiExpertAnalysis _runTransformerExpert(
    String query,
    Map<String, dynamic> mem,
    bool isAr,
    String standardCode,
  ) {
    final is3Ph = mem['isThreePhase'] as bool? ?? true;
    final kva = (mem['ratedKva'] as num?)?.toDouble() ?? 1000.0;
    final v1 = (mem['primaryVoltageV'] as num?)?.toDouble() ?? 11000.0;
    final v2 = (mem['voltageV'] as num?)?.toDouble() ?? 400.0;
    final zPct = (mem['impedanceZ'] as num?)?.toDouble() ?? 5.0;
    final rPct = math.min(1.0, zPct);
    final loadKw = (mem['powerKw'] as num?)?.toDouble() ?? (kva * 0.65);
    final pf = (mem['powerFactor'] as num?)?.toDouble() ?? 0.85;

    final out = TransformerCalcEngine.calculate(
      TransformerCalcInput(
        isThreePhase: is3Ph,
        ratedKva: kva,
        primaryVoltageV: v1,
        secondaryVoltageV: v2,
        impedancePercentZ: zPct,
        resistancePercentR: rPct,
        actualLoadKw: loadKw,
        loadPowerFactor: pf,
      ),
      standardCode: standardCode,
    );

    final i1Str =
        TransformerCalcEngine.roundTo(out.primaryCurrentA, 2).toStringAsFixed(2);
    final i2Str = TransformerCalcEngine.roundTo(out.secondaryCurrentA, 1)
        .toStringAsFixed(1);
    final iscStr = TransformerCalcEngine.roundTo(out.secondaryShortCircuitKa, 2)
        .toStringAsFixed(2);
    final loadStr =
        TransformerCalcEngine.roundTo(out.loadingPercent, 1).toStringAsFixed(1);
    final vrStr = TransformerCalcEngine.roundTo(out.voltageRegulationPercent, 2)
        .toStringAsFixed(2);
    final xStr = TransformerCalcEngine.roundTo(out.reactancePercentX, 2)
        .toStringAsFixed(2);

    final md = isAr
        ? '''### 🏢 نتائج حساب المحول الكهربائي وتيار القصر (`IEC 60076 / IEC 60909`)

| البيان الهندسي | القيمة المحسوبة | المعيار / المعادلة |
| :--- | :--- | :--- |
| **قدرة المحول القياسية (\$S_n\$)** | **`${out.ratedKva.toInt()} kVA`** | جهد `${v1.toInt()} V / ${v2.toInt()} V` (${is3Ph ? '3Φ' : '1Φ'}) |
| **تيار الملف الابتدائي (\$I_1\$)** | **`$i1Str A`** | \$I_1 = \\frac{S}{\\sqrt{3} \\times V_1}\$ |
| **تيار الملف الثانوي المقنن (\$I_2\$)** | **`$i2Str A`** | \$I_2 = \\frac{S}{\\sqrt{3} \\times V_2}\$ |
| **تيار القصر الثلاثي بالثانوي (\$I_{sc}\$)** | **`$iscStr kA`** | عند \$Z = $zPct\\%\$، \$R = $rPct\\%\$، \$X = $xStr\\%\$ (شبكة ابتدائية لانهائية) |
| **قدرة القصر (\$S_{sc}\$)** | **`${out.shortCircuitMva.toStringAsFixed(2)} MVA`** | اختر القاطع الرئيسي بقدرة قطع \$I_{cu} > ${out.secondaryShortCircuitKa.ceil()} \\text{ kA}\$ |
| **نسبة التحميل الحالية** | **`$loadStr %`** | أقصى تحميل مستمر موصى به \$80\\%\$ (`${out.maxRecommendedContinuousKva.toInt()} kVA`) |
| **تنظيم الجهد (\$VR\\%\$)** | **`$vrStr %`** | عند معامل قدرة \$PF = $pf\$ |'''
        : '''### 🏢 Transformer & Short-Circuit Analysis (`IEC 60076 / IEC 60909`)

| Parameter | Calculated Value | Formula / Reference |
| :--- | :--- | :--- |
| **Transformer Rating (\$S_n\$)** | **`${out.ratedKva.toInt()} kVA`** | `${v1.toInt()} V / ${v2.toInt()} V` (${is3Ph ? '3Φ' : '1Φ'}) |
| **Primary Current (\$I_1\$)** | **`$i1Str A`** | MV Side |
| **Secondary Rated Current (\$I_2\$)** | **`$i2Str A`** | LV Side |
| **Prospective Short-Circuit (\$I_{sc}\$)** | **`$iscStr kA`** | At \$Z = $zPct\\%\$, \$R = $rPct\\%\$, \$X = $xStr\\%\$ (Infinite Primary Bus) |
| **Loading Percentage** | **`$loadStr %`** | Recommended continuous \$\\le 80\\%\$ |
| **Voltage Regulation (\$VR\\%\$)** | **`$vrStr %`** | At \$PF = $pf\$ |''';

    mem['faultCurrentKa'] = out.secondaryShortCircuitKa;

    return VoltAiExpertAnalysis(
      detectedDomain: 'electrical_expert',
      electricalSubSkill: 'transformer_calc',
      isElectricalQuery: true,
      updatedContextMemory: mem,
      deterministicResult: out.report,
      designClassificationAr: !out.isAboveRecommendedContinuousLoad
          ? 'تحميل آمن للمحول (≤ 80%)'
          : (out.isOverloaded
              ? 'تحذير حرج: تحميل زائد (> 100%)'
              : 'تنبيه: يتجاوز حد التحميل المستمر (80%)'),
      designClassificationEn: !out.isAboveRecommendedContinuousLoad
          ? 'Safe Transformer Loading (≤ 80%)'
          : (out.isOverloaded
              ? 'Critical: Overloaded (> 100%)'
              : 'Warning: Above 80% Continuous Margin'),
      citations: const [
        MessageSourceCitation(
          title: 'IEC 60076 Power Transformers',
          urlOrStandardCode: 'IEC 60076-1 / IEC 60909',
          snippet:
              'Short-circuit current and loading thermal limits for power transformers.',
        ),
      ],
      markdownResponse: md,
      backendSystemAugmentation:
          'DETERMINISTIC_ENGINE_OUTPUT: Transformer=${out.ratedKva}kVA, I1=${i1Str}A, I2=${i2Str}A, Isc=${iscStr}kA, Loading=$loadStr%, VR=$vrStr%, R=$rPct%, X=$xStr%, InfinitePrimaryBus=true.',
    );
  }

  static VoltAiExpertAnalysis _runPowerFactorExpert(
    String query,
    Map<String, dynamic> mem,
    bool isAr,
    String standardCode,
  ) {
    final pKw = (mem['powerKw'] as num?)?.toDouble() ?? 250.0;
    final pf1 = (mem['existingPf'] as num?)?.toDouble() ??
        (mem['powerFactor'] as num?)?.toDouble() ??
        0.74;
    final rawPf2 = (mem['targetPf'] as num?)?.toDouble() ?? 0.95;
    final pf2 = math.max(pf1, rawPf2);
    final v = (mem['voltageV'] as num?)?.toDouble() ?? 400.0;
    final f = (mem['frequencyHz'] as num?)?.toDouble() ?? 50.0;
    final is3Ph = mem['isThreePhase'] as bool? ?? true;

    final out = PowerFactorEngine.calculate(
      PowerFactorInput(
        activePowerKw: pKw,
        existingPf: pf1,
        targetPf: pf2,
        voltageV: v,
        frequencyHz: f,
        isThreePhase: is3Ph,
      ),
      standardCode: standardCode,
    );

    final qcStr = PowerFactorEngine.roundTo(out.requiredCapacitorKvar, 1)
        .toStringAsFixed(1);
    final i1Str =
        PowerFactorEngine.roundTo(out.currentBeforeA, 1).toStringAsFixed(1);
    final i2Str =
        PowerFactorEngine.roundTo(out.currentAfterA, 1).toStringAsFixed(1);
    final redStr = PowerFactorEngine.roundTo(out.currentReductionPercent, 1)
        .toStringAsFixed(1);
    final cTotalRound = out.totalEquivalentCapacitanceMicroFarads.round();
    final cDeltaRound = out.deltaPerPhaseCapacitanceMicroFarads.round();

    final md = isAr
        ? '''### ⚡ تصميم بنك المكثفات لتحسين معامل القدرة (`IEC 60831-1`)

لرفع معامل القدرة لحمل فعال **`${pKw.toStringAsFixed(1)} kW`** من **`$pf1`** إلى **`$pf2`** عند **`${v.toInt()} V / ${f.toInt()} Hz` (${is3Ph ? '3Φ' : '1Φ'})**:

* **القدرة غير الفعالة المطلوبة حسابياً (\$Q_c\$):** **`$qcStr kVAR`**
  \$\$Q_c = P \\times (\\tan\\phi_1 - \\tan\\phi_2)\$\$
* **سعة بنك المكثفات القياسي الموصى به:** **`${out.recommendedBankStandardKvar} kVAR`** (مقسم على `${out.recommendedStepsCount}` مراحل أوتوماتيكية).
* **التيار المسحوب:** قبل `$i1Str A` ← بعد **`$i2Str A`** (انخفاض بنسبة **`-$redStr%`**).
* **القدرة الظاهرية:** قبل `${out.kvaBeforeRounded} kVA` ← بعد **`${out.kvaAfterRounded} kVA`**.
* **السعة المكافئة الإجمالية:** **`$cTotalRound µF`**${is3Ph ? ' (سعة كل فاز في توصيل دلتا Δ ≈ **`$cDeltaRound µF`**)' : ''}.'''
        : '''### ⚡ Capacitor Bank Sizing for Power Factor Correction (`IEC 60831-1`)

For an active load of **`${pKw.toStringAsFixed(1)} kW`** from **$pf1** to **$pf2** at **${v.toInt()} V / ${f.toInt()} Hz** (${is3Ph ? '3Φ' : '1Φ'}):

* **Required Reactive Power (\$Q_c\$):** **`$qcStr kVAR`**
* **Recommended Standard Bank:** **`${out.recommendedBankStandardKvar} kVAR`** (${out.recommendedStepsCount} automatic steps).
* **Line Current Reduction:** `$i1Str A` → **`$i2Str A`** (**`-$redStr%`**).
* **Apparent Power:** `${out.kvaBeforeRounded} kVA` → **`${out.kvaAfterRounded} kVA`**.
* **Total Equivalent Capacitance:** **`$cTotalRound µF`**${is3Ph ? ' (Delta Δ per-phase ≈ **`$cDeltaRound µF`**)' : ''}.''';

    return VoltAiExpertAnalysis(
      detectedDomain: 'electrical_expert',
      electricalSubSkill: 'power_factor',
      isElectricalQuery: true,
      updatedContextMemory: mem,
      deterministicResult: out.report,
      designClassificationAr: 'تصميم تعويض قدرة غير فعالة قياسي (IEC 60831-1)',
      designClassificationEn: 'Standard Reactive Power Compensation (IEC 60831-1)',
      markdownResponse: md,
      backendSystemAugmentation:
          'DETERMINISTIC_ENGINE_OUTPUT: PF Correction P=$pKw kW, V=$v V, f=$f Hz, PF1=$pf1, PF2=$pf2, Qc=${qcStr}kVAR, StandardBank=${out.recommendedBankStandardKvar}kVAR, CurrentBefore=${i1Str}A, CurrentAfter=${i2Str}A, kVA=${out.kvaBeforeRounded}->${out.kvaAfterRounded}, Ctotal=${cTotalRound}uF, CdeltaPhase=${cDeltaRound}uF.',
    );
  }

  static VoltAiExpertAnalysis _runEarthingExpert(
    String query,
    Map<String, dynamic> mem,
    bool isAr,
    String standardCode,
  ) {
    final rho = (mem['soilResistivity'] as num?)?.toDouble() ?? 100.0;
    final phaseMm2 = (mem['conductorMm2'] as num?)?.toDouble() ?? 35.0;
    final ifKa = (mem['faultCurrentKa'] as num?)?.toDouble() ?? 8.0;
    const rodLenM = 2.4;
    const rodDiaMm = 16.0;
    const rodsCount = 3;
    const rodSpacingM = 4.8; // 2 * L كمسافة قياسية موصى بها
    const clearingTimeSec = 0.2;
    const peKFactor = 143.0;
    const maxAllowedResOhm = 5.0;

    final out = EarthingCalcEngine.calculate(
      EarthingCalcInput(
        soilResistivityOhmM: rho,
        rodLengthM: rodLenM,
        rodDiameterMm: rodDiaMm,
        rodsCount: rodsCount,
        rodSpacingM: rodSpacingM,
        phaseConductorMm2: phaseMm2,
        earthFaultCurrentKa: ifKa,
        clearingTimeSec: clearingTimeSec,
        peKFactor: peKFactor,
        peInsulationLabel: 'Cu XLPE (IEC 60364-5-54)',
        maxAllowedResistanceOhm: maxAllowedResOhm,
        bodyWeight: EarthingBodyWeight.kg50,
      ),
      standardCode: standardCode,
    );

    final r1Str = EarthingCalcEngine.roundTo(out.singleRodResistanceOhm, 2)
        .toStringAsFixed(2);
    final reStr = EarthingCalcEngine.roundTo(out.totalEarthResistanceOhm, 2)
        .toStringAsFixed(2);
    final fIntStr =
        EarthingCalcEngine.roundTo(out.interferenceFactor, 3).toStringAsFixed(3);
    final peAdStr =
        EarthingCalcEngine.roundTo(out.minPeAdiabaticMm2, 2).toStringAsFixed(2);
    final peRecStr = out.recommendedPeTableMm2.toStringAsFixed(0);
    final vTouchStr =
        EarthingCalcEngine.roundTo(out.maxPermissibleTouchVoltageV, 1)
            .toStringAsFixed(1);
    final vStepStr =
        EarthingCalcEngine.roundTo(out.maxPermissibleStepVoltageV, 1)
            .toStringAsFixed(1);
    final gprStr = EarthingCalcEngine.roundTo(out.groundPotentialRiseV, 1)
        .toStringAsFixed(1);

    final md = isAr
        ? '''### 🌍 حسابات منظومة التأريض وموصل الوقاية PE (`IEC 60364-5-54 / IEEE Std 80`)

* **مقاومة القضيب الواحد (معادلة دوايت):** **`$r1Str Ω`** (عند \$\\rho = $rho \\text{ } \\Omega\\cdot\\text{m}\$، \$L = $rodLenM\\text{ m}\$، \$d = ${rodDiaMm.toInt()}\\text{ mm}\$).
* **المقاومة الكلية لبئر التأريض ($rodsCount قضبان بمسافة $rodSpacingM م، معامل تداخل `F = $fIntStr`):** **`$reStr Ω`** ${out.isResistanceCompliant ? "✅ (مطابق للحد \$\\le $maxAllowedResOhm\\Omega\$)" : "⚠️ (يتجاوز الحد \$5\\Omega\$ — يلزم زيادة القضبان أو طولها أو معالجة التربة)"}.
* **المقطع الحراري الأدنى لموصل PE (Adiabatic):** `$peAdStr mm²` (عند `I = $ifKa kA`, `t = $clearingTimeSec s`, `k = ${peKFactor.toInt()}`).
* **مقطع موصل التأريض القياسي الموصى به (\$PE\$):** **`$peRecStr mm²`** (الأكبر بين المعادلة الحرارية وجدول IEC 60364-5-54 لطور `${phaseMm2.toStringAsFixed(0)} mm²`).
* **حدود أمان IEEE Std 80 (لوزن 50 كجم، `t = $clearingTimeSec s`, `ρs = $rho Ω·m`):** حد جهد اللمس المسموح **`≤ $vTouchStr V`**، وحد جهد الخطوة المسموح **`≤ $vStepStr V`**.
* **جهد ارتفاع الأرض الفعلي (`GPR = I × Re`):** **`$gprStr V`** ${out.isGprWithinTouchLimit ? "✅ (ضمن حد اللمس المسموح)" : "🛑 (يتجاوز حد جهد اللمس المسموح وفق IEEE 80 — يلزم خفض Re أو زمن الفصل أو إجراء تحليل جهد شبكة تفصيلي)"}.'''
        : '''### 🌍 Earthing & Protective Conductor Sizing (`IEC 60364-5-54 / IEEE Std 80`)

* **Single Rod Resistance (Dwight Formula):** **`$r1Str Ω`** (\$\\rho = $rho \\text{ } \\Omega\\cdot\\text{m}\$, \$L = $rodLenM\\text{ m}\$, \$d = ${rodDiaMm.toInt()}\\text{ mm}\$).
* **Total Earth Resistance ($rodsCount rods @ $rodSpacingM m spacing, `F = $fIntStr`):** **`$reStr Ω`**.
* **Recommended PE Conductor Size:** **`$peRecStr mm²`** (Adiabatic min: `$peAdStr mm²` at `k=${peKFactor.toInt()}, t=${clearingTimeSec}s`; Phase: `${phaseMm2.toStringAsFixed(0)} mm²`).
* **IEEE Std 80 Permissible Limits (50 kg, `t = $clearingTimeSec s`, `ρs = $rho Ω·m`):** Touch **`≤ $vTouchStr V`** / Step **`≤ $vStepStr V`**.
* **Actual Ground Potential Rise (`GPR = I × Re`):** **`$gprStr V`** ${out.isGprWithinTouchLimit ? "✅ (Within Touch Limit)" : "🛑 (Exceeds IEEE 80 Touch Limit)"}.''';

    return VoltAiExpertAnalysis(
      detectedDomain: 'electrical_expert',
      electricalSubSkill: 'earthing_system',
      isElectricalQuery: true,
      updatedContextMemory: mem,
      deterministicResult: out.report,
      designClassificationAr: out.isOverallSafe
          ? 'مقاومة تأريض وجهد GPR ضمن الحدود الآمنة'
          : 'تحذير: يحتاج تحسين مقاومة التأريض أو مراجعة GPR',
      designClassificationEn: out.isOverallSafe
          ? 'Compliant Earth Resistance & GPR'
          : 'Warning: Enhance Earthing Resistance / Review GPR',
      markdownResponse: md,
      backendSystemAugmentation:
          'DETERMINISTIC_ENGINE_OUTPUT: Earthing R1=${r1Str}Ohm, Rtotal=${reStr}Ohm (F=$fIntStr, s=${rodSpacingM}m), PE=${peRecStr}mm2, VtouchMax=${vTouchStr}V, VstepMax=${vStepStr}V, GPR=${gprStr}V.',
    );
  }

  static VoltAiExpertAnalysis _runPlcAndControlExpert(
    String query,
    Map<String, dynamic> mem,
    bool isAr,
  ) {
    final q = normalizeDigits(query).toLowerCase();
    final maMatch = RegExp(r'(\d+(?:\.\d+)?)\s*ma').firstMatch(q);
    final signalMa =
        maMatch != null ? (double.tryParse(maMatch.group(1)!) ?? 12.0) : 12.0;
    final clampedMa = signalMa.clamp(4.0, 20.0);
    final normalizedRatio = (clampedMa - 4.0) / 16.0;
    final rawSiemensCount = (normalizedRatio * 27648).round();
    final scaledEngineeringVal = normalizedRatio * 100.0;

    final md = isAr
        ? '''### 🤖 خبير التحكم الصناعي وبرمجة PLC (`IEC 61131-3`)

#### 1. معادلة تحجيم الإشارات التماثلية الحتمية (`Analog Input Scaling 4–20mA`)
عند استقبال إشارة تيار **`${clampedMa.toStringAsFixed(2)} mA`** على مدخل تماثلي قياسي (`4–20 mA` / `0–27648 Raw Counts` كما في Siemens S7-1200/1500):
* **نسبة الإشارة المعيارية (\$NORM\\_X\$):** **`${(normalizedRatio * 100).toStringAsFixed(1)} %`**
* **القيمة الرقمية الخام في سجل الـ PLC (\$IW\$):** **`$rawSiemensCount`** (من أصل `27648`)
* **القيمة الفيزيائية المقابلة (لمدى قياس `0–100` وحدة):** **`${scaledEngineeringVal.toStringAsFixed(2)}`**

\$\$\\text{Scaled Value} = \\text{Min} + \\left( \\frac{I_{\\text{mA}} - 4}{16} \\right) \\times (\\text{Max} - \\text{Min})\$\$

#### 2. كود النص المهيكل القياسي (`IEC 61131-3 Structured Text / SCL`)
${_fence}pascal
// تحجيم مدخل تماثلي 4-20mA مع حماية انقطاع السلك (Wire-Break Alarm < 3.6mA)
#NormRatio := INT_TO_REAL(#Raw_AI_Channel) / 27648.0;
IF #Raw_AI_Channel < -4864 THEN
    #SensorFault_WireBreak := TRUE;
    #ProcessValue_Scaled := 0.0;
ELSE
    #SensorFault_WireBreak := FALSE;
    #ProcessValue_Scaled := #ScaleMin + (#NormRatio * (#ScaleMax - #ScaleMin));
END_IF;
$_fence

#### 3. قواعد الأمان في دوائر التحكم الصناعي (Industrial Control Interlocks)
* **الإيقاف الطارئ (`E-Stop`) والأوفرلود (`95-96`):** يجب توصيلها **كتلامسات مغلقة طبيعياً (`NC` - Normally Closed)** هاردويرياً بالتوالي قبل ملف الكونتاكتور، وليس برمجياً فقط، لضمان الفصل الآمن (`Fail-Safe`) عند انقطاع السلك.'''
        : '''### 🤖 PLC Programming & Industrial Control Expert (`IEC 61131-3`)

#### 1. Deterministic Analog Scaling (`4–20 mA` -> `0–27648 Raw`)
For an input current of **`${clampedMa.toStringAsFixed(2)} mA`**:
* **Normalized Signal (\$NORM\\_X\$):** **`${(normalizedRatio * 100).toStringAsFixed(1)} %`**
* **PLC Register Raw Count (\$IW\$):** **`$rawSiemensCount`** / `27648`
* **Scaled Engineering Value (`0–100` range):** **`${scaledEngineeringVal.toStringAsFixed(2)}`**

#### 2. IEC 61131-3 Structured Text (`SCL`) Implementation
${_fence}pascal
#NormRatio := INT_TO_REAL(#Raw_AI_Channel) / 27648.0;
IF #Raw_AI_Channel < -4864 THEN
    #SensorFault_WireBreak := TRUE;
ELSE
    #SensorFault_WireBreak := FALSE;
    #ProcessValue_Scaled := #ScaleMin + (#NormRatio * (#ScaleMax - #ScaleMin));
END_IF;
$_fence''';

    return VoltAiExpertAnalysis(
      detectedDomain: 'electrical_expert',
      electricalSubSkill: 'plc_and_control',
      isElectricalQuery: true,
      updatedContextMemory: mem,
      designClassificationAr: 'تحكم صناعي وبرمجة PLC (IEC 61131-3)',
      designClassificationEn: 'PLC & Industrial Control (IEC 61131-3)',
      citations: const [
        MessageSourceCitation(
          title: 'IEC 61131-3 Programmable Controllers',
          urlOrStandardCode: 'IEC 61131-3 / IEC 60204-1',
          snippet: 'Programming languages (Ladder, SCL/ST) and safety hardwired interlocks.',
        ),
      ],
      markdownResponse: md,
      backendSystemAugmentation:
          'DETERMINISTIC_PLC_ENGINE: Signal=${clampedMa}mA, Ratio=${(normalizedRatio * 100).toStringAsFixed(1)}%, RawCount=$rawSiemensCount/27648, Scaled0_100=${scaledEngineeringVal.toStringAsFixed(2)}. User Query: $query',
    );
  }

  static VoltAiExpertAnalysis _runTroubleshootingExpert(
    String query,
    Map<String, dynamic> mem,
    bool isAr,
  ) {
    final md = isAr
        ? '''### 🛠️ بروتوكول التشخيص الهندسي المنهجي للأعطال الكهربائية

> 🛑 **تحذير سلامة صارم (LOTO - Lockout/Tagout):** لا تقم بفك أو لمس أي موصلات حية؛ افصل التغذية وتأكد من غياب الجهد بجهاز فحص معاير قبل إجراء اختبارات المقاومة أو العزل.

| خطوة الفحص المنهجية | جهاز القياس المطلوب | القيمة القياسية المقبولة (`IEC 60364-6`) | تشخيص السبب الجذري المحتمل |
| :--- | :--- | :--- | :--- |
| **1. فحص توازن جهد المصدر** | `True-RMS Multimeter` | عدم اتزان الجهد \$\\le 2\\%\$ بين الفازات | سقوط فازة أو ارتخاء نقطة ربط مما يسبب سحب تيار عالٍ وفصل الأوفرلود |
| **2. اختبار مقاومة العزل (الكابل/المحرك)** | `Megger (500V / 1000V DC)` | \$\\ge 1.0 \\text{ M}\\Omega\$ للجهد المنخفض (يفضل \$> 50 \\text{ M}\\Omega\$ للمحركات) | انهيار عزل الملفات أو تسريب رطوبة للأرضي يسبب فصل قاطع `RCD / MCCB` |
| **3. قياس تيار الفازات الثلاثة تحت الحمل** | `Clamp Meter` | أقل من \$I_{FLC}\$ المسجل على لوحة المحرك | حمل ميكانيكي زائد على العمود، أو تلف رولمان البلي (Bearings)، أو خطأ توصيل ستار/دلتا |
| **4. فحص تيار التسريب الأرضي** | `Earth Leakage Clamp` | \$< 30\\% \\text{ من } I_{\\Delta n}\$ (مثلاً \$< 9\\text{ mA}\$ لقاطع \$30\\text{ mA}\$) | وجود فلاتر توافقيات (`VFD EMC Filters`) أو رطوبة في البواطات |

أخبرني بالأعراض الدقيقة التي تلاحظها (هل القاطع يفصل لحظياً عند التشغيل أم بعد دقائق؟ وهل توجد قراءة أمبير حالية؟) لأحدد لك نقطة العطل بدقة.'''
        : '''### 🛠️ Systematic Electrical Troubleshooting Protocol (`IEC 60364-6`)

> 🛑 **Strict Safety Warning (LOTO):** Never work on live energized parts without proper Lockout/Tagout verification.

| Diagnostic Step | Instrument | Standard Acceptable Limit | Root Cause Indication |
| :--- | :--- | :--- | :--- |
| **1. Supply Voltage Balance** | `True-RMS Multimeter` | Voltage unbalance \$\\le 2\\%\$ | Single-phasing or loose terminal causing thermal trip |
| **2. Insulation Resistance** | `Megger (500V/1000V DC)` | \$\\ge 1.0 \\text{ M}\\Omega\$ (`IEC 60364-6`) | Earth fault or moisture causing instantaneous breaker/RCD trip |
| **3. Running Line Currents** | `Clamp Meter` | \$\\le I_{FLC}\$ on Nameplate | Mechanical jamming, bearing wear, or wrong Y/Δ connection |''';

    return VoltAiExpertAnalysis(
      detectedDomain: 'electrical_expert',
      electricalSubSkill: 'troubleshooting',
      isElectricalQuery: true,
      updatedContextMemory: mem,
      designClassificationAr: 'بروتوكول تشخيص أعطال آمن (IEC 60364-6)',
      designClassificationEn: 'Safe Diagnostic Protocol (IEC 60364-6)',
      markdownResponse: md,
      backendSystemAugmentation:
          'ELECTRICAL_TROUBLESHOOTING_CONTEXT: Enforce LOTO safety rules. Provide step-by-step root-cause analysis for query: $query',
    );
  }

  static VoltAiExpertAnalysis _runDrawingAndLadderExpert(
    String query,
    Map<String, dynamic> mem,
    bool isAr,
    List<ChatAttachment> attachments,
  ) {
    final attachmentNote = attachments.isNotEmpty
        ? (isAr
            ? '\n* **الملفات المرفقة قيد التحليل:** `${attachments.map((a) => "${a.fileName} (${a.formattedSize})").join(", ")}`'
            : '\n* **Attached Files under Analysis:** `${attachments.map((a) => "${a.fileName} (${a.formattedSize})").join(", ")}`')
        : '';

    final md = isAr
        ? '''### 📐 تحليل المخططات الكهربائية ومنطق السلم (`IEC 60617 / IEC 61131-3`)$attachmentNote

| الرمز / العنصر في المخطط | الوظيفة الهندسية في دائرة القوى والتحكم | نقاط المراجعة الفنية |
| :--- | :--- | :--- |
| **`Q / QF` (Circuit Breaker)** | قاطع حماية رئيسي أو فرعي ضد زيادة التيار والقصر (\$I_n / \$I_{cu}\$) | التحقق من توافق منحنى الفصل (`B / C / D`) مع طبيعة الحمل |
| **`KM1 / KM2` (Contactor)** | كونتاكتور تشغيل رئيسي + تلامس مساعد مفتوح (`13-14 NO`) للاستمرارية (`Latching`) | وجود إنترلوك ميكانيكي وكهربائي (`21-22 NC`) بين الكونتاكتورات المتعاكسة |
| **`F1 / FR` (Thermal Overload)** | ريلاي حماية حرارية؛ تلامس مغلق (`95-96 NC`) يفصل دائرة التحكم، ومفتوح (`97-98 NO`) للمبة العطل | يضبط على تيار الحمل الكامل \$I_{FLC}\$ (أو \$0.58 \\times I_{FLC}\$ داخل الدلتا) |
| **`S0 / Stop` & `S1 / Start`** | `S0` نقطة مغلقة (`NC`) للإيقاف، و `S1` نقطة مفتوحة (`NO`) للبدء بالتوازي مع نقطة التعويض (`13-14`) | في الـ PLC: حتى لو كان زر الإيقاف `NC` بالخارج، يُفحص في الـ Ladder حسب حالة الدخل الفعلية |

> 💡 **ملاحظة دقة البيانات:** إذا قمت بإرفاق صورة مخطط أو ملف PDF، سيقوم محرك الرؤية باستخراج الرموز والقيم المقروءة وتوضيح أي أرقام غير واضحة في الرسم قبل إعطاء التوصية.'''
        : '''### 📐 Electrical Schematic & Ladder Logic Analysis (`IEC 60617 / IEC 61131-3`)$attachmentNote

| Symbol / Element | Engineering Function | Review Checkpoints |
| :--- | :--- | :--- |
| **`Q / QF` (Breaker)** | Thermal-magnetic overload and short-circuit protection | Check breaking capacity (\$I_{cu}\$) and curve (`B/C/D`) |
| **`KM` (Contactor + `13-14 NO`)** | Power switching + Seal-in (Latching) auxiliary contact | Verify NC (`21-22`) electrical & mechanical interlocks |
| **`FR` (`95-96 NC` Overload)** | Series thermal trip contact in control circuit | Set to motor rated \$I_{FLC}\$ |''';

    return VoltAiExpertAnalysis(
      detectedDomain: 'electrical_expert',
      electricalSubSkill: 'drawing_and_ladder',
      isElectricalQuery: true,
      updatedContextMemory: mem,
      designClassificationAr: 'تحليل مخططات ورموز قياسية (IEC 60617)',
      designClassificationEn: 'Schematic & Ladder Analysis (IEC 60617)',
      markdownResponse: md,
      backendSystemAugmentation:
          'SCHEMATIC_AND_LADDER_CONTEXT: Analyze symbols per IEC 60617 and Ladder logic per IEC 61131-3. Explicitly state any unclear or unconfirmed values in uploaded drawings.',
    );
  }

  static VoltAiExpertAnalysis _runCoreDeterministicRouterWithMemory({
    required String skill,
    required String query,
    required Map<String, dynamic> mem,
    required bool isAr,
    required String standardCode,
  }) {
    final enrichedParts = <String>[query];
    final qLower = normalizeDigits(query).toLowerCase();

    if (!qLower.contains('kw') &&
        !qLower.contains('كيلو') &&
        !qLower.contains('أمبير') &&
        !qLower.contains('امبير') &&
        !qLower.contains(' a')) {
      if (mem['powerKw'] != null) {
        enrichedParts.add('${mem['powerKw']} kW');
      } else if (mem['currentA'] != null) {
        enrichedParts.add('${mem['currentA']} A');
      }
    }
    if (!qLower.contains('متر') &&
        !qLower.contains(' m') &&
        mem['lengthM'] != null) {
      enrichedParts.add('${mem['lengthM']} متر');
    }

    final enrichedQuery = enrichedParts.join(' ');

    final legacyMsg = VoltAiDeterministicRouter.processEngineeringQuery(
      query: enrichedQuery,
      isAr: isAr,
      activeStandard: standardCode,
    );

    return VoltAiExpertAnalysis(
      detectedDomain: 'electrical_expert',
      electricalSubSkill: skill,
      isElectricalQuery: true,
      updatedContextMemory: mem,
      deterministicResult: legacyMsg.engineResult,
      designClassificationAr: legacyMsg.designClassificationAr,
      designClassificationEn: legacyMsg.designClassificationEn,
      missingDataPrompts: legacyMsg.missingDataPrompts,
      citations: [
        MessageSourceCitation(
          title: 'Standard Reference: $standardCode',
          urlOrStandardCode: standardCode,
          snippet: 'Verified by VOLT Deterministic Electrical Calculation Engine.',
        ),
      ],
      markdownResponse: legacyMsg.summaryText,
      backendSystemAugmentation:
          'DETERMINISTIC_ENGINE_VERIFIED_RESULT: ${legacyMsg.summaryText.replaceAll('\n', ' ')}',
    );
  }

  static VoltAiExpertAnalysis _buildMultiDomainResponse({
    required String domain,
    required String query,
    required Map<String, dynamic> mem,
    required bool isAr,
    required List<ChatAttachment> attachments,
  }) {
    mem['lastGeneralDomain'] = domain;

    String domainBadgeAr;
    String domainBadgeEn;
    switch (domain) {
      case 'coding_tech':
        domainBadgeAr = 'البرمجة وتطوير الأنظمة والتكنولوجيا';
        domainBadgeEn = 'Software Engineering & Technology';
        break;
      case 'science_math':
        domainBadgeAr = 'العلوم والرياضيات والتحليل الكمي';
        domainBadgeEn = 'Science, Mathematics & Analytics';
        break;
      case 'business_mgmt':
        domainBadgeAr = 'الأعمال والإدارة ودراسات الجدوى';
        domainBadgeEn = 'Business, Management & Strategy';
        break;
      case 'education_training':
        domainBadgeAr = 'التعليم والتدريب وتبسيط المفاهيم';
        domainBadgeEn = 'Education & Concept Simplification';
        break;
      case 'document_vision':
        domainBadgeAr = 'تحليل المستندات والصور والملفات';
        domainBadgeEn = 'Document & Vision Intelligence';
        break;
      default:
        domainBadgeAr = 'المساعد الذكي الشامل متعدد المجالات';
        domainBadgeEn = 'General Multi-Domain AI Assistant';
    }

    final fallbackMd = _generateIntelligentLocalMultiDomainReply(
      domain: domain,
      query: query,
      isAr: isAr,
      attachments: attachments,
    );

    return VoltAiExpertAnalysis(
      detectedDomain: domain,
      electricalSubSkill: null,
      isElectricalQuery: false,
      updatedContextMemory: mem,
      designClassificationAr: domainBadgeAr,
      designClassificationEn: domainBadgeEn,
      markdownResponse: fallbackMd,
      backendSystemAugmentation:
          'MULTI_DOMAIN_MODE ($domain): Answer the user thoroughly, accurately, and clearly using Markdown formatting, tables, and code blocks where helpful. Retain conversation context: ${mem.toString()}',
    );
  }

  static String _generateIntelligentLocalMultiDomainReply({
    required String domain,
    required String query,
    required bool isAr,
    required List<ChatAttachment> attachments,
  }) {
    if (attachments.isNotEmpty) {
      final filesInfo = attachments
          .map((a) => '- **`${a.fileName}`** (${a.type.name}, ${a.formattedSize})')
          .join('\n');
      return isAr
          ? '''### 📄 تحليل الملفات والمرفقات المرفوعة

تم استلام المرفقات التالية بنجاح:
$filesInfo

${attachments.first.extractedText != null ? "**النص المستخرج من الملف:**\n> ${attachments.first.extractedText}\n" : ""}
* تم استلام الملف. لا يُعد ذلك تحليلاً بصرياً كاملاً؛ يلزم اتصال **Volt AI Backend** ومحرك قراءة المستندات والرؤية الحاسوبية (`Vision & PDF Parser`) لتحليل محتواه والإجابة عن سؤالك: *"$query"* مع تمييز أي بيانات غير واضحة في المستند.'''
          : '''### 📄 Uploaded File & Attachment Analysis

Received attachments:
$filesInfo

The file was received, but this local fallback has not performed visual/PDF analysis. Connect the Vision/PDF backend for analysis regarding your query: *"$query"*.''';
    }

    switch (domain) {
      case 'coding_tech':
        return isAr
            ? '''### 💻 المساعد البرمجي والتقني (`Software & Architecture`)

بخصوص سؤالك البرمجي/التقني: **"$query"**

إليك هيكلة الحل وأفضل الممارسات الهندسية (`Clean Architecture & Best Practices`):

1. **تحليل المتطلبات والبنية:**
   * فصل طبقة واجهة المستخدم (`Presentation`) عن منطق الأعمال (`Domain`) وطبقة البيانات (`Data / API`).
2. **نموذج كود تطبيقي نظيف:**
${_fence}dart
Future<T?> executeSafely<T>(Future<T> Function() action) async {
  try {
    return await action();
  } catch (error) {
    return null;
  }
}
$_fence
3. **نصيحة الأداء والاختبار:**
   * تأكد من كتابة اختبارات الوحدات (`Unit Tests`) للتحقق من الحالات الحدية (`Edge Cases`).'''
            : '''### 💻 Software Engineering & Tech Assistant

Regarding your technical query: **"$query"**

1. **Architecture Principle:** Separate `Presentation`, `Domain`, and `Data` layers cleanly.
2. **Implementation Pattern:** Use strongly typed models and structured error handling.''';

      case 'science_math':
        return isAr
            ? '''### 📐 التحليل العلمي والرياضي

بخصوص سؤالك: **"$query"**

* **المنهجية العلمية:**
  1. تحديد المتغيرات المعطاة والثوابت الفيزيائية أو الرياضية.
  2. تطبيق القانون الأساسي خطوة بخطوة مع توحيد الوحدات القياسية (`SI Units`).
  3. التحقق من منطقية النتيجة النهائية.'''
            : '''### 📐 Science & Mathematics Analysis

Regarding: **"$query"**
Provide the specific parameters or equation for step-by-step analytical derivation.''';

      case 'business_mgmt':
        return isAr
            ? '''### 📊 استشارات الأعمال والإدارة ودراسات الجدوى

بخصوص استفسارك: **"$query"**

| المحور الإداري / المالي | العناصر الأساسية للتحليل |
| :--- | :--- |
| **1. التكاليف الرأسمالية والتشغيلية (`CAPEX & OPEX`)** | حصر تكاليف التأسيس، المعدات، الإيجار، والرواتب الشهرية الثابتة والمتغيرة |
| **2. نقطة التعادل (`Break-Even Point`)** | \$\\text{BEP} = \\frac{\\text{Fixed Costs}}{\\text{Unit Price} - \\text{Variable Cost per Unit}}\$ |
| **3. إدارة المخاطر والتسعير** | وضع هامش أمان تشغيلي ومقارنة القيمة المضافة بالسوق المستهدف |'''
            : '''### 📊 Business, Management & Feasibility

Regarding: **"$query"**
Share your target budget or operational figures to compute break-even and ROI metrics.''';

      default:
        return isAr
            ? '''### 🤖 مساعد Volt AI الشامل متعدد المجالات

أهلاً بك! بخصوص سؤالك: **"$query"**

أنا **Volt AI**، مساعدك الذكي المتكامل:
* **في المجالات العامة، البرمجة، العلوم، الإدارة، وتحليل الملفات:** أساعدك في فهم الموضوع وتنظيم خطوات الحل. للحصول على إجابات مخصصة ومحدثة يجب أن يكون Volt AI Backend متصلاً.
* **في الهندسة الكهربائية والتحكم الصناعي:** أقوم بتشغيل **المحرك الحسابي الحتمي (`Deterministic Electrical Engine`)** لحساب الكابلات، القواطع، المحركات، المحولات، معامل القدرة، التأريض، والـ PLC باستخدام محركات حسابية برمجية، مع ضرورة مراجعة المدخلات والمعايير قبل التنفيذ.'''
            : '''### 🤖 Volt AI — Multi-Domain & Electrical Engineering Assistant

Regarding your message: **"$query"**

I assist across **all general, programming, scientific, business, and educational topics**, and can use the deterministic electrical calculation engine when the required inputs and backend services are available.''';
    }
  }

  static bool _containsAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }
}
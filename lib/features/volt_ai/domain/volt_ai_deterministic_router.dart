import '../../../engineering_engine/calculators/cable_sizing_engine.dart';
import '../../../engineering_engine/calculators/motor_calc_engine.dart';
import '../../../engineering_engine/calculators/power_factor_engine.dart';
import '../../../engineering_engine/models/calculation_result.dart';
import '../../../engineering_engine/calculators/general_electrical_calc.dart';
class VoltAiResponseMessage {
  final bool isUser;
  final String summaryText;
  final List<String> missingDataPrompts;
  final CalculationResult? engineResult;
  final String? designClassificationAr;
  final String? designClassificationEn;
  final DateTime timestamp;

  const VoltAiResponseMessage({
    required this.isUser,
    required this.summaryText,
    this.missingDataPrompts = const [],
    this.engineResult,
    this.designClassificationAr,
    this.designClassificationEn,
    required this.timestamp,
  });
}

class VoltAiDeterministicRouter {
  VoltAiDeterministicRouter._();

  // استخراج جميع الأرقام من سؤال المستخدم (يدعم الأرقام العربية والإنجليزية)
  static List<double> _extractNumbers(String input) {
    final normalized = input
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9');

    final reg = RegExp(r'(\d+(\.\d+)?)');
    return reg
        .allMatches(normalized)
        .map((m) => double.tryParse(m.group(0) ?? '') ?? 0.0)
        .where((v) => v > 0)
        .toList();
  }

  static VoltAiResponseMessage processEngineeringQuery({
    required String query,
    required bool isAr,
    required String activeStandard,
  }) {
    final q = query.toLowerCase();
    final nums = _extractNumbers(q);

    // =========================================================================
    // 1. استفسارات المحركات الكهربائية (مثال: عندي موتور 30 كيلو وات، احسب التيار)
    // =========================================================================
    if (q.contains('موتور') ||
        q.contains('محرك') ||
        q.contains('motor') ||
        q.contains('حصان') ||
        q.contains('hp')) {
      if (q.contains('يفصل') || q.contains('trip') || q.contains('قاطع المحرك')) {
        return _buildMotorBreakerTripResponse(isAr, activeStandard);
      }

      if (nums.isEmpty) {
        return VoltAiResponseMessage(
          isUser: false,
          timestamp: DateTime.now(),
          summaryText: isAr
              ? 'لحساب تيار المحرك ومهمات البدء بدقة، يرجى تزويدي بالبيانات الناقصة التالية:'
              : 'To calculate motor current and starter sizing accurately, please provide the missing parameters:',
          missingDataPrompts: isAr
              ? [
                  'قدرة المحرك بالكيلوواط (kW) أو الحصان (HP).',
                  'جهد التشغيل (مثال: 400V ثلاثي الطور أو 230V أحادي الطور).',
                  'طريقة البدء المطلوبة (DOL مباشر، أو Star-Delta، أو VFD).',
                ]
              : [
                  'Motor rated power in kW or HP.',
                  'Operating voltage (e.g., 400V 3-Phase or 230V 1-Phase).',
                  'Starting method (DOL, Star-Delta, or VFD).',
                ],
        );
      }

      final powerVal = nums.first;
      final isHp = q.contains('حصان') || q.contains('hp');
      final voltage = nums.length > 1 && nums[1] >= 200 ? nums[1] : 400.0;

      final motorOut = MotorCalcEngine.calculate(
        MotorCalcInput(
          powerValue: powerVal,
          isPowerInHp: isHp,
          voltageV: voltage,
          efficiencyPercent: 93.0,
          powerFactor: 0.86,
        ),
        standardCode: activeStandard,
      );

      final enrichedResult = CalculationResult(
        isSuccess: true,
        metrics: [
          OutputMetric(
            symbol: 'I_FLC',
            labelAr: 'تيار الحمل الكامل',
            labelEn: 'Full Load Current',
            value: motorOut.fullLoadCurrentA,
            unit: 'A',
          ),
          OutputMetric(
            symbol: 'I_start',
            labelAr: 'تيار البدء (Y/Δ)',
            labelEn: 'Starting Current (Y/Δ)',
            value: motorOut.startingCurrentA,
            unit: 'A',
          ),
          OutputMetric(
            symbol: 'CB',
            labelAr: 'القاطع المبدئي المقترح',
            labelEn: 'Suggested Breaker',
            value: motorOut.recommendedBreakerA.toDouble(),
            unit: 'A',
          ),
          OutputMetric(
            symbol: 'Torque',
            labelAr: 'العزم المقنن',
            labelEn: 'Rated Torque',
            value: motorOut.ratedTorqueNm,
            unit: 'N·m',
          ),
        ],
        steps: motorOut.report.steps,
        assumptions: [
          Assumption(
            parameter: 'Voltage & Power Factor',
            assumedValue: 'V = ${voltage.toInt()}V (3Φ), PF = 0.86, η = 93%',
            reasonAr:
                'تم افتراض قيم قياسية لمحرك ثلاثي الطور IE3 لعدم ذكر بيانات لوحة المحرك الكاملة.',
            reasonEn:
                'Assumed standard 3-Phase IE3 motor values since nameplate PF and efficiency were not specified.',
          ),
        ],
        warningsAr: motorOut.report.warningsAr,
        warningsEn: motorOut.report.warningsEn,
        standardRef: 'IEC 60034-1 / $activeStandard',
        confidenceLevel: ConfidenceLevel.estimate,
      );

      return VoltAiResponseMessage(
        isUser: false,
        timestamp: DateTime.now(),
        summaryText: isAr
            ? 'تم استدعاء محرك حسابات المحركات (`MotorCalcEngine`) لمحرك بقدرة $powerVal ${isHp ? "HP" : "kW"} على جهد ${voltage.toInt()}V:\n'
                '• تيار الحمل الكامل (FLC) = ${motorOut.fullLoadCurrentA.toStringAsFixed(2)} أمبير.\n'
                '• القاطع الفرعي المقترح = ${motorOut.recommendedBreakerA} أمبير، وضبط الأوفرلود في حالة التوصيل المباشر = ${motorOut.fullLoadCurrentA.toStringAsFixed(1)} أمبير (أو ${motorOut.overloadRelaySettingA.toStringAsFixed(1)} أمبير داخل الدلتا).'
            : 'Calculated via deterministic `MotorCalcEngine` for a $powerVal ${isHp ? "HP" : "kW"} motor at ${voltage.toInt()}V:\n'
                '• Full Load Current (FLC) = ${motorOut.fullLoadCurrentA.toStringAsFixed(2)} A.\n'
                '• Suggested Breaker = ${motorOut.recommendedBreakerA} A, Thermal Overload = ${motorOut.fullLoadCurrentA.toStringAsFixed(1)} A.',
        engineResult: enrichedResult,
        designClassificationAr:
            'حساب تقديري أولي (يعتمد على افتراض الكفاءة 93% ومعامل القدرة 0.86 - يجب مطابقة لوحة المحرك Nameplate للاعتماد النهائي).',
        designClassificationEn:
            'Preliminary Estimate (Based on assumed η=93%, PF=0.86 - Verify motor nameplate for final approved design).',
      );
    }

    // =========================================================================
    // 2. استفسارات مقاطع الكابلات وهبوط الجهد (مثال: حمل 100 أمبير والمسافة 80 متر)
    // =========================================================================
    if (q.contains('كابل') ||
        q.contains('مقطع') ||
        q.contains('cable') ||
        q.contains('متر') ||
        q.contains('هبوط')) {
      if (nums.length < 2) {
        return VoltAiResponseMessage(
          isUser: false,
          timestamp: DateTime.now(),
          summaryText: isAr
              ? 'لاختيار مقطع الكابل والتحقق من هبوط الجهد بدقة هندسية، أحتاج إلى البيانات الناقصة التالية:'
              : 'To size the cable and verify voltage drop accurately, please provide the missing data:',
          missingDataPrompts: isAr
              ? [
                  'تيار الحمل بالأمبير (A) أو قدرة الحمل بالكيلوواط (kW).',
                  'طول مسار الكابل بالمتر (m).',
                  'طريقة التركيب (حامل كابلات، مواسير، مدفون) ودرجة الحرارة المحيطة (°C).',
                ]
              : [
                  'Load current in Amps (A) or Power in kW.',
                  'Cable route length in meters (m).',
                  'Installation method and ambient temperature (°C).',
                ],
        );
      }

      final currentA = nums[0];
      final lengthM = nums[1];

      final cableOut = CableSizingEngine.sizeCable(
        CableSizingInput(
          systemType: CircuitSystemType.threePhaseAc,
          loadCurrentA: currentA,
          cableLengthM: lengthM,
          voltageV: 400.0,
          ambientTempC: 40.0,
          groupedCircuitsCount: 1,
          material: ConductorMaterial.copper,
          insulation: CableInsulation.xlpe90C,
          coreConfig: CableCoreConfig.multiCore,
          isArmored: true,
          installMethod: InstallationMethod.cableTrayE,
          powerFactor: 0.85,
          frequencyHz: 50.0,
          maxVoltageDropPercent: 3.0,
          prospectiveIscKa: 10.0,
          faultClearingTimeSec: 0.2,
        ),
        standardCode: activeStandard,
      );

      final enrichedCableResult = CalculationResult(
        isSuccess: true,
        metrics: [
          OutputMetric(
            symbol: 'S_rec',
            labelAr: 'المقطع القياسي الموصى به',
            labelEn: 'Recommended Cable Size',
            value: cableOut.recommendedSizeMm2,
            unit: 'mm²',
          ),
          OutputMetric(
            symbol: 'Iz',
            labelAr: 'سعة الكابل بعد التصحيح',
            labelEn: 'Derated Ampacity (Iz)',
            value: cableOut.deratedAmpacityIz,
            unit: 'A',
          ),
          OutputMetric(
            symbol: 'ΔV%',
            labelAr: 'نسبة هبوط الجهد',
            labelEn: 'Voltage Drop %',
            value: cableOut.voltageDropDetails.dropPercent,
            unit: '%',
          ),
          OutputMetric(
            symbol: 'ΔV',
            labelAr: 'هبوط الجهد بالفولت',
            labelEn: 'Voltage Drop (V)',
            value: cableOut.voltageDropDetails.dropVolts,
            unit: 'V',
          ),
        ],
        steps: cableOut.report.steps,
        assumptions: const [
          Assumption(
            parameter: 'Installation & Ambient Conditions',
            assumedValue:
                'Cu / XLPE 90°C, 3Φ 400V, Ambient = 40°C (Ca=0.91), Method E, Max ΔV = 3%',
            reasonAr:
                'تم افتراض كابل نحاس معزول بـ XLPE في حرارة 40°C لعدم تحديد طريقة التمديد والتجميع في السؤال.',
            reasonEn:
                'Assumed Copper XLPE at 40°C on perforated tray (Method E) and 3% max voltage drop.',
          ),
        ],
        warningsAr: [
          'تنبيه أمان: لا يُعتمد هذا المقطع كتصميم نهائي إلا بعد مراجعة معامل التجميع (Grouping Factor) وتيار القصر الفعلي عند اللوحة.',
        ],
        warningsEn: [
          'Safety Notice: Do not finalize this cable size without verifying actual circuit grouping and upstream short-circuit level.',
        ],
        standardRef: '$activeStandard (IEC 60364-5-52)',
        confidenceLevel: ConfidenceLevel.estimate,
      );

      return VoltAiResponseMessage(
        isUser: false,
        timestamp: DateTime.now(),
        summaryText: isAr
            ? 'بناءً على محرك حساب الكابلات (`CableSizingEngine`) لحمل ${currentA.toStringAsFixed(0)} أمبير ومسافة ${lengthM.toStringAsFixed(0)} متر:\n'
                '• المقطع القياسي المناسب هو: **${cableOut.recommendedSizeMm2} mm² (نحاس XLPE)**.\n'
                '• سبب الاختيار: ${cableOut.selectionGoverningReasonAr}\n'
                '• السعة الفعلية للكابل بعد التصحيح (Iz) = ${cableOut.deratedAmpacityIz.toStringAsFixed(1)} A، وهبوط الجهد = ${cableOut.voltageDropDetails.dropPercent.toStringAsFixed(2)}% (${cableOut.voltageDropDetails.dropVolts.toStringAsFixed(2)} V).'
            : 'Calculated via `CableSizingEngine` for ${currentA.toStringAsFixed(0)} A over ${lengthM.toStringAsFixed(0)} m:\n'
                '• Recommended Size: **${cableOut.recommendedSizeMm2} mm² (Cu / XLPE)**.\n'
                '• Governing Factor: ${cableOut.selectionGoverningReasonEn}\n'
                '• Derated Ampacity (Iz) = ${cableOut.deratedAmpacityIz.toStringAsFixed(1)} A, Voltage Drop = ${cableOut.voltageDropDetails.dropPercent.toStringAsFixed(2)}%.',
        engineResult: enrichedCableResult,
        designClassificationAr:
            'حساب تقديري مشروط (يتحول إلى تصميم معتمد بعد إدخال طريقة التمديد الدقيقة وعدد الكابلات المتجاورة في قسم الكابلات).',
        designClassificationEn:
            'Conditional Estimate (Verify exact grouping and installation method for final sign-off).',
      );
    }

    // =========================================================================
    // 3. استفسارات توزيع الأحمال وموازنة الفازات (مثال: عندي لوحة توزيع 3 فاز، كيف أوزع الأحمال؟)
    // =========================================================================
    if (q.contains('توزيع') ||
        q.contains('لوحة') ||
        q.contains('فاز') ||
        q.contains('اتزان') ||
        q.contains('balance')) {
      return VoltAiResponseMessage(
        isUser: false,
        timestamp: DateTime.now(),
        summaryText: isAr
            ? 'لتوزيع الأحمال في لوحة ثلاثية الطور (R / Y / B) بشكل هندسي متزن وفق الكود ($activeStandard):\n\n'
                '1. **الأحمال ثلاثية الطور (3Φ):** مثل التكييف المركزي والمحركات توصل مباشرة على الفازات الثلاث (R-Y-B) لأنها متزنة بطبيعتها.\n'
                '2. **الأحمال أحادية الطور (1Φ):** ترتب تنازلياً من الأكبر قدرة (مثل السخانات والمكيفات الاسبليت) إلى الأصغر (الإنارة والمآخذ)، وتوزع بالتناوب على الفازات الثلاث بحيث تتساوى مجموع تيارات (IR ≈ IY ≈ IB).\n'
                '3. **شرط الاتزان القياسي:** يجب ألا تتجاوز نسبة عدم الاتزان بين الفازات **10%** لتجنب مرور تيار عالٍ في خط التعادل (Neutral):\n'
                '   `Unbalance % = [ Max(|IR - Iavg|, |IY - Iavg|, |IB - Iavg|) / Iavg ] × 100`\n'
                '4. **التطبيق العملي:** يمكنك فتح قسم **"توزيع الأحمال واللوحات"** في التطبيق والضغط على زر **"إعادة توزيع الفازات تلقائياً"** ليقوم المحرك بموازنتها وتصدير جدول الأحمال PDF/Excel.'
            : 'To balance loads across a 3-Phase Distribution Board (R / Y / B) per $activeStandard:\n\n'
                '1. **3-Phase Loads:** Connect directly across R-Y-B (naturally balanced).\n'
                '2. **Single-Phase Loads:** Sort descending by demand kW and allocate iteratively to the phase with the lowest cumulative load.\n'
                '3. **Compliance Limit:** Keep phase current unbalance **≤ 10%** using:\n'
                '   `Unbalance % = [ Max(|IR - Iavg|, |IY - Iavg|, |IB - Iavg|) / Iavg ] × 100`',
        designClassificationAr: 'منهجية تصميم قياسية (IEC 60364-1 / BS 7671).',
        designClassificationEn: 'Standard Engineering Methodology (IEC 60364-1 / BS 7671).',
      );
    }

    // =========================================================================
    // 4. استفسارات تحسين معامل القدرة (مثال: كيف أحسن معامل القدرة؟)
    // =========================================================================
    if (q.contains('معامل القدرة') ||
        q.contains('مكثف') ||
        q.contains('power factor') ||
        q.contains('kvar')) {
      final pKw = nums.isNotEmpty ? nums.first : 200.0;
      const assumedPf1 = 0.75;
      const assumedPf2 = 0.95;
      const assumedVoltageV = 400.0;
      const assumedFreqHz = 50.0;

      final pfOut = PowerFactorEngine.calculate(
        PowerFactorInput(
          activePowerKw: pKw,
          existingPf: assumedPf1,
          targetPf: assumedPf2,
          voltageV: assumedVoltageV,
          frequencyHz: assumedFreqHz,
          isThreePhase: true,
        ),
        standardCode: activeStandard,
      );

      final qcRounded = PowerFactorEngine.roundTo(pfOut.requiredCapacitorKvar, 1);
      final redRounded = PowerFactorEngine.roundTo(pfOut.currentReductionPercent, 1);

      final enrichedPf = CalculationResult(
        isSuccess: pfOut.report.isSuccess,
        metrics: [
          OutputMetric(
            symbol: 'Qc',
            labelAr: 'سعة المكثفات المطلوبة',
            labelEn: 'Required Capacitor kVAR',
            value: qcRounded,
            unit: 'kVAR',
          ),
          OutputMetric(
            symbol: 'Bank',
            labelAr: 'البنك القياسي المقترح',
            labelEn: 'Standard Bank Rating',
            value: pfOut.recommendedBankStandardKvar.toDouble(),
            unit: 'kVAR',
          ),
          OutputMetric(
            symbol: 'ΔI%',
            labelAr: 'نسبة خفض التيار المسحوب',
            labelEn: 'Current Reduction %',
            value: redRounded,
            unit: '%',
          ),
          OutputMetric(
            symbol: 'C_delta_ph',
            labelAr: 'سعة كل فاز (دلتا Δ)',
            labelEn: 'Delta Per-Phase Capacitance',
            value: pfOut.deltaPerPhaseCapacitanceMicroFarads.round().toDouble(),
            unit: 'µF',
          ),
        ],
        steps: pfOut.report.steps,
        assumptions: [
          Assumption(
            parameter: 'Active Power, PF & Supply / القدرة والنظام',
            assumedValue:
                'P = ${pKw.toStringAsFixed(0)} kW, PF1 = $assumedPf1 → PF2 = $assumedPf2, 3Φ 400 V / 50 Hz',
            reasonAr: nums.isNotEmpty
                ? 'تم استخدام القدرة المدخلة مع افتراض PF1=0.75 وPF2=0.95 وشبكة 400V / 50Hz ثلاثية الطور لعدم ذكرها في السؤال.'
                : 'مثال تطبيقي مباشر لمعادلة التعويض التفاعلي على شبكة 400V / 50Hz ثلاثية الطور.',
            reasonEn: nums.isNotEmpty
                ? 'Applied entered power with assumed PF1=0.75 → PF2=0.95 and 3Φ 400V / 50Hz supply.'
                : 'Illustrative reactive compensation example on a 3Φ 400V / 50Hz network.',
          ),
        ],
        warningsAr: pfOut.report.warningsAr,
        warningsEn: pfOut.report.warningsEn,
        structuredWarnings: pfOut.report.structuredWarnings,
        standardRef: 'IEC 60831-1 / IEEE Std 18',
        confidenceLevel: ConfidenceLevel.estimate,
      );

      return VoltAiResponseMessage(
        isUser: false,
        timestamp: DateTime.now(),
        summaryText: isAr
            ? 'يتم تحسين معامل القدرة (Power Factor Correction) بتركيب **بنك مكثفات أوتوماتيكي (Automatic Capacitor Bank)** بالتوازي مع اللوحة الرئيسية لتعويض القدرة غير الفعالة (kVAR) التي تستهلكها المحركات والأحمال الحثية.\n'
                '• المعادلة الهندسية: `Qc (kVAR) = P (kW) × (tan φ1 - tan φ2)`\n'
                '• تطبيق رقمي لحمل ${pKw.toStringAsFixed(0)} kW (لرفع PF من $assumedPf1 إلى $assumedPf2 على 400V / 50Hz): تحتاج إلى **${qcRounded.toStringAsFixed(1)} kVAR** (بنك قياسي **${pfOut.recommendedBankStandardKvar} kVAR**)، مما يخفض التيار المسحوب بنسبة **${redRounded.toStringAsFixed(1)}%** والقدرة الظاهرية من **${pfOut.kvaBeforeRounded} kVA** إلى **${pfOut.kvaAfterRounded} kVA**.'
            : 'Power Factor is improved by installing a parallel **Automatic Capacitor Bank** to supply reactive power (kVAR) locally.\n'
                '• Formula: `Qc (kVAR) = P (kW) × (tan φ1 - tan φ2)`\n'
                '• For a ${pKw.toStringAsFixed(0)} kW load (raising PF from $assumedPf1 to $assumedPf2 at 400V / 50Hz): Required `Qc = ${qcRounded.toStringAsFixed(1)} kVAR` (Standard **${pfOut.recommendedBankStandardKvar} kVAR** bank), reducing line current by **${redRounded.toStringAsFixed(1)}%** and apparent power from **${pfOut.kvaBeforeRounded} kVA** to **${pfOut.kvaAfterRounded} kVA**.',
        engineResult: enrichedPf,
        designClassificationAr:
            'حساب رياضي موثق (مع مراعاة إضافة فلاتر توافقيات Detuned Reactors إذا زاد THD عن 15%).',
        designClassificationEn:
            'Verified Calculation (Add detuned harmonic reactors if current THD exceeds 15%).',
      );
    }

    // =========================================================================
    // 5. استفسارات فصل قاطع المحرك والأعطال
    // =========================================================================
    if (q.contains('يفصل') || q.contains('عطل') || q.contains('قاطع') || q.contains('trip')) {
      return _buildMotorBreakerTripResponse(isAr, activeStandard);
    }

    // استجابة توجيهية عامة عند عدم وضوح السؤال
    return VoltAiResponseMessage(
      isUser: false,
      timestamp: DateTime.now(),
      summaryText: isAr
          ? 'أنا مساعد **Volt AI الهندسي** المربوط بالمحرك الرياضي الحتمي. يمكنك سؤالي مباشرة مع ذكر الأرقام، مثل:\n'
              '1. "عندي موتور 30 كيلو وات، احسب التيار"\n'
              '2. "عندي حمل 100 أمبير والمسافة 80 متر، ما مقطع الكابل المناسب؟"\n'
              '3. "عندي لوحة توزيع 3 فاز، كيف أوزع الأحمال؟"\n'
              '4. "لماذا يفصل قاطع المحرك؟"\n'
              '5. "كيف أحسن معامل القدرة لمصنع 250 كيلو وات؟"'
          : 'I am **Volt AI Engineering Assistant**, coupled with the deterministic calculation engine. Ask me with specific values, e.g.:\n'
              '1. "I have a 30 kW motor, calculate the current"\n'
              '2. "I have a 100A load at 80m distance, what cable size is suitable?"\n'
              '3. "How do I balance loads on a 3-phase panel?"\n'
              '4. "Why does a motor circuit breaker trip?"\n'
              '5. "How to improve power factor for a 250 kW plant?"',
    );
  }

  static VoltAiResponseMessage _buildMotorBreakerTripResponse(
    bool isAr,
    String activeStandard,
  ) {
    return VoltAiResponseMessage(
      isUser: false,
      timestamp: DateTime.now(),
      summaryText: isAr
          ? 'يفصل قاطع المحرك الكهربائي لأحد الأسباب الهندسية التالية (مرتبة حسب زمن الفصل):\n\n'
              '1. **الفصل اللحظي فور الضغط على تشغيل (Instantaneous Magnetic Trip):**\n'
              '   • اختيار منحنى قاطع غير مناسب (مثل Curve B بدلاً من Curve C أو D/MPCB)، فيفصل بسبب تيار البدء العالي (Inrush = 6–8 × FLC).\n'
              '   • وجود قصر صريح بين الفازات أو انهيار عزل كابل المحرك أو خطأ في توصيلة قناطر Star-Delta.\n\n'
              '2. **الفصل بعد عدة ثوانٍ أو دقائق من التشغيل (Thermal Overload Trip):**\n'
              '   • زيادة الحمل الميكانيكي على عمود المحرك أو انحشار رمان البلي (Bearings).\n'
              '   • سقوط إحدى الفازات الثلاثة (Single Phasing) مما يرفع تيار الفازتين الأخريين بنسبة 173%.\n'
              '   • ضبط تدريج الأوفرلود الحراري على قيمة أقل من تيار اللوحة (FLC).\n\n'
              '⚠️ **تعليمات السلامة المهنية (LOTO):** افصل التغذية تماماً وتحقق من انعدام الجهد قبل فحص أطراف المحرك ومقاومة العزل بالميجر.'
          : 'A motor circuit breaker trips due to one of the following engineering causes (classified by trip time):\n\n'
              '1. **Instantaneous Trip Upon Starting (Magnetic Trip):**\n'
              '   • Wrong breaker trip curve (e.g., Curve B instead of Curve D / Motor Protection Breaker) tripping on 6–8× FLC starting inrush.\n'
              '   • Short circuit in cable/windings or wiring error in Star-Delta transition.\n\n'
              '2. **Delayed Trip During Running (Thermal Overload Trip):**\n'
              '   • Mechanical overload or seized shaft/bearings.\n'
              '   • Phase loss (Single-Phasing) causing remaining phases to draw 173% current.\n'
              '   • Incorrect thermal overload relay dial setting (< FLC).\n\n'
              '⚠️ **Safety First (LOTO):** Isolate power completely and verify zero voltage before testing motor windings or insulation resistance.',
      designClassificationAr: 'دليل تشخيص أعطال معتمد وفق IEC 60947-4-1 و NFPA 70E.',
      designClassificationEn: 'Standard Fault Diagnosis per IEC 60947-4-1 & NFPA 70E.',
    );
  }
}
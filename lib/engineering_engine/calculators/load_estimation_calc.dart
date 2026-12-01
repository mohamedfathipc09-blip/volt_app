import 'dart:math' as math;
import '../models/calculation_result.dart';
import '../models/project_load_models.dart';

class LoadSummaryResult {
  final double totalConnectedKw;
  final double maxDemandKw;
  final double totalDiversifiedKw;
  final double totalKva;
  final double totalKvar;
  final double overallPowerFactor;
  final double estimatedCurrent3PhaseA;
  final double estimatedCurrent1PhaseA;
  final double dailyEnergyKwh;
  final double monthlyEnergyKwh;
  final int recommendedMainBreakerA;
  final CalculationResult engineReport;

  const LoadSummaryResult({
    required this.totalConnectedKw,
    required this.maxDemandKw,
    required this.totalDiversifiedKw,
    required this.totalKva,
    required this.totalKvar,
    required this.overallPowerFactor,
    required this.estimatedCurrent3PhaseA,
    required this.estimatedCurrent1PhaseA,
    required this.dailyEnergyKwh,
    required this.monthlyEnergyKwh,
    required this.recommendedMainBreakerA,
    required this.engineReport,
  });
}

class LoadEstimationCalc {
  static const double sqrt3 = 1.7320508075688772;

  static const List<int> standardBreakerRatings = [
    16, 20, 25, 32, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630,
    800, 1000, 1250, 1600, 2000, 2500, 3200
  ];

  static LoadSummaryResult evaluateLoads({
    required List<LoadItemModel> items,
    double systemVoltageLL = 400.0,
    double systemVoltageLN = 230.0,
    double overallPanelDiversity = 1.0,
    String standardCode = 'IEC 60364-1',
  }) {
    // ✅ التحقق من الحالة الفارغة
    if (items.isEmpty) {
      return LoadSummaryResult(
        totalConnectedKw: 0,
        maxDemandKw: 0,
        totalDiversifiedKw: 0,
        totalKva: 0,
        totalKvar: 0,
        overallPowerFactor: 0,
        estimatedCurrent3PhaseA: 0,
        estimatedCurrent1PhaseA: 0,
        dailyEnergyKwh: 0,
        monthlyEnergyKwh: 0,
        recommendedMainBreakerA: 0,
        engineReport: CalculationResult(
          isSuccess: false,
          standardRef: standardCode,
          warningsAr: ['لا توجد أحمال مسجلة. أضف دوائر أولاً لإجراء الحساب.'],
          warningsEn: ['No loads registered. Add circuits to calculate.'],
        ),
      );
    }

    double connectedKw = 0.0;
    double maxDemandKw = 0.0;
    double diversifiedKwSum = 0.0;
    double diversifiedKvarSum = 0.0;
    double dailyKwh = 0.0;
    double monthlyKwh = 0.0;

    final assumptions = <Assumption>[];
    final warnings = <EngineWarning>[];

    for (final item in items) {
      connectedKw += item.connectedLoadKw;
      maxDemandKw += item.maxDemandKw;
      diversifiedKwSum += item.diversifiedKw;
      diversifiedKvarSum += item.diversifiedKvar;
      dailyKwh += item.dailyEnergyKwh;
      monthlyKwh += item.monthlyEnergyKwh;

      if (item.pf < 0.80) {
        warnings.add(EngineWarning(
          code: 'LOW_PF_ITEM',
          messageAr:
              'الحمل (${item.title}) معامل قدرته منخفض (${item.pf})؛ يوصى بتصحيح معامل القدرة.',
          messageEn:
              'Load (${item.title}) has a low PF (${item.pf}); PF correction is recommended.',
        ));
      }
    }

    final finalActiveKw = diversifiedKwSum * overallPanelDiversity;
    final finalReactiveKvar = diversifiedKvarSum * overallPanelDiversity;
    final finalApparentKva = math.sqrt(
        (finalActiveKw * finalActiveKw) + (finalReactiveKvar * finalReactiveKvar));

    final overallPf =
        finalApparentKva > 0 ? (finalActiveKw / finalApparentKva) : 0.85;

    final current3Ph = systemVoltageLL > 0
        ? (finalApparentKva * 1000.0) / (sqrt3 * systemVoltageLL)
        : 0.0;

    final current1Ph = systemVoltageLN > 0
        ? (finalApparentKva * 1000.0) / systemVoltageLN
        : 0.0;

    // اختيار القاطع الرئيسي المبدئي بآمان (1.25 × Design Current)
    final requiredBreakerTarget = current3Ph * 1.25;
    int recommendedBreaker = standardBreakerRatings.last;
    for (final rating in standardBreakerRatings) {
      if (rating >= requiredBreakerTarget) {
        recommendedBreaker = rating;
        break;
      }
    }

    assumptions.add(Assumption(
      parameter: 'Main Breaker Safety Margin',
      assumedValue: '125% of Design Current (Ib)',
      reasonAr: 'هامش أمان ضد التحميل المستمر والتوسع المستقبلي القريب.',
      reasonEn: 'Safety margin for continuous loading and near-term spare capacity.',
    ));

    final steps = <CalculationStep>[
      CalculationStep(
        titleAr: 'إجمالي الحمل المتصل (Connected Load)',
        titleEn: 'Total Connected Load',
        formulaUsed: 'P_conn = Σ (N × P_unit) / 1000',
        substitution: '${items.length} مجموعات أحمال',
        resultWithUnit: '${connectedKw.toStringAsFixed(2)} kW',
      ),
      CalculationStep(
        titleAr: 'أقصى طلب (Maximum Demand)',
        titleEn: 'Maximum Demand',
        formulaUsed: 'P_MD = Σ (P_conn_i × DF_i)',
        substitution: 'تطبيق معاملات الطلب لكل جهاز',
        resultWithUnit: '${maxDemandKw.toStringAsFixed(2)} kW',
      ),
      CalculationStep(
        titleAr: 'الحمل الكلي الفعلي بعد التنوع (Total Active Load)',
        titleEn: 'Total Diversified Active Load',
        formulaUsed: 'P_total = Σ (P_MD_i × Div_i) × Panel_Diversity',
        substitution:
            '${diversifiedKwSum.toStringAsFixed(2)} ×${overallPanelDiversity.toStringAsFixed(2)}',
        resultWithUnit: '${finalActiveKw.toStringAsFixed(2)} kW',
      ),
      CalculationStep(
        titleAr: 'القدرة الظاهرية الكلية (Total Apparent Power)',
        titleEn: 'Total Apparent Power (kVA)',
        formulaUsed: 'S_total = √(P_total² + Q_total²)',
        substitution:
            '√(${finalActiveKw.toStringAsFixed(2)}² +${finalReactiveKvar.toStringAsFixed(2)}²)',
        resultWithUnit: '${finalApparentKva.toStringAsFixed(2)} kVA',
      ),
      CalculationStep(
        titleAr: 'التيار التقديري ثلاثي الطور (Estimated 3Φ Current)',
        titleEn: 'Estimated 3-Phase Current',
        formulaUsed: 'I = (S_total × 1000) / (√3 × V_LL)',
        substitution:
            '(${finalApparentKva.toStringAsFixed(2)} × 1000) / (1.732 ×${systemVoltageLL.toStringAsFixed(0)})',
        resultWithUnit: '${current3Ph.toStringAsFixed(2)} A',
      ),
    ];

    final report = CalculationResult(
      isSuccess: true,
      steps: steps,
      structuredWarnings: warnings,
      warningsAr: warnings.map((w) => w.messageAr).toList(),
      warningsEn: warnings.map((w) => w.messageEn).toList(),
      assumptions: assumptions,
      standardRef: standardCode,
      standardReferenceDetails: StandardReference(
        code: standardCode,
        edition: '2020',
        clause: 'Clause 311 - Maximum Demand & Diversity',
      ),
      confidenceLevel: ConfidenceLevel.estimate,
    );

    return LoadSummaryResult(
      totalConnectedKw: connectedKw,
      maxDemandKw: maxDemandKw,
      totalDiversifiedKw: finalActiveKw,
      totalKva: finalApparentKva,
      totalKvar: finalReactiveKvar,
      overallPowerFactor: overallPf,
      estimatedCurrent3PhaseA: current3Ph,
      estimatedCurrent1PhaseA: current1Ph,
      dailyEnergyKwh: dailyKwh,
      monthlyEnergyKwh: monthlyKwh,
      recommendedMainBreakerA: recommendedBreaker,
      engineReport: report,
    );
  }
}
enum ConfidenceLevel {
  deterministic, // حساب هندسي حتمي ببيانات مكتملة
  estimate,      // حساب تقديري يعتمد على افتراضات قياسية
}

class StandardReference {
  final String code;    // مثال: 'IEC 60364-5-52'
  final String edition; // مثال: '2018'
  final String clause;  // مثال: 'Table B.52.2'

  const StandardReference({
    required this.code,
    this.edition = '2020',
    this.clause = '',
  });

  String get fullLabel =>
      clause.isEmpty ? '$code ($edition)' : '$code ($edition) -$clause';
}

class Assumption {
  final String parameter;
  final String assumedValue;
  final String reasonAr;
  final String reasonEn;

  const Assumption({
    required this.parameter,
    required this.assumedValue,
    required this.reasonAr,
    required this.reasonEn,
  });
}

class EngineWarning {
  final String code;
  final String messageAr;
  final String messageEn;
  final bool isCritical;

  const EngineWarning({
    required this.code,
    required this.messageAr,
    required this.messageEn,
    this.isCritical = false,
  });
}

class CalculationStep {
  final String titleAr;
  final String titleEn;
  final String formulaUsed;
  final String substitution;
  final String resultWithUnit;

  const CalculationStep({
    required this.titleAr,
    required this.titleEn,
    required this.formulaUsed,
    required this.substitution,
    required this.resultWithUnit,
  });
}

class OutputMetric {
  final String symbol;
  final String labelAr;
  final String labelEn;
  final double value;
  final String unit;

  const OutputMetric({
    required this.symbol,
    required this.labelAr,
    required this.labelEn,
    required this.value,
    required this.unit,
  });
}

class CalculationResult {
  final bool isSuccess;
  final String? errorMessageAr;
  final String? errorMessageEn;
  final List<OutputMetric> metrics;
  final List<CalculationStep> steps;
  final List<String> warningsAr;
  final List<String> warningsEn;
  final List<EngineWarning> structuredWarnings;
  final List<Assumption> assumptions;
  final String standardRef;
  final StandardReference? standardReferenceDetails;
  final ConfidenceLevel confidenceLevel;

  const CalculationResult({
    required this.isSuccess,
    this.errorMessageAr,
    this.errorMessageEn,
    this.metrics = const [],
    this.steps = const [],
    this.warningsAr = const [],
    this.warningsEn = const [],
    this.structuredWarnings = const [],
    this.assumptions = const [],
    this.standardRef = 'IEC 60364 / IEEE 1459',
    this.standardReferenceDetails,
    this.confidenceLevel = ConfidenceLevel.deterministic,
  });

  factory CalculationResult.error(String ar, String en) {
    return CalculationResult(
      isSuccess: false,
      errorMessageAr: ar,
      errorMessageEn: en,
    );
  }
}
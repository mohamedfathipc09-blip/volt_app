class AwgEntry {
  final String awg;
  final double mm2;
  final double diameterMm;

  const AwgEntry({
    required this.awg,
    required this.mm2,
    required this.diameterMm,
  });
}

class UnitConverterUtil {
  UnitConverterUtil._();

  // جدول المطابقة القياسي لمقاطع الكابلات (AWG <-> mm²) وفق IEC 60228 / NEC
  static const List<AwgEntry> awgTable = [
    AwgEntry(awg: '18 AWG', mm2: 0.82, diameterMm: 1.02),
    AwgEntry(awg: '16 AWG', mm2: 1.31, diameterMm: 1.29),
    AwgEntry(awg: '14 AWG', mm2: 2.08, diameterMm: 1.63),
    AwgEntry(awg: '12 AWG', mm2: 3.31, diameterMm: 2.05),
    AwgEntry(awg: '10 AWG', mm2: 5.26, diameterMm: 2.59),
    AwgEntry(awg: '8 AWG', mm2: 8.37, diameterMm: 3.26),
    AwgEntry(awg: '6 AWG', mm2: 13.30, diameterMm: 4.11),
    AwgEntry(awg: '4 AWG', mm2: 21.15, diameterMm: 5.19),
    AwgEntry(awg: '2 AWG', mm2: 33.62, diameterMm: 6.54),
    AwgEntry(awg: '1 AWG', mm2: 42.41, diameterMm: 7.35),
    AwgEntry(awg: '1/0 AWG (0)', mm2: 53.49, diameterMm: 8.25),
    AwgEntry(awg: '2/0 AWG (00)', mm2: 67.43, diameterMm: 9.27),
    AwgEntry(awg: '3/0 AWG (000)', mm2: 85.01, diameterMm: 10.40),
    AwgEntry(awg: '4/0 AWG (0000)', mm2: 107.2, diameterMm: 11.68),
    AwgEntry(awg: '250 kcmil', mm2: 126.7, diameterMm: 12.70),
    AwgEntry(awg: '300 kcmil', mm2: 152.0, diameterMm: 13.91),
    AwgEntry(awg: '350 kcmil', mm2: 177.3, diameterMm: 15.03),
    AwgEntry(awg: '400 kcmil', mm2: 202.7, diameterMm: 16.06),
    AwgEntry(awg: '500 kcmil', mm2: 253.4, diameterMm: 17.96),
  ];

  // تحويل الوحدات العددية المباشرة
  static double convert({
    required String category,
    required double value,
    required String fromUnit,
    required String toUnit,
  }) {
    if (fromUnit == toUnit) return value;

    // 1. درجة الحرارة
    if (category == 'TEMPERATURE') {
      if (fromUnit == '°C' && toUnit == '°F') return (value * 9 / 5) + 32;
      if (fromUnit == '°F' && toUnit == '°C') return (value - 32) * 5 / 9;
      if (fromUnit == '°C' && toUnit == 'K') return value + 273.15;
      if (fromUnit == 'K' && toUnit == '°C') return value - 273.15;
    }

    // 2. معاملات التحويل إلى الوحدة الأساسية لكل فئة
    final Map<String, double> baseMultipliers = {
      // الجهد (Base: V)
      'mV': 1e-3,
      'V': 1.0,
      'kV': 1e3,
      // التيار (Base: A)
      'mA': 1e-3,
      'A': 1.0,
      'kA': 1e3,
      // القدرة (Base: W)
      'W': 1.0,
      'kW': 1000.0,
      'MW': 1e6,
      'HP (Mechanical)': 745.699872,
      'HP (Metric)': 735.49875,
      // المقاومة (Base: Ω)
      'mΩ': 1e-3,
      'Ω': 1.0,
      'kΩ': 1e3,
      'MΩ': 1e6,
      // الطاقة (Base: Wh)
      'Wh': 1.0,
      'kWh': 1000.0,
      'MWh': 1e6,
      'Joule (J)': 1 / 3600.0,
      // التردد (Base: Hz)
      'Hz': 1.0,
      'kHz': 1e3,
      'MHz': 1e6,
      // الطول (Base: m)
      'mm': 1e-3,
      'cm': 1e-2,
      'm': 1.0,
      'km': 1e3,
      'ft (قدم)': 0.3048,
    };

    final fromFactor = baseMultipliers[fromUnit] ?? 1.0;
    final toFactor = baseMultipliers[toUnit] ?? 1.0;

    final valueInBase = value * fromFactor;
    return valueInBase / toFactor;
  }

  // إيجاد أقرب معادل AWG لمقطع بالمليمتر المربع (mm²)
  static AwgEntry findClosestAwgForMm2(double targetMm2) {
    AwgEntry closest = awgTable.first;
    double minDiff = (targetMm2 - closest.mm2).abs();

    for (final entry in awgTable) {
      final diff = (targetMm2 - entry.mm2).abs();
      if (diff < minDiff) {
        minDiff = diff;
        closest = entry;
      }
    }
    return closest;
  }
}
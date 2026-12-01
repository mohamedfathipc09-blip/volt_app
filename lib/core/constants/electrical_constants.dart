class ElectricalConstants {
  ElectricalConstants._();

  // الثوابت الرياضية والفيزيائية القياسية
  static const double sqrt3 = 1.7320508075688772;
  static const double sqrt2 = 1.4142135623730951;

  // المقاومية النوعية عند 20°C (Ω·mm²/m) وفق IEC 60228
  static const double copperResistivity20C = 0.017241;
  static const double aluminumResistivity20C = 0.028264;

  // المعامل الحراري للمقاومة (1/°C)
  static const double copperTempCoeff = 0.00393;
  static const double aluminumTempCoeff = 0.00403;

  // ثوابت المعادلة الحرارية للقصر (Adiabatic k-factor) وفق IEC 60364-4-43
  static const double kCuXlpe = 143.0;
  static const double kCuPvc = 115.0;
  static const double kAlXlpe = 94.0;
  static const double kAlPvc = 76.0;

  // حدود هبوط الجهد القياسية (%) وفق IEC 60364-5-52
  static const double maxVoltageDropLightingPercent = 3.0;
  static const double maxVoltageDropPowerPercent = 5.0;

  // الحد الأقصى المسموح لعدم اتزان الفازات (%)
  static const double maxPhaseUnbalancePercent = 10.0;
}
abstract class ElectricalStandardSpec {
  String get standardCode;
  String get editionYear;
  double get defaultLineVoltage;
  double get defaultPhaseVoltage;
  double get defaultFrequencyHz;
  double get maxLightingVoltageDropPct;
  double get maxPowerVoltageDropPct;
}

class Iec60364Standard implements ElectricalStandardSpec {
  const Iec60364Standard();

  @override
  String get standardCode => 'IEC 60364';
  @override
  String get editionYear => '2020';
  @override
  double get defaultLineVoltage => 400.0;
  @override
  double get defaultPhaseVoltage => 230.0;
  @override
  double get defaultFrequencyHz => 50.0;
  @override
  double get maxLightingVoltageDropPct => 3.0;
  @override
  double get maxPowerVoltageDropPct => 5.0;
}

class NecNfpa70Standard implements ElectricalStandardSpec {
  const NecNfpa70Standard();

  @override
  String get standardCode => 'NEC NFPA 70';
  @override
  String get editionYear => '2023';
  @override
  double get defaultLineVoltage => 480.0;
  @override
  double get defaultPhaseVoltage => 277.0;
  @override
  double get defaultFrequencyHz => 60.0;
  @override
  double get maxLightingVoltageDropPct => 3.0;
  @override
  double get maxPowerVoltageDropPct => 5.0;
}

class Bs7671Standard implements ElectricalStandardSpec {
  const Bs7671Standard();

  @override
  String get standardCode => 'BS 7671';
  @override
  String get editionYear => '2022';
  @override
  double get defaultLineVoltage => 400.0;
  @override
  double get defaultPhaseVoltage => 230.0;
  @override
  double get defaultFrequencyHz => 50.0;
  @override
  double get maxLightingVoltageDropPct => 3.0;
  @override
  double get maxPowerVoltageDropPct => 5.0;
}
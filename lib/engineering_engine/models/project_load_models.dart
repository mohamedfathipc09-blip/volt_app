enum PanelType { mdb, smdb, db, powerDb }

enum PhaseAllocation { R, Y, B, threePhase }

class DeviceTypePreset {
  final String id;
  final String nameAr;
  final String nameEn;
  final String category;
  final double defaultPowerW;
  final double defaultPf;
  final double defaultDemandFactor;
  final double defaultDiversityFactor;
  final bool isThreePhaseDefault;

  const DeviceTypePreset({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    required this.defaultPowerW,
    required this.defaultPf,
    required this.defaultDemandFactor,
    required this.defaultDiversityFactor,
    this.isThreePhaseDefault = false,
  });

  static const List<DeviceTypePreset> standardPresets = [
    DeviceTypePreset(
      id: 'led_lighting',
      nameAr: 'إنارة LED (كشاف / لوحة)',
      nameEn: 'LED Lighting Fixture',
      category: 'LIGHTING',
      defaultPowerW: 60,
      defaultPf: 0.92,
      defaultDemandFactor: 1.0,
      defaultDiversityFactor: 0.90,
    ),
    DeviceTypePreset(
      id: 'power_socket',
      nameAr: 'مأخذ قوى (Socket 13A/16A)',
      nameEn: 'Power Socket Outlet',
      category: 'SOCKETS',
      defaultPowerW: 300,
      defaultPf: 0.85,
      defaultDemandFactor: 0.50,
      defaultDiversityFactor: 0.75,
    ),
    DeviceTypePreset(
      id: 'split_ac',
      nameAr: 'مكيف سبليت (2 طن)',
      nameEn: 'Split AC Unit (2 Ton)',
      category: 'HVAC',
      defaultPowerW: 2200,
      defaultPf: 0.85,
      defaultDemandFactor: 1.0,
      defaultDiversityFactor: 0.85,
    ),
    DeviceTypePreset(
      id: 'water_heater',
      nameAr: 'سخان مياه كهربائي',
      nameEn: 'Electric Water Heater',
      category: 'HEATING',
      defaultPowerW: 2000,
      defaultPf: 0.99,
      defaultDemandFactor: 0.80,
      defaultDiversityFactor: 0.75,
    ),
    DeviceTypePreset(
      id: 'induction_motor',
      nameAr: 'محرك ثلاثي الطور / مضخة',
      nameEn: '3-Phase Motor / Pump',
      category: 'MOTORS',
      defaultPowerW: 7500,
      defaultPf: 0.84,
      defaultDemandFactor: 1.0,
      defaultDiversityFactor: 0.85,
      isThreePhaseDefault: true,
    ),
    DeviceTypePreset(
      id: 'central_hvac',
      nameAr: 'وحدة تكييف مركزي (3 فاز)',
      nameEn: 'Central HVAC Unit (3-Phase)',
      category: 'HVAC',
      defaultPowerW: 15000,
      defaultPf: 0.82,
      defaultDemandFactor: 1.0,
      defaultDiversityFactor: 0.90,
      isThreePhaseDefault: true,
    ),
    DeviceTypePreset(
      id: 'ev_charger',
      nameAr: 'شاحن سيارة كهربائية (EV)',
      nameEn: 'EV Charger (3-Phase)',
      category: 'EV',
      defaultPowerW: 11000,
      defaultPf: 0.98,
      defaultDemandFactor: 1.0,
      defaultDiversityFactor: 0.90,
      isThreePhaseDefault: true,
    ),
  ];
}

class LoadItemModel {
  final String id;
  final String circuitId;
  final String deviceTypeId;
  final String title;
  final int qty;
  final double ratedPowerW;       // قدرة الوحدة الواحدة بالواط
  final double voltage;           // 230V أو 400V
  final double pf;                // معامل القدرة (0.01 - 1.0)
  final double demandFactor;      // معامل الطلب (0.1 - 1.0)
  final double diversityFactor;   // معامل التنوع (0.1 - 1.0)
  final double loadFactor;        // نسبة التحميل الفعلي (0.1 - 1.0)
  final double hoursPerDay;       // ساعات التشغيل اليومية
  final PhaseAllocation phase;
  final String notes;

  const LoadItemModel({
    required this.id,
    this.circuitId = 'C1',
    required this.deviceTypeId,
    required this.title,
    required this.qty,
    required this.ratedPowerW,
    required this.voltage,
    required this.pf,
    required this.demandFactor,
    required this.diversityFactor,
    required this.loadFactor,
    required this.hoursPerDay,
    this.phase = PhaseAllocation.R,
    this.notes = '',
  });

  // إجمالي الحمل المتصل بالكيلوواط (Connected Load kW)
  double get connectedLoadKw => (qty * ratedPowerW) / 1000.0;

  // أقصى طلب بعد تطبيق معامل الطلب (Maximum Demand kW)
  double get maxDemandKw => connectedLoadKw * demandFactor;

  // الحمل الفعلي بعد التنوع ونسبة التحميل (Diversified Active Load kW)
  double get diversifiedKw => maxDemandKw * diversityFactor;

  // القدرة الظاهرية (kVA)
  double get diversifiedKva => pf > 0 ? diversifiedKw / pf : diversifiedKw;

  // القدرة غير الفعالة (kVAR)
  double get diversifiedKvar {
    final s = diversifiedKva;
    final p = diversifiedKw;
    final diff = (s * s) - (p * p);
    return diff > 0 ? (diff.sqrtOrZero()) : 0.0;
  }

  // التيار التقديري للدائرة (Amps)
  double get estimatedCurrentA {
    if (voltage <= 0 || pf <= 0) return 0.0;
    if (phase == PhaseAllocation.threePhase || voltage >= 380) {
      return (diversifiedKw * 1000.0) / (1.7320508 * voltage * pf);
    }
    return (diversifiedKw * 1000.0) / (voltage * pf);
  }

  // الاستهلاك اليومي (kWh/day)
  double get dailyEnergyKwh => diversifiedKw * loadFactor * hoursPerDay;

  // الاستهلاك الشهري (kWh/month)
  double get monthlyEnergyKwh => dailyEnergyKwh * 30.0;

  LoadItemModel copyWith({
    PhaseAllocation? phase,
    String? circuitId,
  }) {
    return LoadItemModel(
      id: id,
      circuitId: circuitId ?? this.circuitId,
      deviceTypeId: deviceTypeId,
      title: title,
      qty: qty,
      ratedPowerW: ratedPowerW,
      voltage: voltage,
      pf: pf,
      demandFactor: demandFactor,
      diversityFactor: diversityFactor,
      loadFactor: loadFactor,
      hoursPerDay: hoursPerDay,
      phase: phase ?? this.phase,
      notes: notes,
    );
  }
}

extension _SafeSqrt on double {
  double sqrtOrZero() {
    if (this <= 0) return 0.0;
    double x = this;
    double y = 1.0;
    const double e = 0.00001;
    while (x - y > e) {
      x = (x + y) / 2;
      y = this / x;
    }
    return x;
  }
}

class DistributionPanelModel {
  final String id;
  final String projectId;
  final String? parentPanelId;
  final PanelType type;
  final String name;
  final double lineToLineVoltage;
  final double lineToNeutralVoltage;
  final double panelDiversityFactor;
  final List<LoadItemModel> circuits;

  const DistributionPanelModel({
    required this.id,
    required this.projectId,
    this.parentPanelId,
    required this.type,
    required this.name,
    this.lineToLineVoltage = 400.0,
    this.lineToNeutralVoltage = 230.0,
    this.panelDiversityFactor = 0.90,
    this.circuits = const [],
  });

  String get typeCode {
    switch (type) {
      case PanelType.mdb:
        return 'MDB';
      case PanelType.smdb:
        return 'SMDB';
      case PanelType.db:
        return 'Lighting DB';
      case PanelType.powerDb:
        return 'Power DB';
    }
  }
}
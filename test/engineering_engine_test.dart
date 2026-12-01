import 'package:flutter_test/flutter_test.dart';
import 'package:volt_app/core/utils/unit_converter_util.dart';
import 'package:volt_app/engineering_engine/calculators/cable_sizing_engine.dart';
import 'package:volt_app/engineering_engine/calculators/earthing_calc_engine.dart';
import 'package:volt_app/engineering_engine/calculators/general_electrical_calc.dart';
import 'package:volt_app/engineering_engine/calculators/load_estimation_calc.dart';
import 'package:volt_app/engineering_engine/calculators/motor_calc_engine.dart';
import 'package:volt_app/engineering_engine/calculators/phase_balancing_engine.dart';
import 'package:volt_app/engineering_engine/calculators/power_factor_engine.dart';
import 'package:volt_app/engineering_engine/calculators/protection_coord_engine.dart';
import 'package:volt_app/engineering_engine/calculators/transformer_calc_engine.dart';
import 'package:volt_app/engineering_engine/models/project_load_models.dart';
import 'package:volt_app/features/volt_ai/domain/volt_ai_deterministic_router.dart';

void main() {
  group('1. General Electrical Calculator Tests (DC / 1Φ / 3Φ)', () {
    test('3-Phase AC: 400V, 30kW, PF=0.85 solves Current, kVA, kVAR accurately', () {
      final res = GeneralElectricalCalc.solve(
        const ElectricalCalcInput(
          systemType: CircuitSystemType.threePhaseAc,
          voltageV: 400.0,
          activePowerKw: 30.0,
          powerFactor: 0.85,
          operatingHours: 8.0,
        ),
      );

      expect(res.isSuccess, isTrue);
      final current = res.metrics.firstWhere((m) => m.symbol == 'I').value;
      final kva = res.metrics.firstWhere((m) => m.symbol == 'S').value;
      final energy = res.metrics.firstWhere((m) => m.symbol == 'E').value;

      // I = 30000 / (1.73205 * 400 * 0.85) = 50.94 A
      expect(current, closeTo(50.94, 0.1));
      // S = 30 / 0.85 = 35.29 kVA
      expect(kva, closeTo(35.29, 0.1));
      // E = 30 * 8 = 240 kWh
      expect(energy, closeTo(240.0, 0.1));
    });

    test('Rejects invalid Power Factor > 1.0', () {
      final res = GeneralElectricalCalc.solve(
        const ElectricalCalcInput(
          systemType: CircuitSystemType.singlePhaseAc,
          voltageV: 230.0,
          currentA: 10.0,
          powerFactor: 1.25,
        ),
      );
      expect(res.isSuccess, isFalse);
    });
  });

  group('2. Load Estimation & R-Y-B Phase Balancing Engine Tests', () {
    test('Phase Balancing reduces unbalance below 10% threshold', () {
      const panel = DistributionPanelModel(
        id: 'mdb_test',
        projectId: 'p1',
        type: PanelType.mdb,
        name: 'MDB-Test',
        circuits: [
          LoadItemModel(
            id: '1',
            circuitId: 'C1',
            deviceTypeId: 'ac',
            title: 'Load 1',
            qty: 1,
            ratedPowerW: 6000,
            voltage: 230,
            pf: 0.85,
            demandFactor: 1.0,
            diversityFactor: 1.0,
            loadFactor: 0.8,
            hoursPerDay: 8,
            phase: PhaseAllocation.R,
          ),
          LoadItemModel(
            id: '2',
            circuitId: 'C2',
            deviceTypeId: 'ac',
            title: 'Load 2',
            qty: 1,
            ratedPowerW: 6000,
            voltage: 230,
            pf: 0.85,
            demandFactor: 1.0,
            diversityFactor: 1.0,
            loadFactor: 0.8,
            hoursPerDay: 8,
            phase: PhaseAllocation.R,
          ),
          LoadItemModel(
            id: '3',
            circuitId: 'C3',
            deviceTypeId: 'ac',
            title: 'Load 3',
            qty: 1,
            ratedPowerW: 6000,
            voltage: 230,
            pf: 0.85,
            demandFactor: 1.0,
            diversityFactor: 1.0,
            loadFactor: 0.8,
            hoursPerDay: 8,
            phase: PhaseAllocation.Y,
          ),
        ],
      );

      final report = PhaseBalancingEngine.analyzeAndOptimize(panel);
      // قبل الموازنة: R=12kW, Y=6kW, B=0kW -> عدم اتزان = 100%
      expect(report.unbalancePercent, closeTo(100.0, 0.5));
      // بعد الموازنة التلقائية: R=6kW, Y=6kW, B=6kW -> عدم اتزان = 0%
      expect(report.optimizedUnbalancePercent, closeTo(0.0, 0.1));
    });

    test('LoadEstimationCalc computes Connected, Max Demand and Energy', () {
      final res = LoadEstimationCalc.evaluateLoads(
        items: const [
          LoadItemModel(
            id: '1',
            deviceTypeId: 'led',
            title: 'Lighting',
            qty: 10,
            ratedPowerW: 100, // 1.0 kW connected
            voltage: 230,
            pf: 0.9,
            demandFactor: 0.8,
            diversityFactor: 1.0,
            loadFactor: 1.0,
            hoursPerDay: 10,
          ),
        ],
      );
      expect(res.totalConnectedKw, closeTo(1.0, 0.01));
      expect(res.maxDemandKw, closeTo(0.8, 0.01));
      expect(res.dailyEnergyKwh, closeTo(8.0, 0.01));
    });
  });

  group('3. Cable Sizing, Voltage Drop & Protection Coordination Tests', () {
    test('Cable Sizing selects valid cross-section meeting Iz >= Ib and ΔV% <= 3%', () {
      final res = CableSizingEngine.sizeCable(
        const CableSizingInput(
          loadCurrentA: 100.0,
          cableLengthM: 80.0,
          voltageV: 400.0,
          ambientTempC: 45.0,
          groupedCircuitsCount: 2,
          maxVoltageDropPercent: 3.0,
        ),
      );
      expect(res.isSelectionValid, isTrue);
      expect(res.deratedAmpacityIz, greaterThanOrEqualTo(100.0));
      expect(res.voltageDropDetails.dropPercent, lessThanOrEqualTo(3.0));
    });

    test('Protection Engine detects unsafe breaker when In > Iz (IEC 60364-4-43)', () {
      final unsafeCheck = ProtectionCoordEngine.evaluate(
        const ProtectionInput(
          designCurrentIb: 75.0, // Selects In = 80A
          cableDeratedAmpacityIz: 70.0, // Iz < In (UNSAFE!)
        ),
      );
      expect(unsafeCheck.nominalRatingInAmps, equals(80));
      expect(unsafeCheck.isCableProtected, isFalse);
      expect(unsafeCheck.report.structuredWarnings.any((w) => w.isCritical), isTrue);
    });
  });

  group('4. Motors, Transformers, Power Factor & Earthing Tests', () {
    test('Motor Calculator: 30 kW, 400V, eff=93.5%, PF=0.86', () {
      final out = MotorCalcEngine.calculate(
        const MotorCalcInput(
          powerValue: 30.0,
          isPowerInHp: false,
          voltageV: 400.0,
          efficiencyPercent: 93.5,
          powerFactor: 0.86,
          polesCount: 4,
          actualRotorRpm: 1470,
        ),
      );
      expect(out.fullLoadCurrentA, closeTo(53.86, 0.2));
      expect(out.synchronousSpeedRpm, equals(1500.0));
      expect(out.slipPercent, closeTo(2.0, 0.05));
    });

    test('Transformer Reference: 1000 kVA, 11kV/400V, Z=5%, R=1%, 650kW, PF=0.85', () {
      final out = TransformerCalcEngine.calculate(
        const TransformerCalcInput(
          isThreePhase: true,
          ratedKva: 1000.0,
          primaryVoltageV: 11000.0,
          secondaryVoltageV: 400.0,
          impedancePercentZ: 5.0,
          resistancePercentR: 1.0,
          actualLoadKw: 650.0,
          loadPowerFactor: 0.85,
        ),
      );

      expect(out.report.isSuccess, isTrue);
      expect(out.primaryCurrentA, closeTo(52.49, 0.05));
      expect(out.secondaryCurrentA, closeTo(1443.4, 0.1));
      expect(out.secondaryShortCircuitKa, closeTo(28.87, 0.05));
      expect(out.voltageRatio, closeTo(27.5, 0.01));
      expect(out.loadingPercent, closeTo(76.5, 0.1));
      expect(out.voltageRegulationPercent, closeTo(2.62, 0.02));
      expect(out.isInfinitePrimaryBus, isTrue);

      // التحقق من تأثير قوة قصر شبكة ابتدائية محدودة
      final outFiniteGrid = TransformerCalcEngine.calculate(
        const TransformerCalcInput(
          isThreePhase: true,
          ratedKva: 1000.0,
          primaryVoltageV: 11000.0,
          secondaryVoltageV: 400.0,
          impedancePercentZ: 5.0,
          resistancePercentR: 1.0,
          actualLoadKw: 650.0,
          loadPowerFactor: 0.85,
          primaryShortCircuitMva: 250.0,
        ),
      );
      expect(outFiniteGrid.isInfinitePrimaryBus, isFalse);
      expect(
        outFiniteGrid.secondaryShortCircuitKa,
        lessThan(out.secondaryShortCircuitKa),
      );
    });

    test('Power Factor Reference: 250 kW, 400V, 50Hz, PF 0.74 -> 0.95', () {
      final out = PowerFactorEngine.calculate(
        const PowerFactorInput(
          activePowerKw: 250.0,
          existingPf: 0.74,
          targetPf: 0.95,
          voltageV: 400.0,
          frequencyHz: 50.0,
          isThreePhase: true,
        ),
      );

      expect(out.report.isSuccess, isTrue);
      expect(out.requiredCapacitorKvar, closeTo(145.1, 0.1));
      expect(out.recommendedBankStandardKvar, equals(150));
      expect(out.currentBeforeA, closeTo(487.6, 0.1));
      expect(out.currentAfterA, closeTo(379.8, 0.1));
      expect(out.currentReductionPercent, closeTo(22.1, 0.1));
      expect(out.kvaBeforeRounded, equals(338));
      expect(out.kvaAfterRounded, equals(263));
      expect(out.totalEquivalentCapacitanceMicroFarads, closeTo(2885.9, 1.0));
      expect(out.deltaPerPhaseCapacitanceMicroFarads, closeTo(962.0, 1.0));
    });

    test('Earthing Reference: Dwight 40.39Ω, Adiabatic PE 25mm² (phase 35mm²), GPR warning', () {
      final out = EarthingCalcEngine.calculate(
        const EarthingCalcInput(
          soilResistivityOhmM: 100.0,
          rodLengthM: 2.4,
          rodDiameterMm: 16.0,
          rodsCount: 1,
          phaseConductorMm2: 35.0,
          earthFaultCurrentKa: 8.0,
          clearingTimeSec: 0.2,
          peKFactor: 143.0,
          maxAllowedResistanceOhm: 5.0,
          bodyWeight: EarthingBodyWeight.kg50,
        ),
      );

      expect(out.report.isSuccess, isTrue);
      expect(out.singleRodResistanceOhm, closeTo(40.39, 0.05));
      expect(out.recommendedPeTableMm2, equals(25.0));
      expect(out.groundPotentialRiseV, closeTo(8000.0 * out.totalEarthResistanceOhm, 1.0));
      expect(out.isGprWithinTouchLimit, isFalse);
      expect(out.report.structuredWarnings.any((w) => w.isCritical), isTrue);

      // التحقق من حساب معامل التداخل الصريح عند تعدد القضبان مع المسافة
      final multiRod = EarthingCalcEngine.calculate(
        const EarthingCalcInput(
          soilResistivityOhmM: 100.0,
          rodLengthM: 2.4,
          rodDiameterMm: 16.0,
          rodsCount: 3,
          rodSpacingM: 4.8,
          phaseConductorMm2: 35.0,
          earthFaultCurrentKa: 8.0,
          clearingTimeSec: 0.2,
          peKFactor: 143.0,
          maxAllowedResistanceOhm: 5.0,
          bodyWeight: EarthingBodyWeight.kg50,
        ),
      );
      expect(multiRod.report.isSuccess, isTrue);
      expect(multiRod.interferenceFactor, greaterThan(1.0));
      expect(multiRod.totalEarthResistanceOhm, lessThan(multiRod.singleRodResistanceOhm));
    });
  });

  group('5. Unit Converter & Volt AI Deterministic Router Tests', () {
    test('Unit Converter: 30 kW to Mechanical HP & 16 mm2 to AWG', () {
      final hp = UnitConverterUtil.convert(
        category: 'POWER',
        value: 30.0,
        fromUnit: 'kW',
        toUnit: 'HP (Mechanical)',
      );
      expect(hp, closeTo(40.23, 0.05));

      final awg = UnitConverterUtil.findClosestAwgForMm2(16.0);
      expect(awg.awg, contains('6 AWG'));
    });

    test('Volt AI Router invokes deterministic engine for cable query', () {
      final reply = VoltAiDeterministicRouter.processEngineeringQuery(
        query: 'عندي حمل 100 أمبير والمسافة 80 متر، ما مقطع الكابل المناسب؟',
        isAr: true,
        activeStandard: 'IEC 60364',
      );
      expect(reply.engineResult, isNotNull);
      expect(reply.engineResult!.isSuccess, isTrue);
      expect(reply.engineResult!.assumptions, isNotEmpty);
    });
  });
}
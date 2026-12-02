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
import 'package:volt_app/engineering_engine/calculators/voltage_drop_calc.dart';
import 'package:volt_app/engineering_engine/models/project_load_models.dart';
import 'package:volt_app/features/volt_ai/domain/volt_ai_deterministic_router.dart';

void main() {
  group('1. General Electrical Calculator Tests (DC / 1Φ / 3Φ)', () {
    test('Reference Mechanical Output: 30kW, η=0.92, PF=0.85, 400V 3Φ, 240h/mo', () {
      final res = GeneralElectricalCalc.solve(
        const ElectricalCalcInput(
          systemType: CircuitSystemType.threePhaseAc,
          voltageV: 400.0,
          activePowerKw: 30.0,
          powerFactor: 0.85,
          efficiency: 0.92,
          isMechanicalOutput: true,
          operatingHours: 240.0,
          tariffPerKwh: 0.18,
          currencyCode: 'SAR',
        ),
      );
      expect(res.isSuccess, isTrue);
      expect(res.metrics.firstWhere((m) => m.symbol == 'I').value, closeTo(55.37, 0.05));
      expect(res.metrics.firstWhere((m) => m.symbol == 'S').value, closeTo(38.36, 0.05));
      expect(res.metrics.firstWhere((m) => m.symbol == 'Q').value, closeTo(20.21, 0.05));
      expect(res.metrics.firstWhere((m) => m.symbol == 'Z').value, closeTo(4.17, 0.05));
      expect(res.metrics.firstWhere((m) => m.symbol == 'E').value, closeTo(7826.1, 0.5));
      expect(res.metrics.firstWhere((m) => m.symbol == 'Cost').unit, equals('SAR'));
    });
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

      expect(current, closeTo(50.94, 0.1));
      expect(kva, closeTo(35.29, 0.1));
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
      expect(report.unbalancePercent, closeTo(100.0, 0.5));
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
            ratedPowerW: 100,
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
    test('Protection selects MCCB for Isc > 10kA, checks I2 <= 1.45*Iz, hides OL on MCB', () {
      final mcbRes = ProtectionCoordEngine.evaluate(
        const ProtectionInput(
          designCurrentIb: 28.0,
          cableDeratedAmpacityIz: 36.0,
          prospectiveShortCircuitKa: 6.0,
        ),
      );
      expect(mcbRes.isMcb, isTrue);
      expect(mcbRes.hasAdjustableOverload, isFalse);
      expect(mcbRes.isCableProtected, isTrue);
      expect(mcbRes.selectivityNoteAr, contains('جداول الانتقائية'));

      final mccbRes = ProtectionCoordEngine.evaluate(
        const ProtectionInput(
          designCurrentIb: 50.0,
          cableDeratedAmpacityIz: 70.0,
          prospectiveShortCircuitKa: 15.0,
        ),
      );
      expect(mccbRes.isMcb, isFalse);
      expect(mccbRes.recommendedDeviceFamily, contains('MCCB'));
      expect(mccbRes.hasAdjustableOverload, isTrue);
    });
    test('Cable Sizing selects valid cross-section meeting Iz >= Ib and ΔV% <= 3%', () {
      final res = CableSizingEngine.sizeCable(
        const CableSizingInput(
          systemType: CircuitSystemType.threePhaseAc,
          loadCurrentA: 100.0,
          cableLengthM: 80.0,
          voltageV: 400.0,
          material: ConductorMaterial.copper,
          insulation: CableInsulation.xlpe90C,
          coreConfig: CableCoreConfig.multiCore,
          isArmored: true,
          installMethod: InstallationMethod.cableTrayE,
          ambientTempC: 45.0,
          groupedCircuitsCount: 2,
          powerFactor: 0.85,
          frequencyHz: 50.0,
          maxVoltageDropPercent: 3.0,
          prospectiveIscKa: 10.0,
          faultClearingTimeSec: 0.2,
        ),
      );
      expect(res.isSelectionValid, isTrue);
      expect(res.deratedAmpacityIz, greaterThanOrEqualTo(100.0));
      expect(res.voltageDropDetails.dropPercent, lessThanOrEqualTo(3.0));
    });

    test('Voltage Drop Reference: 60A, 85m, 16mm² Cu, 400V 3Φ, PF=0.85 -> 11.03V (2.76%)', () {
      final vd = VoltageDropCalc.calculate(
        const VoltageDropInput(
          systemType: CircuitSystemType.threePhaseAc,
          sourceVoltageV: 400.0,
          loadCurrentA: 60.0,
          cableLengthM: 85.0,
          cableSizeMm2: 16.0,
          material: ConductorMaterial.copper,
          insulation: CableInsulation.xlpe90C,
          coreConfig: CableCoreConfig.multiCore,
          installMethod: InstallationMethod.cableTrayE,
          isArmored: true,
          ambientTempC: 30.0,
          groupedCircuitsCount: 1,
          powerFactor: 0.85,
          frequencyHz: 50.0,
          maxAllowedDropPercent: 3.0,
        ),
      );
      expect(vd.report.isSuccess, isTrue);
      expect(vd.dropVolts, closeTo(11.03, 0.05));
      expect(vd.dropPercent, closeTo(2.76, 0.02));
      expect(vd.isVoltageDropCompliant, isTrue);
      expect(vd.isAmpacityCompliant, isTrue);
      expect(vd.isCompliant, isTrue);
    });

    test('Protection Engine detects unsafe breaker when In > Iz (IEC 60364-4-43)', () {
      final unsafeCheck = ProtectionCoordEngine.evaluate(
        const ProtectionInput(
          designCurrentIb: 75.0,
          cableDeratedAmpacityIz: 70.0,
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

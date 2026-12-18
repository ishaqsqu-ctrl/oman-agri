import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

Traced fixedEt0(double v, [Confidence c = Confidence.medium]) =>
    Traced(v, [CalcStep(id: 'et0', formula: 'given', value: v, unit: 'mm/day', source: 'test')], c);

void main() {
  group('Kc climate correction (FAO-56 eq. 62 and 65)', () {
    // FAO-56 Box 14: wheat, Kc mid 1.15, h = 1 m, sub-humid (RHmin 45 %).
    test('Box 14, sub-humid wheat', () {
      double kc(double u2) => kcForClimate(kcTable: 1.15, u2: u2, rhMin: 45, heightM: 1).value;
      expect(kc(2), closeTo(1.15, 1e-9));
      expect(kc(4), closeTo(1.20, 0.01));
      expect(kc(1), closeTo(1.12, 0.01));
    });

    test('dry, windy Omani day raises Kc mid by the exact formula', () {
      // 1.15 + [0.04 (3 − 2) − 0.004 (25 − 45)] (0.6/3)^0.3
      final t = kcForClimate(kcTable: 1.15, u2: 3, rhMin: 25, heightM: 0.6);
      expect(t.value, closeTo(1.15 + 0.12 * 0.61703, 1e-4));
      expect(t.steps.single.id, 'kc_mid_climate');
      expect(t.steps.single.source, 'FAO-56 eq. 62');
    });

    test('inputs are held to the FAO-56 ranges', () {
      final calm = kcForClimate(kcTable: 1.0, u2: 0.2, rhMin: 5, heightM: 3);
      final atLimits = kcForClimate(kcTable: 1.0, u2: 1, rhMin: 20, heightM: 3);
      expect(calm.value, closeTo(atLimits.value, 1e-12));
      final tall = kcForClimate(kcTable: 1.0, u2: 2, rhMin: 25, heightM: 20);
      expect(tall.value, closeTo(1.0 + 0.08 * 1.43507, 1e-4)); // h held at 10 m: (10/3)^0.3
    });

    test('Kc end at or below 0.45 is not corrected; above it is', () {
      expect(kcForClimate(kcTable: 0.25, u2: 4, rhMin: 20, heightM: 1, isKcEnd: true).value, 0.25);
      final t = kcForClimate(kcTable: 0.75, u2: 2, rhMin: 20, heightM: 0.6, isKcEnd: true);
      expect(t.value, greaterThan(0.75));
      expect(t.steps.single.source, 'FAO-56 eq. 65');
    });

    test('a height range uses its middle (olives 3-5 m = 4 m)', () {
      final range = kcForClimate(kcTable: 0.70, u2: 3, rhMin: 25, heightM: 3, heightMaxM: 5);
      final four = kcForClimate(kcTable: 0.70, u2: 3, rhMin: 25, heightM: 4);
      expect(range.value, closeTo(four.value, 1e-12));
      expect(() => kcForClimate(kcTable: 0.7, u2: 3, rhMin: 25, heightM: 5, heightMaxM: 3), throwsA(isA<CalcInputError>()));
    });

    test('humid, calm weather lowers Kc mid', () {
      expect(kcForClimate(kcTable: 1.05, u2: 1, rhMin: 70, heightM: 0.4).value, lessThan(1.05));
    });

    test('rejects impossible inputs', () {
      expect(() => kcForClimate(kcTable: 1, u2: -1, rhMin: 30, heightM: 1), throwsA(isA<CalcInputError>()));
      expect(() => kcForClimate(kcTable: 1, u2: 2, rhMin: 130, heightM: 1), throwsA(isA<CalcInputError>()));
      expect(() => kcForClimate(kcTable: 1, u2: 2, rhMin: 30, heightM: 0), throwsA(isA<CalcInputError>()));
    });

    test('the correction steps appear in the irrigation trace before Kc', () {
      final k = kcForClimate(kcTable: 1.15, u2: 3, rhMin: 25, heightM: 0.6);
      final r = irrigate(IrrigationRequest(
        et0: const Traced(6, [], Confidence.medium),
        kc: k.value,
        kcSteps: k.steps,
        method: IrrigationMethod.drip,
      ));
      final ids = [for (final s in r.steps) s.id];
      expect(ids.indexOf('kc_mid_climate'), lessThan(ids.indexOf('kc')));
    });
  });

  group('Kc curve (FAO-56 eq. 66) with the app\'s tomato stages', () {
    // data/crop_stages.csv, tomato: 30/40/40/25 days, Kc 0.60 / 1.15 / 0.80.
    final tomato = KcCurve(
        initialDays: 30, developmentDays: 40, midDays: 40, lateDays: 25, kcIni: 0.60, kcMid: 1.15, kcEnd: 0.80);

    test('flat in the initial stage', () {
      expect(tomato.onDay(1), 0.60);
      expect(tomato.onDay(30), 0.60);
    });
    test('half-way through development: 0.60 + 20/40 × 0.55 = 0.875', () {
      expect(tomato.onDay(50), closeTo(0.875, 1e-9));
    });
    test('flat in mid-season', () => expect(tomato.onDay(90), 1.15));
    test('late season day 130: 1.15 − 20/25 × 0.35 = 0.87', () {
      expect(tomato.onDay(130), closeTo(0.87, 1e-9));
    });
    test('season is 135 days; after it, Kc end', () {
      expect(tomato.seasonDays, 135);
      expect(tomato.onDay(200), 0.80);
      expect(tomato.stageOnDay(200), 4);
      expect(tomato.stageOnDay(31), 1);
    });
    test('refuses a Kc of 3', () {
      expect(() => KcCurve(initialDays: 1, developmentDays: 1, midDays: 1, lateDays: 1, kcIni: 3, kcMid: 1, kcEnd: 1),
          throwsA(isA<CalcInputError>()));
    });
  });

  group('ground cover (Keller & Karmeli)', () {
    test('68% shade gives Kr 0.8; full shade caps at 1', () {
      expect(groundCoverReduction(0.68).value, closeTo(0.8, 1e-9));
      expect(groundCoverReduction(0.95).value, 1.0);
    });
  });

  group('effective rain (FAO training manual 3)', () {
    test('100 mm in a month: 0.8 × 100 − 25 = 55 mm', () {
      expect(effectiveRain(rainMm: 100, periodDays: 30), closeTo(55, 1e-9));
    });
    test('50 mm in a month: 0.6 × 50 − 10 = 20 mm', () {
      expect(effectiveRain(rainMm: 50, periodDays: 30), closeTo(20, 1e-9));
    });
    test('a light 3 mm shower is not effective', () {
      expect(effectiveRain(rainMm: 3, periodDays: 7), 0);
    });
  });

  group('leaching requirement (SPEC §6)', () {
    test('ECw 2 with a crop threshold of 2.5: 2 / (12.5 − 2) = 0.190', () {
      expect(leachingRequirement(ecWater: 2, eceThreshold: 2.5).value, closeTo(0.1905, 0.0001));
    });
    test('water far too saline for the crop is refused, not computed', () {
      expect(() => leachingRequirement(ecWater: 8, eceThreshold: 1.5),
          throwsA(isA<CalcInputError>().having((e) => e.field, 'field', 'ecWater')));
    });
  });

  group('soil water (FAO-56 eqs. 82-83)', () {
    test('loam, 1 m roots, p 0.5 at ETc 5: TAW 130 mm, RAW 65 mm', () {
      final r = readilyAvailableWater(fieldCapacity: 0.25, wiltingPoint: 0.12, rootDepthM: 1, pTable: 0.5, etcMm: 5);
      expect(r.steps.firstWhere((s) => s.id == 'taw').value, closeTo(130, 1e-9));
      expect(r.value, closeTo(65, 1e-9));
    });
    test('hot day lowers p: ETc 8 gives p = 0.5 + 0.04 × (5 − 8) = 0.38', () {
      final r = readilyAvailableWater(fieldCapacity: 0.25, wiltingPoint: 0.12, rootDepthM: 1, pTable: 0.5, etcMm: 8);
      expect(r.steps.firstWhere((s) => s.id == 'p').value, closeTo(0.38, 1e-9));
    });
  });

  group('SPEC §6 worked example: one palm', () {
    // 8 × 8 m = 64 m², ET0 8 mm, Kc 0.95, Kr 0.8, no rain, Ea 0.90, LR 0.10
    // (ECw 1 dS/m, threshold 2.2: 1 / (11 − 1) = 0.10), two 60 L/h bubblers.
    final r = irrigate(IrrigationRequest(
      et0: fixedEt0(8),
      kc: 0.95,
      kr: 0.8,
      method: IrrigationMethod.bubbler,
      efficiency: 0.90,
      ecWater: 1,
      eceThreshold: 2.2,
      areaPerPlantM2: 64,
      emittersPerPlant: 2,
      emitterFlowLph: 60,
    ));

    test('net 6.1 mm, gross 7.5 mm', () {
      expect(r.netMm, closeTo(6.08, 0.005));
      expect(r.grossMm, closeTo(7.5, 0.01));
    });
    test('about 480 litres per palm per day', () {
      expect(r.litresPerPlantPerDay, closeTo(480, 1));
    });
    test('run the irrigation 4 hours a day', () {
      expect(r.runMinutesPerIrrigation, closeTo(240, 1));
      expect(r.intervalDays, 1);
    });
    test('every number is explained in the steps', () {
      final ids = r.steps.map((s) => s.id).toList();
      for (final id in ['kr', 'kc', 'etc', 'lr', 'ea', 'net', 'gross', 'litres', 'minutes']) {
        expect(ids, contains(id));
      }
    });
  });

  group('flood irrigation of a vegetable plot', () {
    final r = irrigate(IrrigationRequest(
      et0: fixedEt0(6),
      kc: 1.15,
      method: IrrigationMethod.flood,
      soilTexture: SoilTexture.loam,
      rootDepthM: 0.7,
      pTable: 0.4,
    ));

    test('uses the typical 60% efficiency and says it is an estimate', () {
      expect(r.efficiency, 0.60);
      expect(r.confidence, Confidence.estimate);
    });
    test('litres per m² equal gross mm: 1.15 × 6 / 0.6 = 11.5', () {
      expect(r.grossMm, closeTo(11.5, 1e-9));
    });
    test('irrigates every few days from the soil reserve (RAW / ETc)', () {
      // TAW = 1000 × 0.13 × 0.7 = 91; p = 0.4 + 0.04 × (5 − 6.9) = 0.324; RAW 29.5; /6.9 = 4 days.
      expect(r.intervalDays, 4);
    });
  });

  group('sandy soil and rain', () {
    test('sandy soil asks for two half irrigations', () {
      final r = irrigate(IrrigationRequest(
          et0: fixedEt0(7), kc: 1, method: IrrigationMethod.drip, soilTexture: SoilTexture.sand));
      expect(r.splitInTwo, isTrue);
    });
    test('enough rain means no irrigation that day', () {
      final r = irrigate(IrrigationRequest(
          et0: fixedEt0(2), kc: 1, method: IrrigationMethod.drip, rainMm: 120, rainPeriodDays: 7));
      expect(r.netMm, 0);
      expect(r.grossMm, 0);
    });
  });

  group('the weakest input decides the confidence', () {
    test('measured weather, lab soil, tested water and a known system: precise', () {
      final r = irrigate(IrrigationRequest(
        et0: fixedEt0(5, Confidence.precise),
        kc: 1,
        method: IrrigationMethod.drip,
        efficiency: 0.9,
        ecWater: 1,
        eceThreshold: 2,
        soilConfidence: Confidence.precise,
        waterConfidence: Confidence.precise,
      ));
      expect(r.confidence, Confidence.precise);
    });
    test('unknown water salinity makes it an estimate', () {
      final r = irrigate(IrrigationRequest(
          et0: fixedEt0(5, Confidence.precise), kc: 1, method: IrrigationMethod.drip, efficiency: 0.9,
          soilConfidence: Confidence.precise, waterConfidence: Confidence.precise));
      expect(r.confidence, Confidence.estimate);
    });
  });

  group('impossible inputs are refused with the field named', () {
    Matcher field(String f) => throwsA(isA<CalcInputError>().having((e) => e.field, 'field', f));
    IrrigationRequest base({double kc = 1, double? area, int? emitters, double? flow, double? eff}) => IrrigationRequest(
        et0: fixedEt0(6), kc: kc, method: IrrigationMethod.drip, areaPerPlantM2: area,
        emittersPerPlant: emitters, emitterFlowLph: flow, efficiency: eff);
    test('Kc of 2.5', () => expect(() => irrigate(base(kc: 2.5)), field('kc')));
    test('a 2000 m² plant', () => expect(() => irrigate(base(area: 2000)), field('areaPerPlantM2')));
    test('a 900 L/h emitter', () => expect(() => irrigate(base(area: 10, emitters: 2, flow: 900)), field('emitterFlowLph')));
    test('efficiency of 1.5', () => expect(() => irrigate(base(eff: 1.5)), field('efficiency')));
  });
}

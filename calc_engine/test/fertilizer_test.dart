import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

// Tomato, B16 Table 29: 2.8 kg N, 1.3 kg P2O5, 3.8 kg K2O per tonne of fruit.
const tomato = CropUptake(perTonne: Npk(2.8, 1.3, 3.8));
const urea = FertProduct(id: 'urea', n: 46, p2o5: 0, k2o: 0);
const dap = FertProduct(id: 'dap', n: 18, p2o5: 46, k2o: 0);
const sop = FertProduct(id: 'sop', n: 0, p2o5: 0, k2o: 50, s: 18);
const can = FertProduct(id: 'calcium_nitrate', n: 16, p2o5: 0, k2o: 0, ca: 20);

void main() {
  test('SPEC §7 example: 100 g N from urea (46 %) is 217 g of urea', () {
    expect(productKg(0.1, 46), closeTo(0.2174, 1e-4));
  });

  test('soil-test classes follow FAO Table 13', () {
    expect(classifySoilTest(4, fao13P), SoilClass.veryLow);
    expect(classifySoilTest(9, fao13P), SoilClass.low);
    expect(classifySoilTest(12, fao13P), SoilClass.medium);
    expect(classifySoilTest(20, fao13P), SoilClass.high);
    expect(classifySoilTest(30, fao13P), SoilClass.veryHigh);
    expect(classifySoilTest(120, fao13K), SoilClass.medium);
    expect(() => classifySoilTest(-1, fao13K), throwsA(isA<CalcInputError>()));
  });

  test('1 ha of tomato at 50 t/ha, no tests, broadcast: uptake, N ÷ 0.60, an estimate', () {
    final r = fertilizerNeed(const FertilizerRequest(areaM2: 10000, method: FertMethod.broadcast, uptake: tomato, targetYieldTPerHa: 50));
    expect(r.need.n, closeTo(140 / 0.60, 1e-9)); // 2.8 × 50 = 140 kg uptake
    expect(r.need.p2o5, closeTo(65, 1e-9));
    expect(r.need.k2o, closeTo(190, 1e-9));
    expect(r.confidence, Confidence.estimate);
    expect(r.steps.map((s) => s.id), containsAll(['uptake_n', 'n_need', 'p_factor']));
  });

  test('a rich soil test cuts P and K; well nitrate counts as N; drip saves 30 %', () {
    final r = fertilizerNeed(const FertilizerRequest(
      areaM2: 10000,
      method: FertMethod.fertigation,
      uptake: tomato,
      targetYieldTPerHa: 50,
      pClass: SoilClass.high,
      kClass: SoilClass.veryHigh,
      waterNo3NMgL: 10,
      irrigationMmSeason: 500,
    ));
    // Water N: 10 mg/L × 500 mm × 1 ha × 0.01 = 50 kg.
    expect(r.need.n, closeTo((140 / 0.60 - 50) * 0.7, 1e-9));
    expect(r.need.p2o5, closeTo(65 * 0.5 * 0.7, 1e-9));
    expect(r.need.k2o, 0);
    expect(r.confidence, Confidence.medium);
  });

  test('date palm by trees: g per tree per year × trees', () {
    final r = fertilizerNeed(const FertilizerRequest(
        areaM2: 10000, method: FertMethod.broadcast, treeRateG: Npk(525, 138, 540), trees: 121));
    expect(r.need.n, closeTo(0.525 * 121 / 0.60, 1e-9));
    expect(r.need.k2o, closeTo(0.540 * 121, 1e-9));
  });

  test('nutrients become products: DAP first (its N counts), then SOP, then urea', () {
    final items = toProducts(const Npk(100, 46, 50), pSource: dap, kSource: sop, nSource: urea);
    expect(items.map((i) => i.product.id), ['dap', 'sop', 'urea']);
    expect(items[0].kg, closeTo(100, 1e-9)); // 46 kg P2O5 / 46 %
    expect(items[1].kg, closeTo(100, 1e-9)); // 50 kg K2O / 50 %
    expect(items[2].kg, closeTo((100 - 18) / 0.46, 1e-9)); // N left after DAP's 18 kg
    expect(bags(101, 50), 3);
    expect(bags(100, 50), 2);
    expect(cost(items, {'dap': 0.3, 'urea': 0.2}), closeTo(100 * 0.3 + (82 / 0.46) * 0.2, 1e-9));
  });

  test('broadcast splits: P all at planting, N in basal + top-dressings, K split on sand', () {
    final loam = splitSeason(stageDays: [30, 40, 40, 25], method: FertMethod.broadcast);
    expect(loam.map((d) => d.dayOffset), [0, 30, 70]);
    expect(loam.fold<double>(0, (a, d) => a + d.share.n), closeTo(1, 1e-9));
    expect(loam.first.share.p2o5, 1);
    expect(loam.first.share.k2o, 1);
    final sand = splitSeason(stageDays: [30, 40, 40, 25], method: FertMethod.broadcast, sandy: true);
    expect(sand, hasLength(4));
    expect(sand.fold<double>(0, (a, d) => a + d.share.k2o), closeTo(1, 1e-9));
    final drip = splitSeason(stageDays: [30, 40, 40, 25], method: FertMethod.fertigation);
    expect(drip, hasLength(19));
    expect(drip.fold<double>(0, (a, d) => a + d.share.n), closeTo(1, 1e-9));
  });

  test('palm year: February and July broadcast; fertigation N 8 months, P and K 4 times', () {
    expect(splitTreeYear(FertMethod.broadcast).map((d) => d.dayOffset), [2, 7]);
    final f = splitTreeYear(FertMethod.fertigation);
    expect(f.fold<double>(0, (a, d) => a + d.share.n), closeTo(1, 1e-9));
    expect(f.fold<double>(0, (a, d) => a + d.share.p2o5), closeTo(1, 1e-9));
  });

  test('calcium nitrate must not share a tank with phosphate or sulphate', () {
    expect(tankWarnings([can, dap]), ['calcium_phosphate']);
    expect(tankWarnings([can, sop]), ['calcium_sulphate']);
    expect(tankWarnings([urea, dap]), isEmpty);
  });

  test('Omani average yield from the yearbook: tomato 2023-2025 ≈ 79 t/ha', () {
    final y = averageYieldTPerHa([
      (areaFeddan: 7494, productionT: 248798),
      (areaFeddan: 7138, productionT: 236965),
      (areaFeddan: 6781, productionT: 225488),
    ])!;
    expect(y, closeTo((248798 + 236965 + 225488) / (7494 + 7138 + 6781) / 0.42, 1e-9));
    expect(y, closeTo(79.05, 0.05));
    expect(averageYieldTPerHa(const []), isNull);
  });

  test('whole packs and their cost: 120 kg in 50 kg packs at 9.5 OMR is 3 packs, 28.5 OMR', () {
    final r = packsCost(120, 50, 9.5);
    expect(r.packs, 3);
    expect(r.cost, closeTo(28.5, 1e-9));
    expect(() => packsCost(1, 50, -1), throwsA(isA<CalcInputError>()));
  });

  test('refuses impossible inputs', () {
    expect(() => fertilizerNeed(const FertilizerRequest(areaM2: 0, method: FertMethod.broadcast)), throwsA(isA<CalcInputError>()));
    expect(() => fertilizerNeed(const FertilizerRequest(areaM2: 100, method: FertMethod.broadcast, uptake: tomato, targetYieldTPerHa: 900)),
        throwsA(isA<CalcInputError>()));
    expect(() => productKg(1, 0), throwsA(isA<CalcInputError>()));
  });
}

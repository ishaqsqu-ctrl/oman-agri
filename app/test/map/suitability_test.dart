import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/map/suitability.dart';

const _m = KnowledgeMeta(status: KnowledgeStatus.published, sourceId: 's');

// Tomato requirements from the seed: 7 / 20–27 / 35 °C, ≤2400 m, season 70–150 days.
const tomato = CropRequirements(
    tMin: 7, tOptLow: 20, tOptHigh: 27, tMax: 35, altMax: 2400, seasonDaysMin: 70, seasonDaysMax: 150, meta: _m);

EnvCell cell({double tavg = 24, double tmin = 18, double tmax = 30, int elev = 50, Map<int, double>? hot}) {
  final avg = List<double>.filled(12, tavg), lo = List<double>.filled(12, tmin), hi = List<double>.filled(12, tmax);
  hot?.forEach((m, t) {
    avg[m - 1] = t;
    hi[m - 1] = t + 8;
  });
  return EnvCell(col: 0, row: 0, elev: elev, tavg: avg, tmin: lo, tmax: hi);
}

void main() {
  test('soil now counts on the map: salty soil makes a good month conditional', () {
    const withSalt = CropRequirements(
        tMin: 7, tOptLow: 20, tOptHigh: 27, tMax: 35, seasonDaysMin: 70, eceThreshold: 2.5, eceSlope: 9.9, meta: _m);
    final c = EnvCell(col: 0, row: 0, elev: 50, tavg: List.filled(12, 24), tmin: List.filled(12, 18),
        tmax: List.filled(12, 30), ec: 6);
    final s = suitabilityOf(withSalt, c, plantMonth: 11)!;
    expect(s.klass, SuitClass.s3);
    expect(s.limiting!.factor, SuitFactor.salinity);
  });

  test('ideal place all year is highly suitable with no limiting factor', () {
    final s = suitabilityOf(tomato, cell(), plantMonth: 11)!;
    expect(s.klass, SuitClass.s1);
    expect(s.limiting, isNull);
    expect(s.isGood, isTrue);
  });

  test('the season covers ceil(70/30)=3 months; the weakest month decides', () {
    // July too hot: planting in May (May–Jul) fails, planting in Oct (Oct–Dec) is fine.
    final c = cell(hot: {7: 36});
    final may = suitabilityOf(tomato, c, plantMonth: 5)!;
    expect(may.klass, SuitClass.n);
    expect(may.limiting!.factor, SuitFactor.temperature);
    expect(may.limiting!.direction, Direction.tooHigh);
    expect(may.limiting!.month, 7);
    expect(suitabilityOf(tomato, c, plantMonth: 10)!.klass, SuitClass.s1);
  });

  test('monthly mean maximum above the limit is too hot even when the average is fine', () {
    final s = suitabilityOf(tomato, cell(tavg: 27, tmax: 36), plantMonth: 1)!;
    expect((s.klass, s.limiting!.direction), (SuitClass.n, Direction.tooHigh));
  });

  test('monthly mean minimum below the limit is too cold', () {
    final s = suitabilityOf(tomato, cell(tavg: 20, tmin: 6), plantMonth: 1)!;
    expect((s.klass, s.limiting!.direction), (SuitClass.n, Direction.tooLow));
  });

  test('altitude above the limit rules the place out', () {
    final s = suitabilityOf(tomato, cell(elev: 2500), plantMonth: 1)!;
    expect((s.klass, s.limiting!.factor), (SuitClass.n, SuitFactor.altitude));
  });

  test('season wraps across the new year', () {
    final c = cell(hot: {1: 36});
    expect(suitabilityOf(tomato, c, plantMonth: 12)!.limiting!.month, 1);
  });

  test('perennials and trees must cope with every month', () {
    const palm = CropRequirements(tMin: 10, tOptLow: 26, tOptHigh: 45, tMax: 52, seasonDaysMin: 365, meta: _m);
    final s = suitabilityOf(palm, cell(tavg: 30, tmin: 9, tmax: 40), plantMonth: 3)!;
    expect(s.limiting!.direction, Direction.tooLow);
  });

  test('missing temperature requirements give no estimate', () {
    expect(suitabilityOf(const CropRequirements(meta: _m), cell(), plantMonth: 1), isNull);
  });
}

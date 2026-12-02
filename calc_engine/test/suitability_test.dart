import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

// Tomato as reviewed in data/crop_requirements.csv (EcoCrop; FAO-29 Table 4).
const tomato = CropProfile(
  tMin: 7, tOptLow: 20, tOptHigh: 27, tMax: 35, seasonDays: 70,
  eceThreshold: 2.5, eceSlope: 9.9, phMin: 5, phMax: 7.5,
  textures: {'sand', 'loam', 'clay'}, altMax: 2400,
);

// A coastal plain resembling the Batinah: mild winter, very hot summer.
const tavg = [20.0, 21.0, 24.0, 28.0, 32.0, 34.0, 34.0, 33.0, 31.0, 28.0, 24.0, 21.0];
SiteData site({double elev = 20, double? ece, double? water, double? ph, String? texture, int? chill}) => SiteData(
      elevationM: elev,
      tavg: tavg,
      tmin: [for (final t in tavg) t - 5],
      tmax: [for (final t in tavg) t + 6],
      soilEce: ece,
      waterEc: water,
      ph: ph,
      texture: texture,
      chillHours: chill,
    );

void main() {
  group('temperature decides the planting months', () {
    final r = assessSuitability(tomato, site())!;

    test('tomato is highly suitable when planted October to February', () {
      expect(r.goodPlantingMonths, [1, 2, 10, 11, 12]);
      expect(monthRuns(r.goodPlantingMonths), [(10, 2)]);
      expect(r.klass, SuitClass.s1);
    });

    test('planted in March, the May heat ends the season: N, too hot in May', () {
      final m = r.byPlantingMonth[3]!;
      expect(m.klass, SuitClass.n);
      expect(m.limiting!.factor, SuitFactor.temperature);
      expect(m.limiting!.direction, Direction.tooHigh);
      expect(m.limiting!.month, 5);
      expect(m.limiting!.value, 38); // May's mean maximum
      expect(m.limiting!.limit, 35); // tomato's Tmax
    });

    test('a crop with no temperature data is not rated', () {
      expect(assessSuitability(const CropProfile(), site()), isNull);
    });
  });

  group('salinity by expected yield (Maas-Hoffman; FAO SB55 §6.6 bands)', () {
    SuitClass cls({double? ece, double? water}) => assessSuitability(tomato, site(ece: ece, water: water))!.klass;
    test('ECe 2 dS/m: full yield, S1', () => expect(cls(ece: 2), SuitClass.s1));
    test('ECe 5: yield 75 %, S2', () => expect(cls(ece: 5), SuitClass.s2));
    test('ECe 6: yield 65 %, S3', () => expect(cls(ece: 6), SuitClass.s3));
    test('ECe 9: yield 36 %, N', () => expect(cls(ece: 9), SuitClass.n));
    test('ECe 4.5: yield 80 %, still S1', () => expect(cls(ece: 4.5), SuitClass.s1));
    test('only well water at 3.2 dS/m: root zone 4.8, yield 77 %, S2', () => expect(cls(water: 3.2), SuitClass.s2));
    test('salinity is the limiting factor, with the numbers', () {
      final r = assessSuitability(tomato, site(ece: 6))!;
      expect(r.limiting!.factor, SuitFactor.salinity);
      expect(r.limiting!.value, 6);
      expect(r.limiting!.limit, 2.5);
    });
  });

  group('soil and altitude', () {
    test('pH outside the range is a manageable condition: S3, never N', () {
      expect(assessSuitability(tomato, site(ph: 7.2))!.klass, SuitClass.s1);
      expect(assessSuitability(tomato, site(ph: 7.8))!.klass, SuitClass.s3);
      expect(assessSuitability(tomato, site(ph: 8.6))!.klass, SuitClass.s3);
      expect(assessSuitability(tomato, site(ph: 4.0))!.limiting!.direction, Direction.tooLow);
    });
    test('a texture the crop is not listed for is S3, not N', () {
      const sandy = CropProfile(tMin: 7, tOptLow: 20, tOptHigh: 27, tMax: 35, seasonDays: 70, textures: {'loam'});
      expect(assessSuitability(sandy, site(texture: 'sand'))!.klass, SuitClass.s3);
    });
    test('above the crop\'s altitude limit nothing helps: N in every month', () {
      final r = assessSuitability(tomato, site(elev: 2500))!;
      expect(r.klass, SuitClass.n);
      expect(r.limiting!.factor, SuitFactor.altitude);
      expect(r.goodPlantingMonths, isEmpty);
    });
  });

  group('winter chill', () {
    const pomegranateLike = CropProfile(tMin: 4, tOptLow: 15, tOptHigh: 30, tMax: 45, seasonDays: 30, chillHoursMin: 200);
    test('160 of 200 hours is S3; 100 is N', () {
      expect(assessSuitability(pomegranateLike, site(chill: 160))!.klass, SuitClass.s3);
      expect(assessSuitability(pomegranateLike, site(chill: 100))!.klass, SuitClass.n);
    });
    test('unknown chill is listed, not guessed, and lowers confidence', () {
      final r = assessSuitability(pomegranateLike, site())!;
      expect(r.unknown, contains(SuitFactor.chill));
      expect(r.confidence, Confidence.estimate);
    });
  });

  group('the limiting factor', () {
    test('the worst class wins; ties go to the stronger factor', () {
      // Planting in September: temperature S2 is beaten by texture S3? No:
      // September's own heat (tmax 37 > 35) makes temperature N.
      const loamOnly = CropProfile(tMin: 7, tOptLow: 20, tOptHigh: 27, tMax: 35, seasonDays: 70, textures: {'loam'});
      final r = assessSuitability(loamOnly, site(texture: 'sand'))!;
      expect(r.byPlantingMonth[9]!.limiting!.factor, SuitFactor.temperature);
      // In the good months only texture limits: S3 because of texture.
      expect(r.byPlantingMonth[11]!.klass, SuitClass.s3);
      expect(r.byPlantingMonth[11]!.limiting!.factor, SuitFactor.texture);
    });
    test('unfamiliar crops carry the field-trial flag whatever their class', () {
      const strawberry = CropProfile(tMin: 7, tOptLow: 20, tOptHigh: 27, tMax: 35, seasonDays: 70, needsFieldTrial: true);
      expect(assessSuitability(strawberry, site())!.needsFieldTrial, isTrue);
    });
  });

  test('one planting month alone agrees with the full-year assessment', () {
    final full = assessSuitability(tomato, site(ece: 5))!;
    for (var m = 1; m <= 12; m++) {
      final one = assessPlantingMonth(tomato, site(ece: 5), m)!;
      expect(one.klass, full.byPlantingMonth[m]!.klass, reason: 'month $m');
      expect(one.limiting?.factor, full.byPlantingMonth[m]!.limiting?.factor);
    }
    expect(assessPlantingMonth(const CropProfile(), site(), 1), isNull);
    expect(() => assessPlantingMonth(tomato, site(), 13), throwsA(isA<CalcInputError>()));
  });

  group('month runs', () {
    test('wraps over the new year', () => expect(monthRuns([11, 12, 1, 2, 3]), [(11, 3)]));
    test('all year', () => expect(monthRuns([for (var m = 1; m <= 12; m++) m]), [(1, 12)]));
    test('two separate seasons', () => expect(monthRuns([3, 4, 9]), [(3, 4), (9, 9)]));
    test('none', () => expect(monthRuns([]), isEmpty));
  });

  test('impossible pH is refused', () {
    expect(() => assessSuitability(tomato, site(ph: 15)), throwsA(isA<CalcInputError>()));
  });
}

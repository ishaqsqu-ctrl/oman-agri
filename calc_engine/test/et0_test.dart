// Each expected value is the result printed in the worked example of
// FAO Irrigation and Drainage Paper 56 (1998) named in the test.
import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

void main() {
  group('FAO-56 chapter 3 worked examples', () {
    test('Example 2: pressure and γ at 1800 m are 81.8 kPa and 0.054 kPa/°C', () {
      final p = atmosphericPressure(1800);
      expect(p, closeTo(81.8, 0.05));
      expect(psychrometricConstant(p), closeTo(0.054, 0.0005));
    });

    test('Example 3: es for Tmax 24.5 and Tmin 15 °C is 2.39 kPa', () {
      expect(saturationVapourPressure(24.5), closeTo(3.075, 0.001));
      expect(saturationVapourPressure(15), closeTo(1.705, 0.001));
      expect(meanSaturationVapourPressure(24.5, 15), closeTo(2.39, 0.005));
    });

    test('Example 5: ea from Tmax 25, Tmin 18 °C, RHmax 82, RHmin 54 % is 1.70 kPa', () {
      final r = actualVapourPressure(tmax: 25, tmin: 18, rhMax: 82, rhMin: 54);
      expect(r.ea, closeTo(1.70, 0.005));
      expect(r.source, HumiditySource.rhMaxMin);
    });

    test('Example 8: Ra at 20° S on 3 September is 32.2 MJ/m²/day', () {
      // 3 September = day 246.
      expect(extraterrestrialRadiation(latitudeDeg: -20, dayOfYear: 246), closeTo(32.2, 0.05));
    });

    test('Example 9: daylight at 20° S on 3 September is 11.7 h', () {
      expect(daylightHours(latitudeDeg: -20, dayOfYear: 246), closeTo(11.7, 0.05));
    });

    test('Example 14: 3.2 m/s at 10 m is 2.4 m/s at 2 m', () {
      expect(windAt2m(3.2, 10), closeTo(2.4, 0.01));
    });
  });

  group('FAO-56 Example 18: ET0 for Brussels, 6 July', () {
    // 50°48' N, 100 m; Tmax 21.5, Tmin 12.3 °C; RHmax 84, RHmin 63 %;
    // wind 10 km/h at 10 m; 9.25 h of sunshine.
    final w = DailyWeather(
      date: DateTime.utc(2026, 7, 6),
      latitudeDeg: 50.8,
      elevationM: 100,
      tmax: 21.5,
      tmin: 12.3,
      rhMax: 84,
      rhMin: 63,
      wind: 10 / 3.6,
      windHeightM: 10,
      sunshineHours: 9.25,
      measured: true,
    );
    final r = et0PenmanMonteith(w);
    double step(String id) => r.steps.firstWhere((s) => s.id == id).value;

    test('intermediate values match the example', () {
      expect(step('delta'), closeTo(0.122, 0.001));
      expect(step('gamma'), closeTo(0.0666, 0.0002));
      expect(step('es'), closeTo(1.997, 0.005));
      expect(step('ea'), closeTo(1.409, 0.005));
      expect(step('u2'), closeTo(2.078, 0.005));
      expect(step('ra'), closeTo(41.09, 0.05));
      expect(step('daylight_hours'), closeTo(16.1, 0.05));
      expect(step('rs'), closeTo(22.07, 0.05));
      expect(step('rn'), closeTo(13.28, 0.1));
    });

    test('ET0 is 3.9 mm/day', () {
      expect(r.value, closeTo(3.9, 0.05));
    });

    test('measured station data gives a precise result with every step traced', () {
      expect(r.confidence, Confidence.precise);
      expect(r.steps.last.id, 'et0');
      expect(r.steps.every((s) => s.source.startsWith('FAO-56')), isTrue);
    });
  });

  group('missing data follows FAO-56 and lowers confidence', () {
    final base = DailyWeather(
      date: DateTime.utc(2026, 7, 6),
      latitudeDeg: 23.6, // Muscat
      elevationM: 15,
      tmax: 41,
      tmin: 31,
      rhMax: 70,
      rhMin: 30,
      wind: 3,
      solar: 25,
    );

    test('forecast data with every input is medium confidence', () {
      expect(et0PenmanMonteith(base).confidence, Confidence.medium);
    });

    test('no wind uses 2 m/s and becomes an estimate', () {
      final w = DailyWeather(
          date: base.date, latitudeDeg: 23.6, elevationM: 15, tmax: 41, tmin: 31, rhMax: 70, rhMin: 30, solar: 25);
      final r = et0PenmanMonteith(w);
      expect(r.steps.firstWhere((s) => s.id == 'u2').value, 2.0);
      expect(r.confidence, Confidence.estimate);
    });

    test('no radiation uses the temperature range (eq. 50)', () {
      final w = DailyWeather(
          date: base.date, latitudeDeg: 23.6, elevationM: 15, tmax: 41, tmin: 31, rhMax: 70, rhMin: 30, wind: 3);
      final r = et0PenmanMonteith(w);
      expect(r.steps.firstWhere((s) => s.id == 'rs').source, 'FAO-56 eq. 50');
      expect(r.confidence, Confidence.estimate);
    });

    test('a hot dry Muscat summer day gives a plausible ET0 (6-12 mm)', () {
      expect(et0PenmanMonteith(base).value, inInclusiveRange(6, 12));
    });
  });

  group('Hargreaves (eq. 52)', () {
    test('matches the equation by hand for the Brussels day', () {
      // Tmean 16.9, Tmax − Tmin 9.2, Ra 41.09:
      // 0.0023 × 34.7 × √9.2 × 0.408 × 41.09 = 4.06 mm/day.
      final r = et0Hargreaves(date: DateTime.utc(2026, 7, 6), latitudeDeg: 50.8, tmax: 21.5, tmin: 12.3);
      expect(r.value, closeTo(4.06, 0.02));
      expect(r.confidence, Confidence.estimate);
    });
  });

  group('impossible weather is refused with the field named', () {
    DailyWeather w({double tmax = 30, double tmin = 20, double? rhMin, double? rhMax, double? wind}) => DailyWeather(
        date: DateTime.utc(2026, 1, 1), latitudeDeg: 23, elevationM: 0, tmax: tmax, tmin: tmin, rhMin: rhMin, rhMax: rhMax, wind: wind);
    Matcher field(String f) => throwsA(isA<CalcInputError>().having((e) => e.field, 'field', f));

    test('minimum above maximum', () => expect(() => et0PenmanMonteith(w(tmax: 20, tmin: 25)), field('tmin')));
    test('temperature of 70 °C', () => expect(() => et0PenmanMonteith(w(tmax: 70)), field('tmax')));
    test('humidity of 120 %', () => expect(() => et0PenmanMonteith(w(rhMax: 120, rhMin: 50)), field('rhMax')));
    test('wind of 60 m/s', () => expect(() => et0PenmanMonteith(w(wind: 60)), field('wind')));
  });
}

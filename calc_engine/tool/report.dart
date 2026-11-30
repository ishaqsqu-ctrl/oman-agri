// Prints the engine's results next to the published values, and three field
// cases for the owner to judge (PLAN step 1.2). Run: dart run tool/report.dart
import 'package:calc_engine/calc_engine.dart';

String f(double? v, [int d = 2]) => v == null ? '—' : v.toStringAsFixed(d);

void main() {
  final w = DailyWeather(
    date: DateTime.utc(2026, 7, 6), latitudeDeg: 50.8, elevationM: 100, tmax: 21.5, tmin: 12.3,
    rhMax: 84, rhMin: 63, wind: 10 / 3.6, windHeightM: 10, sunshineHours: 9.25, measured: true);
  final pm = et0PenmanMonteith(w);
  double s(String id) => pm.steps.firstWhere((x) => x.id == id).value;
  final p = atmosphericPressure(1800);
  final rows = [
    ('FAO-56 Ex. 2', 'Pressure at 1800 m (kPa)', 81.8, p),
    ('FAO-56 Ex. 2', 'γ at 1800 m (kPa/°C)', 0.054, psychrometricConstant(p)),
    ('FAO-56 Ex. 3', 'es, Tmax 24.5 / Tmin 15 (kPa)', 2.39, meanSaturationVapourPressure(24.5, 15)),
    ('FAO-56 Ex. 5', 'ea from RH (kPa)', 1.70, actualVapourPressure(tmax: 25, tmin: 18, rhMax: 82, rhMin: 54).ea),
    ('FAO-56 Ex. 8', 'Ra, 20° S, 3 Sep (MJ/m²)', 32.2, extraterrestrialRadiation(latitudeDeg: -20, dayOfYear: 246)),
    ('FAO-56 Ex. 9', 'Daylight, 20° S, 3 Sep (h)', 11.7, daylightHours(latitudeDeg: -20, dayOfYear: 246)),
    ('FAO-56 Ex. 14', 'Wind 3.2 m/s at 10 m → 2 m', 2.4, windAt2m(3.2, 10)),
    ('FAO-56 Ex. 18', 'Δ (kPa/°C)', 0.122, s('delta')),
    ('FAO-56 Ex. 18', 'ea (kPa)', 1.409, s('ea')),
    ('FAO-56 Ex. 18', 'Ra (MJ/m²)', 41.09, s('ra')),
    ('FAO-56 Ex. 18', 'Rs (MJ/m²)', 22.07, s('rs')),
    ('FAO-56 Ex. 18', 'Rn (MJ/m²)', 13.28, s('rn')),
    ('FAO-56 Ex. 18', 'ET0 (mm/day)', 3.9, pm.value),
  ];
  print('| Source | Quantity | Published | Engine |');
  print('| --- | --- | --- | --- |');
  for (final (src, q, pub, eng) in rows) {
    print('| $src | $q | $pub | ${f(eng, 3)} |');
  }

  final palm = irrigate(IrrigationRequest(
      et0: Traced(8, const [], Confidence.medium), kc: 0.95, kr: 0.8, method: IrrigationMethod.bubbler,
      efficiency: 0.9, ecWater: 1, eceThreshold: 2.2, areaPerPlantM2: 64, emittersPerPlant: 2, emitterFlowLph: 60));
  print('\nSPEC §6 palm: ${f(palm.grossMm)} mm gross, ${f(palm.litresPerPlantPerDay, 0)} L/day '
      '(SPEC: 480), ${f(palm.runMinutesPerIrrigation! / 60, 1)} h (SPEC: 4 h)');

  // Field cases. Temperatures: WorldClim monthly means for the map cell
  // (the app's oman_env.json). ET0 by Hargreaves, the method for
  // temperature-only data. No salinity, no rain, Kr 1 (full cover).
  print('\n| Case | ET0 mm/day | ETc mm/day | Litres/plant/day | Run time |');
  print('| --- | --- | --- | --- | --- |');
  void field(String name, DateTime day, double lat, double tmax, double tmin, double kc, double area, int n, double q) {
    final et0 = et0Hargreaves(date: day, latitudeDeg: lat, tmax: tmax, tmin: tmin);
    final r = irrigate(IrrigationRequest(et0: et0, kc: kc, method: IrrigationMethod.drip, areaPerPlantM2: area,
        emittersPerPlant: n, emitterFlowLph: q));
    final m = r.runMinutesPerIrrigation!;
    print('| $name | ${f(et0.value, 1)} | ${f(r.etcMm, 1)} | ${f(r.litresPerPlantPerDay, 0)} | '
        '${m >= 90 ? "${f(m / 60, 1)} h" : "${f(m, 0)} min"} |');
  }

  field('Date palm, Nizwa, 15 July (8×8 m, 2 × 60 L/h)', DateTime.utc(2026, 7, 15), 22.93, 38.4, 26.8, 0.95, 64, 2, 60);
  field('Date palm, Nizwa, 15 January (same)', DateTime.utc(2026, 1, 15), 22.93, 23.8, 12.6, 0.95, 64, 2, 60);
  final tomato = KcCurve(initialDays: 30, developmentDays: 40, midDays: 40, lateDays: 25, kcIni: 0.60, kcMid: 1.15, kcEnd: 0.80);
  field('Tomato, Sohar, day 80 ≈ 20 Dec, planted 1 Oct (0.5 m², 1 × 4 L/h)', DateTime.utc(2026, 12, 20), 24.36, 24.9,
      14.5, tomato.onDay(80), 0.5, 1, 4);
}

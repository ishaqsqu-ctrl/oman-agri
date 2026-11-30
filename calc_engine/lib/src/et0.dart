/// Reference evapotranspiration ET0 (mm/day), FAO Irrigation and Drainage
/// Paper 56 (Allen, Pereira, Raes & Smith, 1998), chapters 3 and 4.
/// Equation numbers below are FAO-56's. SPEC §6 step 1.
library;

import 'dart:math' as math;

import 'trace.dart';
import 'units.dart';

const _src = 'FAO-56';

// ---------------------------------------------------------------------------
// Atmospheric parameters (chapter 3)

/// Atmospheric pressure (kPa) at elevation z (m). Eq. 7.
double atmosphericPressure(double elevationM) => 101.3 * math.pow((293 - 0.0065 * elevationM) / 293, 5.26);

/// Psychrometric constant γ (kPa/°C). Eq. 8.
double psychrometricConstant(double pressureKPa) => 0.665e-3 * pressureKPa;

/// Saturation vapour pressure e°(T) (kPa) at air temperature T (°C). Eq. 11.
double saturationVapourPressure(double t) => 0.6108 * math.exp(17.27 * t / (t + 237.3));

/// Mean saturation vapour pressure es (kPa) for a day. Eq. 12.
double meanSaturationVapourPressure(double tmax, double tmin) =>
    (saturationVapourPressure(tmax) + saturationVapourPressure(tmin)) / 2;

/// Slope of the saturation vapour pressure curve Δ (kPa/°C) at T. Eq. 13.
double vapourPressureSlope(double t) => 4098 * saturationVapourPressure(t) / math.pow(t + 237.3, 2);

/// How the actual vapour pressure was obtained, best first (FAO-56 ch. 3).
enum HumiditySource { dewPoint, rhMaxMin, rhMax, rhMean, tminAsDewPoint }

/// Actual vapour pressure ea (kPa) from whatever humidity data exists.
/// Eqs. 14, 17, 18, 19; with none, Tdew is taken as Tmin (ch. 3 and Annex 6),
/// which overstates ea in arid places, so the result is then marked estimate.
({double ea, HumiditySource source}) actualVapourPressure({
  required double tmax,
  required double tmin,
  double? tdew,
  double? rhMax,
  double? rhMin,
  double? rhMean,
}) {
  if (tdew != null) return (ea: saturationVapourPressure(tdew), source: HumiditySource.dewPoint);
  if (rhMax != null && rhMin != null) {
    return (
      ea: (saturationVapourPressure(tmin) * rhMax / 100 + saturationVapourPressure(tmax) * rhMin / 100) / 2,
      source: HumiditySource.rhMaxMin,
    );
  }
  if (rhMax != null) return (ea: saturationVapourPressure(tmin) * rhMax / 100, source: HumiditySource.rhMax);
  if (rhMean != null) {
    return (ea: rhMean / 100 * meanSaturationVapourPressure(tmax, tmin), source: HumiditySource.rhMean);
  }
  return (ea: saturationVapourPressure(tmin), source: HumiditySource.tminAsDewPoint);
}

/// Wind speed at 2 m (m/s) from a reading at height z (m). Eq. 47.
double windAt2m(double uz, double heightM) =>
    heightM == 2 ? uz : uz * 4.87 / math.log(67.8 * heightM - 5.42);

// ---------------------------------------------------------------------------
// Radiation (chapter 3)

const _gsc = 0.0820; // solar constant, MJ m-2 min-1
const _sigma = 4.903e-9; // Stefan-Boltzmann, MJ K-4 m-2 day-1

double _rad(double deg) => deg * math.pi / 180;

/// Sunset hour angle ωs (rad). Eqs. 23-25 inputs.
double _sunsetAngle(double latRad, double decl) {
  final x = (-math.tan(latRad) * math.tan(decl)).clamp(-1.0, 1.0);
  return math.acos(x);
}

double _declination(int doy) => 0.409 * math.sin(2 * math.pi * doy / 365 - 1.39); // eq. 24
double _inverseDistance(int doy) => 1 + 0.033 * math.cos(2 * math.pi * doy / 365); // eq. 23

/// Extraterrestrial radiation Ra (MJ m-2 day-1). Eq. 21.
double extraterrestrialRadiation({required double latitudeDeg, required int dayOfYear}) {
  final phi = _rad(latitudeDeg);
  final d = _declination(dayOfYear);
  final ws = _sunsetAngle(phi, d);
  return 24 * 60 / math.pi * _gsc * _inverseDistance(dayOfYear) *
      (ws * math.sin(phi) * math.sin(d) + math.cos(phi) * math.cos(d) * math.sin(ws));
}

/// Daylight hours N. Eq. 34.
double daylightHours({required double latitudeDeg, required int dayOfYear}) =>
    24 / math.pi * _sunsetAngle(_rad(latitudeDeg), _declination(dayOfYear));

/// Solar radiation Rs (MJ m-2 day-1) from sunshine hours n (Angstrom). Eq. 35,
/// default as = 0.25, bs = 0.50.
double solarFromSunshine({required double ra, required double sunshineHours, required double daylight}) =>
    (0.25 + 0.50 * sunshineHours / daylight) * ra;

/// Solar radiation from the temperature range (Hargreaves). Eq. 50:
/// kRs = 0.16 for interior and 0.19 for coastal locations.
double solarFromTemperature({required double ra, required double tmax, required double tmin, required bool coastal}) =>
    (coastal ? 0.19 : 0.16) * math.sqrt(tmax - tmin) * ra;

/// Clear-sky radiation Rso (MJ m-2 day-1). Eq. 37.
double clearSkyRadiation(double ra, double elevationM) => (0.75 + 2e-5 * elevationM) * ra;

/// Net longwave radiation Rnl (MJ m-2 day-1). Eq. 39. Rs/Rso is capped at 1.
double netLongwave({required double tmax, required double tmin, required double ea, required double rs, required double rso}) {
  final ratio = (rs / rso).clamp(0.0, 1.0);
  final tk = (math.pow(tmax + 273.16, 4) + math.pow(tmin + 273.16, 4)) / 2;
  return _sigma * tk * (0.34 - 0.14 * math.sqrt(ea)) * (1.35 * ratio - 0.35);
}

// ---------------------------------------------------------------------------
// Daily weather in, ET0 out

/// One day of weather at a place. Temperatures °C, humidity %, wind m/s at
/// [windHeightM], radiation MJ m-2 day-1, sunshine hours.
class DailyWeather {
  const DailyWeather({
    required this.date,
    required this.latitudeDeg,
    required this.elevationM,
    required this.tmax,
    required this.tmin,
    this.tdew,
    this.rhMax,
    this.rhMin,
    this.rhMean,
    this.wind,
    this.windHeightM = 2,
    this.solar,
    this.sunshineHours,
    this.coastal = false,
    this.soilHeatFlux = 0,
    this.measured = false,
  });

  final DateTime date;
  final double latitudeDeg, elevationM, tmax, tmin;
  final double? tdew, rhMax, rhMin, rhMean, wind, solar, sunshineHours;
  final double windHeightM;

  /// Coastal sites (Batinah, Dhofar coast) use kRs = 0.19 in eq. 50.
  final bool coastal;

  /// G (MJ m-2 day-1); zero for daily steps (eq. 42). Monthly steps use eq. 43.
  final double soilHeatFlux;

  /// True for station measurements; false for forecasts and model data.
  final bool measured;

  int get dayOfYear => date.difference(DateTime.utc(date.year, 1, 1)).inDays + 1;
}

/// Refuses weather that cannot be real, naming the input (SPEC §6: sanity bounds).
void checkWeather(DailyWeather w) {
  void bad(String field, String why) => throw CalcInputError(field, why);
  if (w.latitudeDeg.abs() > 66) bad('latitude', 'latitude ${w.latitudeDeg} is outside the range FAO-56 radiation equations cover');
  if (w.elevationM < -450 || w.elevationM > 6000) bad('elevation', 'elevation ${w.elevationM} m is not plausible');
  if (w.tmax < -30 || w.tmax > 60) bad('tmax', 'maximum temperature ${w.tmax} °C is not plausible');
  if (w.tmin < -40 || w.tmin > 45) bad('tmin', 'minimum temperature ${w.tmin} °C is not plausible');
  if (w.tmin > w.tmax) bad('tmin', 'minimum temperature ${w.tmin} is above the maximum ${w.tmax}');
  for (final (n, v) in [('rhMax', w.rhMax), ('rhMin', w.rhMin), ('rhMean', w.rhMean)]) {
    if (v != null && (v < 0 || v > 100)) bad(n, 'relative humidity $v % must be between 0 and 100');
  }
  if (w.rhMax != null && w.rhMin != null && w.rhMin! > w.rhMax!) bad('rhMin', 'minimum humidity is above the maximum');
  if (w.tdew != null && w.tdew! > w.tmax) bad('tdew', 'dew point ${w.tdew} is above the maximum temperature');
  if (w.wind != null && (w.wind! < 0 || w.wind! > 40)) bad('wind', 'wind ${w.wind} m/s is not plausible');
  if (w.solar != null && (w.solar! < 0 || w.solar! > 45)) bad('solar', 'solar radiation ${w.solar} MJ/m² is not plausible');
  if (w.sunshineHours != null && (w.sunshineHours! < 0 || w.sunshineHours! > 24)) {
    bad('sunshineHours', 'sunshine ${w.sunshineHours} h is not plausible');
  }
}

/// ET0 by FAO Penman-Monteith (eq. 6), using the best data available and
/// FAO-56's procedures for what is missing:
/// - no wind: u2 = 2 m/s, the world average FAO-56 recommends (ch. 3);
/// - no radiation or sunshine: Rs from the temperature range (eq. 50);
/// - no humidity: Tdew ≈ Tmin.
/// Each fallback lowers the confidence and is listed in the steps.
Traced et0PenmanMonteith(DailyWeather w) {
  checkWeather(w);
  final steps = <CalcStep>[];
  final conf = <Confidence>[w.measured ? Confidence.precise : Confidence.medium];
  void step(String id, String f, double v, String unit, String s) =>
      steps.add(CalcStep(id: id, formula: f, value: v, unit: unit, source: '$_src $s'));

  final tmean = (w.tmax + w.tmin) / 2;
  final p = atmosphericPressure(w.elevationM);
  final gamma = psychrometricConstant(p);
  final delta = vapourPressureSlope(tmean);
  final es = meanSaturationVapourPressure(w.tmax, w.tmin);
  final hum = actualVapourPressure(tmax: w.tmax, tmin: w.tmin, tdew: w.tdew, rhMax: w.rhMax, rhMin: w.rhMin, rhMean: w.rhMean);
  if (hum.source == HumiditySource.tminAsDewPoint) conf.add(Confidence.estimate);
  final ea = math.min(hum.ea, es); // ea cannot exceed es
  final u2 = w.wind == null ? 2.0 : windAt2m(w.wind!, w.windHeightM);
  if (w.wind == null) conf.add(Confidence.estimate);

  final ra = extraterrestrialRadiation(latitudeDeg: w.latitudeDeg, dayOfYear: w.dayOfYear);
  final double rs;
  if (w.solar != null) {
    rs = w.solar!;
    step('rs', 'Rs (given)', rs, 'MJ/m²/day', 'ch. 3');
  } else if (w.sunshineHours != null) {
    final n = daylightHours(latitudeDeg: w.latitudeDeg, dayOfYear: w.dayOfYear);
    rs = solarFromSunshine(ra: ra, sunshineHours: w.sunshineHours!, daylight: n);
    step('daylight_hours', 'N = 24/π · ωs', n, 'h', 'eq. 34');
    step('rs', 'Rs = (0.25 + 0.50 n/N) Ra', rs, 'MJ/m²/day', 'eq. 35');
  } else {
    rs = solarFromTemperature(ra: ra, tmax: w.tmax, tmin: w.tmin, coastal: w.coastal);
    conf.add(Confidence.estimate);
    step('rs', 'Rs = kRs √(Tmax − Tmin) Ra', rs, 'MJ/m²/day', 'eq. 50');
  }
  final rso = clearSkyRadiation(ra, w.elevationM);
  final rns = 0.77 * rs; // eq. 38, albedo 0.23
  final rnl = netLongwave(tmax: w.tmax, tmin: w.tmin, ea: ea, rs: rs, rso: rso);
  final rn = rns - rnl; // eq. 40
  final g = w.soilHeatFlux;

  final et0 = (0.408 * delta * (rn - g) + gamma * 900 / (tmean + 273) * u2 * (es - ea)) /
      (delta + gamma * (1 + 0.34 * u2));

  step('pressure', 'P = 101.3 ((293 − 0.0065 z)/293)^5.26', p, 'kPa', 'eq. 7');
  step('gamma', 'γ = 0.665×10⁻³ P', gamma, 'kPa/°C', 'eq. 8');
  step('delta', 'Δ = 4098 e°(T)/(T + 237.3)²', delta, 'kPa/°C', 'eq. 13');
  step('es', 'es = [e°(Tmax) + e°(Tmin)]/2', es, 'kPa', 'eq. 12');
  step('ea', switch (hum.source) {
    HumiditySource.dewPoint => 'ea = e°(Tdew)',
    HumiditySource.rhMaxMin => 'ea = [e°(Tmin) RHmax + e°(Tmax) RHmin]/200',
    HumiditySource.rhMax => 'ea = e°(Tmin) RHmax/100',
    HumiditySource.rhMean => 'ea = RHmean/100 · es',
    HumiditySource.tminAsDewPoint => 'ea = e°(Tmin) (no humidity data)',
  }, ea, 'kPa', switch (hum.source) {
    HumiditySource.dewPoint => 'eq. 14',
    HumiditySource.rhMaxMin => 'eq. 17',
    HumiditySource.rhMax => 'eq. 18',
    HumiditySource.rhMean => 'eq. 19',
    HumiditySource.tminAsDewPoint => 'eq. 48 note',
  });
  step('u2', w.wind == null ? 'u2 = 2 m/s (no wind data)' : 'u2 = uz · 4.87/ln(67.8 z − 5.42)', u2, 'm/s', 'eq. 47');
  step('ra', 'Ra = 24·60/π Gsc dr [ωs sinφ sinδ + cosφ cosδ sinωs]', ra, 'MJ/m²/day', 'eq. 21');
  step('rso', 'Rso = (0.75 + 2×10⁻⁵ z) Ra', rso, 'MJ/m²/day', 'eq. 37');
  step('rns', 'Rns = (1 − 0.23) Rs', rns, 'MJ/m²/day', 'eq. 38');
  step('rnl', 'Rnl = σ T⁴ (0.34 − 0.14√ea)(1.35 Rs/Rso − 0.35)', rnl, 'MJ/m²/day', 'eq. 39');
  step('rn', 'Rn = Rns − Rnl', rn, 'MJ/m²/day', 'eq. 40');
  step('et0', 'ET0 = [0.408 Δ(Rn − G) + γ 900/(T+273) u2 (es − ea)] / [Δ + γ(1 + 0.34 u2)]', et0, 'mm/day', 'eq. 6');

  _checkEt0(et0);
  // FAO-56 notes small negative values can occur on cold humid nights; the
  // crop then uses no water, so clamp at zero.
  return Traced(math.max(0.0, et0), steps, Confidence.weakest(conf));
}

/// ET0 by Hargreaves (eq. 52), for days with temperature only (SPEC §6 step 1).
/// Ra is converted to mm/day of evaporation equivalent with 0.408 (eq. 20).
Traced et0Hargreaves({
  required DateTime date,
  required double latitudeDeg,
  required double tmax,
  required double tmin,
}) {
  checkWeather(DailyWeather(date: date, latitudeDeg: latitudeDeg, elevationM: 0, tmax: tmax, tmin: tmin));
  final doy = date.difference(DateTime.utc(date.year, 1, 1)).inDays + 1;
  final ra = extraterrestrialRadiation(latitudeDeg: latitudeDeg, dayOfYear: doy);
  final tmean = (tmax + tmin) / 2;
  final et0 = 0.0023 * (tmean + 17.8) * math.sqrt(tmax - tmin) * 0.408 * ra;
  _checkEt0(et0);
  return Traced(et0, [
    CalcStep(id: 'ra', formula: 'Ra = 24·60/π Gsc dr [ωs sinφ sinδ + cosφ cosδ sinωs]', value: ra, unit: 'MJ/m²/day', source: '$_src eq. 21'),
    CalcStep(id: 'et0', formula: 'ET0 = 0.0023 (Tmean + 17.8) √(Tmax − Tmin) · 0.408 Ra', value: et0, unit: 'mm/day', source: '$_src eq. 52'),
  ], Confidence.estimate);
}

void _checkEt0(double et0) {
  // FAO-56 Table 2: ET0 of hot dry regions reaches 6-8 mm/day, rarely above
  // about 15. Anything above 20 means the inputs are wrong.
  if (et0.isNaN || et0 > 20) throw CalcInputError('et0', 'computed ET0 ${et0.toStringAsFixed(1)} mm/day is not plausible');
}

/// Crop suitability of a place (SPEC §4), after the FAO framework for land
/// evaluation (FAO Soils Bulletin 32, 1976): each land quality is rated, and
/// the weakest one decides the class (the law of the limiting factor).
///
/// Classes: S1 highly suitable, S2 suitable, S3 suitable with conditions,
/// N not suitable. The thresholds that turn a measure into a class are listed
/// with each factor below; those not printed in a source are marked
/// "NEEDS OWNER REVIEW".
library;

import 'dart:math' as math;

import 'trace.dart';
import 'units.dart';
import 'soil_test.dart';

enum SuitClass {
  s1,
  s2,
  s3,
  n;

  bool get isSuitable => this != SuitClass.n;

  /// The worse of two classes.
  SuitClass worse(SuitClass o) => index >= o.index ? this : o;
}

enum SuitFactor { altitude, temperature, salinity, ph, chill, texture }

/// Which side of the crop's range the place is on.
enum Direction { tooLow, tooHigh, none }

/// What the crop needs. Temperatures °C (monthly means), ECe dS/m, altitude m.
class CropProfile {
  const CropProfile({
    this.tMin,
    this.tOptLow,
    this.tOptHigh,
    this.tMax,
    this.seasonDays,
    this.eceThreshold,
    this.eceSlope,
    this.phMin,
    this.phMax,
    this.textures = const {},
    this.altMax,
    this.chillHoursMin,
    this.needsFieldTrial = false,
  });

  final double? tMin, tOptLow, tOptHigh, tMax;
  final int? seasonDays;
  final double? eceThreshold, eceSlope;
  final double? phMin, phMax;

  /// 'sand', 'loam', 'clay' (FAO three-class texture).
  final Set<String> textures;
  final double? altMax;
  final int? chillHoursMin;

  /// SPEC §4: unfamiliar crops are shown "needs a field trial" until an Omani
  /// trial is published, whatever the class.
  final bool needsFieldTrial;

  bool get hasTemperature => tMin != null && tOptLow != null && tOptHigh != null && tMax != null;
}

/// What is known about the place. Monthly lists start in January.
class SiteData {
  const SiteData({
    required this.elevationM,
    required this.tavg,
    required this.tmin,
    required this.tmax,
    this.soilEce,
    this.waterEc,
    this.ph,
    this.texture,
    this.chillHours,
  });

  final double elevationM;
  final List<double> tavg, tmin, tmax;
  final double? soilEce, waterEc, ph;
  final String? texture;
  final int? chillHours;
}

/// One factor's rating, with the numbers behind it for the explanation.
class FactorRating {
  const FactorRating(this.factor, this.klass, {this.direction = Direction.none, this.value, this.limit, this.month});
  final SuitFactor factor;
  final SuitClass klass;
  final Direction direction;

  /// The place's value and the crop's limit that was crossed.
  final double? value, limit;

  /// For temperature: the month (1-12) that limits the season.
  final int? month;
}

class SuitabilityResult {
  const SuitabilityResult({
    required this.klass,
    required this.limiting,
    required this.factors,
    required this.byPlantingMonth,
    required this.unknown,
    required this.needsFieldTrial,
    required this.confidence,
  });

  /// The class in the best planting month.
  final SuitClass klass;

  /// The factor that sets [klass]; null when every known factor is S1.
  final FactorRating? limiting;

  /// Month-independent factors, and temperature for the best month.
  final List<FactorRating> factors;

  /// Class and limiting factor for planting in each month (1-12).
  final Map<int, ({SuitClass klass, FactorRating? limiting})> byPlantingMonth;

  /// Factors that could not be rated for lack of data.
  final List<SuitFactor> unknown;
  final bool needsFieldTrial;
  final Confidence confidence;

  /// Months (1-12) in which planting is S1 or S2.
  List<int> get goodPlantingMonths => [
        for (final e in byPlantingMonth.entries)
          if (e.value.klass == SuitClass.s1 || e.value.klass == SuitClass.s2) e.key,
      ]..sort();
}

// ---------------------------------------------------------------------------
// Factor ratings

/// EcoCrop temperature response (Hijmans et al. 2001): 0 at or beyond the
/// absolute limits, 1 inside the optimum, linear between.
double temperatureResponse(CropProfile c, double t) {
  final lo = c.tMin!, ol = c.tOptLow!, oh = c.tOptHigh!, hi = c.tMax!;
  if (t <= lo || t >= hi) return 0;
  if (t < ol) return (t - lo) / (ol - lo);
  if (t > oh) return (hi - t) / (hi - oh);
  return 1;
}

/// A factor's relative productivity (0-1) to its class, after FAO Soils
/// Bulletin 55 (Land evaluation for irrigated agriculture, 1985) §6.6:
/// "s1 = 1.0-0.8, s2 = 0.8-0.7, s3 = 0.7-0.6"; below 0.6 is N. FAO adds "but
/// not necessarily these values", so they stay open to local calibration.
/// Used for the EcoCrop temperature response and the Maas-Hoffman yield.
SuitClass classOfResponse(double r) => r >= 0.8
    ? SuitClass.s1
    : r >= 0.7
        ? SuitClass.s2
        : r >= 0.6
            ? SuitClass.s3
            : SuitClass.n;

/// Temperature over the season that starts in [plantMonth]: every month of
/// the minimum season must suit the crop; the worst month decides. A month
/// whose mean minimum falls below Tmin, or whose mean maximum rises above
/// Tmax, is unsuitable outright.
FactorRating rateTemperature(CropProfile c, SiteData s, int plantMonth) {
  final months = c.seasonDays == null ? 1 : math.min(12, math.max(1, (c.seasonDays! / 30).ceil()));
  var worst = 1.0;
  var dir = Direction.none;
  int? month;
  double? value, limit;
  for (var k = 0; k < months; k++) {
    final i = (plantMonth - 1 + k) % 12;
    var r = temperatureResponse(c, s.tavg[i]);
    var d = s.tavg[i] < c.tOptLow! ? Direction.tooLow : Direction.tooHigh;
    var v = s.tavg[i];
    var lim = d == Direction.tooLow ? c.tOptLow! : c.tOptHigh!;
    if (s.tmin[i] < c.tMin!) {
      r = 0;
      d = Direction.tooLow;
      v = s.tmin[i];
      lim = c.tMin!;
    } else if (s.tmax[i] > c.tMax!) {
      r = 0;
      d = Direction.tooHigh;
      v = s.tmax[i];
      lim = c.tMax!;
    }
    if (r < worst) {
      worst = r;
      dir = d;
      month = i + 1;
      value = v;
      limit = lim;
    }
  }
  final k = classOfResponse(worst);
  return k == SuitClass.s1 && worst >= 1
      ? const FactorRating(SuitFactor.temperature, SuitClass.s1)
      : FactorRating(SuitFactor.temperature, k, direction: dir, value: value, limit: limit, month: month);
}

/// Altitude above the crop's EcoCrop maximum (ALTMX, an absolute limit): N.
FactorRating? rateAltitude(CropProfile c, SiteData s) {
  if (c.altMax == null) return null;
  return s.elevationM > c.altMax!
      ? FactorRating(SuitFactor.altitude, SuitClass.n, direction: Direction.tooHigh, value: s.elevationM, limit: c.altMax)
      : const FactorRating(SuitFactor.altitude, SuitClass.s1);
}

/// Salinity: expected yield from the Maas-Hoffman model (FAO-29 Table 4,
/// FAO-61), Y = 100 − b (ECe − a), classed with FAO Soils Bulletin 55 §6.6
/// bands (see [classOfResponse]): Y ≥ 80 % S1, ≥ 70 S2, ≥ 60 S3, below N.
/// With only the irrigation water's salinity known, the root-zone ECe is
/// taken as 1.5 ECw: FAO-29 Rev.1 Table 4, footnote 2 ("assumes a 15-20
/// percent leaching fraction").
FactorRating? rateSalinity(CropProfile c, SiteData s) {
  if (c.eceThreshold == null || c.eceSlope == null) return null;
  final fromWater = s.waterEc == null ? null : 1.5 * s.waterEc!;
  final ece = [s.soilEce, fromWater].whereType<double>().fold<double?>(null, (a, b) => a == null ? b : math.max(a, b));
  if (ece == null) return null;
  if (ece < 0 || ece > 200) throw CalcInputError('ece', 'salinity $ece dS/m is not plausible');
  final yieldPct = salinityYieldPct(ece: ece, threshold: c.eceThreshold!, slope: c.eceSlope)!;
  final k = classOfResponse(yieldPct / 100);
  return k == SuitClass.s1
      ? const FactorRating(SuitFactor.salinity, SuitClass.s1)
      : FactorRating(SuitFactor.salinity, k, direction: Direction.tooHigh, value: ece, limit: c.eceThreshold);
}

/// pH inside the crop's EcoCrop absolute range S1; outside it S3, never N.
/// Soil pH is a manageable limitation (acidifying fertilisers, chelated
/// micronutrients) and EcoCrop's ranges are coarse: tomato's PHMAX is 7.5, yet
/// tomato is grown widely on Oman's calcareous soils at pH 8 and above, so a
/// pH-based N would condemn most of the country. Approved by the owner,
/// 2 December 2026.
FactorRating? ratePh(CropProfile c, SiteData s) {
  final ph = s.ph;
  if (ph == null || (c.phMin == null && c.phMax == null)) return null;
  if (ph < 0 || ph > 14) throw CalcInputError('ph', 'pH $ph must be between 0 and 14');
  if (c.phMin != null && ph < c.phMin!) {
    return FactorRating(SuitFactor.ph, SuitClass.s3, direction: Direction.tooLow, value: ph, limit: c.phMin);
  }
  if (c.phMax != null && ph > c.phMax!) {
    return FactorRating(SuitFactor.ph, SuitClass.s3, direction: Direction.tooHigh, value: ph, limit: c.phMax);
  }
  return const FactorRating(SuitFactor.ph, SuitClass.s1);
}

/// Texture the crop is listed for S1; otherwise S3 (workable with soil
/// management, not ruled out). FAO Land and Water Bulletin 4 (1997) ch. 3
/// downgrades a soil unit "by a factor which takes account of its texture"
/// but prints no class step. NEEDS OWNER REVIEW (no sourced step found).
FactorRating? rateTexture(CropProfile c, SiteData s) {
  if (s.texture == null || c.textures.isEmpty) return null;
  return c.textures.contains(s.texture)
      ? const FactorRating(SuitFactor.texture, SuitClass.s1)
      : const FactorRating(SuitFactor.texture, SuitClass.s3);
}

/// Winter chill: enough hours S1; at least three quarters S3; fewer N.
/// NEEDS OWNER REVIEW (the three-quarter margin): no published fraction of
/// the chill requirement was found below which yield fails; extension
/// sources describe delayed, erratic budbreak and reduced or no yield.
FactorRating? rateChill(CropProfile c, SiteData s) {
  final need = c.chillHoursMin;
  if (need == null || need <= 0 || s.chillHours == null) return null;
  final have = s.chillHours!;
  if (have >= need) return const FactorRating(SuitFactor.chill, SuitClass.s1);
  final k = have >= 0.75 * need ? SuitClass.s3 : SuitClass.n;
  return FactorRating(SuitFactor.chill, k, direction: Direction.tooLow, value: have.toDouble(), limit: need.toDouble());
}

// ---------------------------------------------------------------------------

/// Order used to pick the limiting factor when two share the worst class.
const _priority = [
  SuitFactor.altitude,
  SuitFactor.temperature,
  SuitFactor.salinity,
  SuitFactor.chill,
  SuitFactor.ph,
  SuitFactor.texture,
];

FactorRating? _limiting(Iterable<FactorRating> rs) {
  FactorRating? worst;
  for (final r in rs) {
    if (r.klass == SuitClass.s1) continue;
    if (worst == null ||
        r.klass.index > worst.klass.index ||
        (r.klass == worst.klass && _priority.indexOf(r.factor) < _priority.indexOf(worst.factor))) {
      worst = r;
    }
  }
  return worst;
}

/// The factors that do not depend on the planting month.
Map<SuitFactor, FactorRating?> _fixedFactors(CropProfile crop, SiteData site) {
  if (site.tavg.length != 12 || site.tmin.length != 12 || site.tmax.length != 12) {
    throw CalcInputError('site', 'monthly temperatures must cover 12 months');
  }
  return {
    SuitFactor.altitude: rateAltitude(crop, site),
    SuitFactor.salinity: rateSalinity(crop, site),
    SuitFactor.ph: ratePh(crop, site),
    SuitFactor.texture: rateTexture(crop, site),
    SuitFactor.chill: rateChill(crop, site),
  };
}

({SuitClass klass, FactorRating? limiting}) _monthClass(
    CropProfile crop, SiteData site, List<FactorRating> fixed, int plantMonth) {
  final lim = _limiting([...fixed, rateTemperature(crop, site, plantMonth)]);
  return (klass: lim?.klass ?? SuitClass.s1, limiting: lim);
}

/// The class for planting in [plantMonth] alone (the map colours one month
/// at a time). Null when the crop has no temperature requirements.
({SuitClass klass, FactorRating? limiting})? assessPlantingMonth(CropProfile crop, SiteData site, int plantMonth) {
  if (!crop.hasTemperature) return null;
  if (plantMonth < 1 || plantMonth > 12) throw CalcInputError('plantMonth', 'month $plantMonth must be 1-12');
  return _monthClass(crop, site, [for (final r in _fixedFactors(crop, site).values) ?r], plantMonth);
}

/// Rates a crop for a place. Returns null when the crop has no temperature
/// requirements (nothing reliable can be said).
SuitabilityResult? assessSuitability(CropProfile crop, SiteData site) {
  if (!crop.hasTemperature) return null;
  final fixed = _fixedFactors(crop, site);
  final known = [for (final r in fixed.values) ?r];
  final unknown = [
    for (final e in fixed.entries)
      if (e.value == null && _relevant(crop, e.key)) e.key,
  ];

  final byMonth = <int, ({SuitClass klass, FactorRating? limiting})>{};
  var bestMonth = 1;
  for (var m = 1; m <= 12; m++) {
    byMonth[m] = _monthClass(crop, site, known, m);
    if (byMonth[m]!.klass.index < byMonth[bestMonth]!.klass.index) bestMonth = m;
  }
  final best = byMonth[bestMonth]!;
  final conf = unknown.isEmpty ? Confidence.medium : Confidence.estimate;
  return SuitabilityResult(
    klass: best.klass,
    limiting: best.limiting,
    factors: [...known, rateTemperature(crop, site, bestMonth)],
    byPlantingMonth: byMonth,
    unknown: unknown,
    needsFieldTrial: crop.needsFieldTrial,
    confidence: conf,
  );
}

bool _relevant(CropProfile c, SuitFactor f) => switch (f) {
      SuitFactor.altitude => c.altMax != null,
      SuitFactor.salinity => c.eceThreshold != null && c.eceSlope != null,
      SuitFactor.ph => c.phMin != null || c.phMax != null,
      SuitFactor.texture => c.textures.isNotEmpty,
      SuitFactor.chill => (c.chillHoursMin ?? 0) > 0,
      SuitFactor.temperature => true,
    };

/// Runs of consecutive good planting months, wrapping over the new year:
/// [11, 12, 1, 2, 3] → [(11, 3)]. Used for "suitable from November to March".
List<(int, int)> monthRuns(List<int> months) {
  final set = months.toSet();
  if (set.isEmpty) return const [];
  if (set.length == 12) return const [(1, 12)];
  final runs = <(int, int)>[];
  for (var m = 1; m <= 12; m++) {
    final prev = m == 1 ? 12 : m - 1;
    if (set.contains(m) && !set.contains(prev)) {
      var end = m;
      while (set.contains(end % 12 + 1) && end % 12 + 1 != m) {
        end = end % 12 + 1;
      }
      runs.add((m, end));
    }
  }
  return runs;
}

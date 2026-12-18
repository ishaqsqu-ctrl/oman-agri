/// Crop water need and the irrigation that meets it: SPEC §6 steps 2-7.
/// Every scientific value here carries its source in a comment and in the
/// calculation steps; values the owner has not yet reviewed are marked
/// "needs review" in the step source.
library;

import 'dart:math' as math;

import 'trace.dart';
import 'units.dart';

// ---------------------------------------------------------------------------
// Step 2: the crop coefficient through the season (FAO-56 ch. 6, Fig. 25)

/// FAO-56's four-stage crop coefficient curve. Days count from planting
/// (day 1 is the planting day).
class KcCurve {
  KcCurve({
    required this.initialDays,
    required this.developmentDays,
    required this.midDays,
    required this.lateDays,
    required this.kcIni,
    required this.kcMid,
    required this.kcEnd,
  }) {
    for (final (n, v) in [
      ('initialDays', initialDays),
      ('developmentDays', developmentDays),
      ('midDays', midDays),
      ('lateDays', lateDays),
    ]) {
      if (v <= 0 || v > 400) throw CalcInputError(n, 'stage length $v days is not plausible');
    }
    for (final (n, v) in [('kcIni', kcIni), ('kcMid', kcMid), ('kcEnd', kcEnd)]) {
      if (v <= 0 || v > 2) throw CalcInputError(n, 'crop coefficient $v is outside 0-2');
    }
  }

  final int initialDays, developmentDays, midDays, lateDays;
  final double kcIni, kcMid, kcEnd;

  int get seasonDays => initialDays + developmentDays + midDays + lateDays;

  /// Kc on day [day] after planting: flat in the initial and mid stages,
  /// straight lines in between (FAO-56 eq. 66). After the season, Kc end.
  double onDay(int day) {
    if (day < 1) throw CalcInputError('day', 'day $day is before planting');
    final d1 = initialDays, d2 = d1 + developmentDays, d3 = d2 + midDays, d4 = d3 + lateDays;
    if (day <= d1) return kcIni;
    if (day <= d2) return kcIni + (day - d1) / developmentDays * (kcMid - kcIni);
    if (day <= d3) return kcMid;
    if (day <= d4) return kcMid + (day - d3) / lateDays * (kcEnd - kcMid);
    return kcEnd;
  }

  /// Which FAO-56 stage day [day] falls in: 0 initial, 1 development, 2 mid,
  /// 3 late, 4 after the season.
  int stageOnDay(int day) {
    var end = 0;
    for (final (i, len) in [initialDays, developmentDays, midDays, lateDays].indexed) {
      end += len;
      if (day <= end) return i;
    }
    return 4;
  }
}

/// Kc mid and Kc end of FAO-56 Table 12 are for a sub-humid climate (RHmin
/// about 45 %, wind u2 about 2 m/s). Oman is drier and often windier, so the
/// table values are corrected for the local climate (FAO-56 eq. 62 for Kc mid,
/// eq. 65 for Kc end):
///
///   Kc = Kc(Tab) + [0.04 (u2 − 2) − 0.004 (RHmin − 45)] (h / 3)^0.3
///
/// u2 (m/s), RHmin (%) and h (m) are held to the ranges FAO-56 gives for the
/// equation (1-6 m/s, 20-80 %, 0.1-10 m). Kc end is corrected only when the
/// table value is above 0.45 (FAO-56, text after Fig. 34). Kc ini is never
/// corrected here (it depends on wetting, FAO-56 eq. 58-61).
/// Only Table 12 values take this correction: Kc measured locally already
/// includes the local climate. Where Table 12 gives a height range (e.g.
/// olives 3-5 m), pass both ends: the middle of the range is used.
Traced kcForClimate({
  required double kcTable,
  required double u2,
  required double rhMin,
  required double heightM,
  double? heightMaxM,
  bool isKcEnd = false,
}) {
  if (kcTable.isNaN || kcTable <= 0 || kcTable > 2) {
    throw CalcInputError('kcTable', 'crop coefficient $kcTable is outside 0-2');
  }
  if (u2.isNaN || u2 < 0 || u2 > 60) throw CalcInputError('u2', 'wind speed $u2 m/s is not plausible');
  if (rhMin.isNaN || rhMin < 0 || rhMin > 100) throw CalcInputError('rhMin', 'humidity $rhMin % is outside 0-100');
  for (final (n, v) in [('heightM', heightM), ('heightMaxM', heightMaxM ?? heightM)]) {
    if (v.isNaN || v <= 0 || v > 40) throw CalcInputError(n, 'crop height $v m is not plausible');
  }
  if (heightMaxM != null && heightMaxM < heightM) {
    throw CalcInputError('heightMaxM', 'crop height range $heightM-$heightMaxM m is reversed');
  }
  final eq = isKcEnd ? 'FAO-56 eq. 65' : 'FAO-56 eq. 62';
  final id = isKcEnd ? 'kc_end_climate' : 'kc_mid_climate';
  if (isKcEnd && kcTable <= 0.45) {
    return Traced(kcTable, [
      CalcStep(id: id, formula: 'Kc end ≤ 0.45: no climate correction', value: kcTable, unit: '', source: eq),
    ], Confidence.precise);
  }
  final mean = heightMaxM == null ? heightM : (heightM + heightMaxM) / 2;
  final u = u2.clamp(1.0, 6.0), rh = rhMin.clamp(20.0, 80.0), h = mean.clamp(0.1, 10.0);
  final kc = kcTable + (0.04 * (u - 2) - 0.004 * (rh - 45)) * math.pow(h / 3, 0.3);
  return Traced(kc, [
    CalcStep(
      id: id,
      formula: 'Kc = ${kcTable.toStringAsFixed(2)} + [0.04 (${u.toStringAsFixed(1)} − 2) − '
          '0.004 (${rh.toStringAsFixed(0)} − 45)] (${h.toStringAsFixed(2)} / 3)^0.3',
      value: kc,
      unit: '',
      source: eq,
    ),
  ], Confidence.precise);
}

// ---------------------------------------------------------------------------
// Step 3: less water where a young tree or a drip line wets only part of the
// ground. Keller & Karmeli (1974), "Trickle irrigation design parameters",
// Trans. ASAE 17(4): 678-684: Kr = Gc / 0.85, at most 1, where Gc is the
// fraction of the ground shaded by the canopy at noon. NEEDS OWNER REVIEW.

Traced groundCoverReduction(double shadedFraction) {
  if (shadedFraction.isNaN || shadedFraction < 0 || shadedFraction > 1) {
    throw CalcInputError('groundCover', 'shaded fraction $shadedFraction must be between 0 and 1');
  }
  final kr = math.min(1.0, shadedFraction / 0.85);
  return Traced(kr, [
    CalcStep(
      id: 'kr',
      formula: 'Kr = min(1, Gc / 0.85)',
      value: kr,
      unit: '',
      source: 'Keller & Karmeli 1974 (needs review)',
    ),
  ], Confidence.estimate);
}

// ---------------------------------------------------------------------------
// Step 4: effective rainfall. FAO dependable-rain formula for monthly totals,
// Brouwer & Heibloem (1986), FAO Irrigation Water Management Training
// Manual No. 3, ch. 3: Pe = 0.8 P − 25 above 75 mm/month, else 0.6 P − 10,
// never below zero. A shorter period is scaled to a month and back.
// NEEDS OWNER REVIEW for Omani conditions (short heavy storms, Dhofar khareef).

double effectiveRain({required double rainMm, required int periodDays}) {
  if (rainMm.isNaN || rainMm < 0) throw CalcInputError('rain', 'rain $rainMm mm cannot be negative');
  if (periodDays < 1) throw CalcInputError('periodDays', 'period must be at least one day');
  final monthly = rainMm * 30 / periodDays;
  final peMonthly = monthly > 75 ? 0.8 * monthly - 25 : 0.6 * monthly - 10;
  return math.max(0.0, peMonthly) * periodDays / 30;
}

// ---------------------------------------------------------------------------
// Step 5: leaching requirement, the extra water that washes salts below the
// roots. SPEC §6: LR = ECw / (5 ECe − ECw), with ECe the crop's salinity
// threshold (FAO-29 Table 4, in crop_requirements.ece_threshold) and ECw the
// irrigation water's salinity. The form is Rhoades' (1974), as used in
// FAO-29 (Ayers & Westcot 1985). NEEDS OWNER REVIEW, notably for drip, where
// FAO-29 uses a different denominator.

Traced leachingRequirement({required double ecWater, required double eceThreshold}) {
  if (ecWater.isNaN || ecWater < 0 || ecWater > 30) {
    throw CalcInputError('ecWater', 'water salinity $ecWater dS/m is not plausible');
  }
  if (eceThreshold.isNaN || eceThreshold <= 0 || eceThreshold > 30) {
    throw CalcInputError('eceThreshold', 'crop salinity threshold $eceThreshold dS/m is not plausible');
  }
  final denom = 5 * eceThreshold - ecWater;
  final lr = denom <= 0 ? double.infinity : ecWater / denom;
  // Past about one half, the water needed to wash the salts out is more than
  // the crop itself uses: the water is too saline for this crop.
  if (lr > 0.5) {
    throw CalcInputError('ecWater',
        'water at $ecWater dS/m is too saline for a crop with threshold $eceThreshold dS/m (LR ${lr.isFinite ? lr.toStringAsFixed(2) : "∞"})');
  }
  return Traced(lr, [
    CalcStep(id: 'lr', formula: 'LR = ECw / (5 ECe − ECw)', value: lr, unit: '', source: 'Rhoades 1974 via FAO-29; SPEC §6 (needs review)'),
  ], Confidence.medium);
}

// ---------------------------------------------------------------------------
// Step 6: how much of the water applied reaches the roots.

enum IrrigationMethod { drip, bubbler, sprinkler, flood, falaj }

/// Default application efficiency by method, SPEC §6 step 6 (drip about 0.90,
/// sprinkler about 0.75, flood and basins about 0.60). Bubblers are localised
/// irrigation and take the drip value; the falaj feeds basins and takes the
/// flood value. NEEDS OWNER REVIEW. A farmer's own figure always wins.
double defaultEfficiency(IrrigationMethod m) => switch (m) {
      IrrigationMethod.drip || IrrigationMethod.bubbler => 0.90,
      IrrigationMethod.sprinkler => 0.75,
      IrrigationMethod.flood || IrrigationMethod.falaj => 0.60,
    };

bool isLocalised(IrrigationMethod m) => m == IrrigationMethod.drip || m == IrrigationMethod.bubbler;

// ---------------------------------------------------------------------------
// Soil water: how long the soil holds enough water between irrigations.

enum SoilTexture { sand, loamySand, sandyLoam, loam, siltLoam, siltyClayLoam, clay }

/// Typical water content at field capacity and wilting point (m³/m³): the
/// middle of the ranges in FAO-56 Table 19. NEEDS OWNER REVIEW. A laboratory
/// value always replaces these.
({double fc, double wp}) typicalSoilWater(SoilTexture t) => switch (t) {
      SoilTexture.sand => (fc: 0.12, wp: 0.045),
      SoilTexture.loamySand => (fc: 0.15, wp: 0.065),
      SoilTexture.sandyLoam => (fc: 0.23, wp: 0.11),
      SoilTexture.loam => (fc: 0.25, wp: 0.12),
      SoilTexture.siltLoam => (fc: 0.29, wp: 0.15),
      SoilTexture.siltyClayLoam => (fc: 0.335, wp: 0.205),
      SoilTexture.clay => (fc: 0.36, wp: 0.22),
    };

/// Readily available water RAW (mm) in the root zone. TAW = 1000 (θFC − θWP) Zr
/// (FAO-56 eq. 82); p adjusted for the day's crop water use, p + 0.04 (5 − ETc),
/// kept within 0.1-0.8 (FAO-56 Table 22 note); RAW = p TAW (eq. 83).
Traced readilyAvailableWater({
  required double fieldCapacity,
  required double wiltingPoint,
  required double rootDepthM,
  required double pTable,
  required double etcMm,
}) {
  if (fieldCapacity <= wiltingPoint || fieldCapacity >= 1 || wiltingPoint <= 0) {
    throw CalcInputError('fieldCapacity', 'field capacity must be above the wilting point, both between 0 and 1');
  }
  if (rootDepthM <= 0 || rootDepthM > 5) throw CalcInputError('rootDepthM', 'root depth $rootDepthM m is not plausible');
  if (pTable <= 0 || pTable >= 1) throw CalcInputError('pTable', 'depletion fraction $pTable must be between 0 and 1');
  final taw = 1000 * (fieldCapacity - wiltingPoint) * rootDepthM;
  final p = (pTable + 0.04 * (5 - etcMm)).clamp(0.1, 0.8);
  final raw = p * taw;
  return Traced(raw, [
    CalcStep(id: 'taw', formula: 'TAW = 1000 (θFC − θWP) Zr', value: taw, unit: 'mm', source: 'FAO-56 eq. 82'),
    CalcStep(id: 'p', formula: 'p = p_table + 0.04 (5 − ETc)', value: p, unit: '', source: 'FAO-56 Table 22 note'),
    CalcStep(id: 'raw', formula: 'RAW = p · TAW', value: raw, unit: 'mm', source: 'FAO-56 eq. 83'),
  ], Confidence.medium);
}

// ---------------------------------------------------------------------------
// Step 7: from millimetres to litres, minutes and days.

/// Everything the engine needs for one day of one plot. Optional inputs fall
/// back to defaults that lower the confidence; they never invent a number the
/// farmer would read as measured.
class IrrigationRequest {
  const IrrigationRequest({
    required this.et0,
    required this.kc,
    required this.method,
    this.kcSteps = const [],
    this.kr,
    this.groundCover,
    this.rainMm = 0,
    this.rainPeriodDays = 1,
    this.ecWater,
    this.eceThreshold,
    this.efficiency,
    this.areaPerPlantM2,
    this.emittersPerPlant,
    this.emitterFlowLph,
    this.soilTexture,
    this.fieldCapacity,
    this.wiltingPoint,
    this.rootDepthM,
    this.pTable,
    this.soilConfidence = Confidence.estimate,
    this.waterConfidence = Confidence.estimate,
  });

  /// Reference evapotranspiration for the day, with how it was computed.
  final Traced et0;
  final double kc;

  /// How [kc] was reached (e.g. the climate correction), shown before it.
  final List<CalcStep> kcSteps;
  final IrrigationMethod method;

  /// Ground cover reduction given directly, or computed from [groundCover].
  final double? kr;
  final double? groundCover;
  final double rainMm;
  final int rainPeriodDays;
  final double? ecWater, eceThreshold;
  final double? efficiency;

  /// Plant spacing × row spacing for trees and spaced plants (m²).
  final double? areaPerPlantM2;
  final int? emittersPerPlant;
  final double? emitterFlowLph;
  final SoilTexture? soilTexture;
  final double? fieldCapacity, wiltingPoint;
  final double? rootDepthM, pTable;
  final Confidence soilConfidence, waterConfidence;
}

class IrrigationResult {
  const IrrigationResult({
    required this.etcMm,
    required this.effectiveRainMm,
    required this.leaching,
    required this.efficiency,
    required this.netMm,
    required this.grossMm,
    required this.intervalDays,
    required this.splitInTwo,
    required this.steps,
    required this.confidence,
    this.litresPerPlantPerDay,
    this.litresPerPlantPerIrrigation,
    this.runMinutesPerIrrigation,
  });

  final double etcMm, effectiveRainMm, leaching, efficiency;

  /// Water the crop needs (net) and the water to apply (gross), mm/day.
  /// 1 mm on 1 m² is 1 litre, so these are also litres per m² per day.
  final double netMm, grossMm;
  final double? litresPerPlantPerDay;

  /// Days between irrigations, and what each irrigation gives.
  final int intervalDays;
  final double? litresPerPlantPerIrrigation;
  final double? runMinutesPerIrrigation;

  /// Sandy soil: give each irrigation as two halves, morning and evening,
  /// to lose less water below the roots (SPEC §6).
  final bool splitInTwo;
  final List<CalcStep> steps;
  final Confidence confidence;
}

/// The irrigation for one day (SPEC §6):
/// ETc = Kc × Kr × ET0, IRgross = (ETc − Pe) / (Ea (1 − LR)),
/// V = IRgross × A, t = V / (n × q).
IrrigationResult irrigate(IrrigationRequest r) {
  final steps = <CalcStep>[...r.et0.steps];
  final conf = <Confidence>[r.et0.confidence, r.soilConfidence, r.waterConfidence];
  void step(String id, String f, double v, String unit, String s) =>
      steps.add(CalcStep(id: id, formula: f, value: v, unit: unit, source: s));

  if (r.kc.isNaN || r.kc <= 0 || r.kc > 2) throw CalcInputError('kc', 'crop coefficient ${r.kc} is outside 0-2');
  if (r.areaPerPlantM2 != null && (r.areaPerPlantM2! <= 0 || r.areaPerPlantM2! > 400)) {
    throw CalcInputError('areaPerPlantM2', 'area per plant ${r.areaPerPlantM2} m² is not plausible');
  }
  if (r.emittersPerPlant != null && (r.emittersPerPlant! < 1 || r.emittersPerPlant! > 100)) {
    throw CalcInputError('emittersPerPlant', 'number of emitters ${r.emittersPerPlant} is not plausible');
  }
  if (r.emitterFlowLph != null && (r.emitterFlowLph! < 0.5 || r.emitterFlowLph! > 500)) {
    throw CalcInputError('emitterFlowLph', 'emitter flow ${r.emitterFlowLph} L/h is not plausible');
  }

  // Step 3: ground cover.
  double kr = 1;
  if (r.kr != null) {
    if (r.kr! <= 0 || r.kr! > 1) throw CalcInputError('kr', 'Kr ${r.kr} must be in (0, 1]');
    kr = r.kr!;
    step('kr', 'Kr (given)', kr, '', 'SPEC §6 step 3');
  } else if (r.groundCover != null) {
    final t = groundCoverReduction(r.groundCover!);
    kr = t.value;
    steps.addAll(t.steps);
    conf.add(t.confidence);
  }

  // Step 2: crop water use.
  final etc = r.kc * kr * r.et0.value;
  steps.addAll(r.kcSteps);
  step('kc', 'Kc for this day', r.kc, '', 'FAO-56 eq. 66');
  step('etc', 'ETc = Kc × Kr × ET0', etc, 'mm/day', 'FAO-56 eq. 56; SPEC §6');

  // Step 4: rain.
  final pe = effectiveRain(rainMm: r.rainMm, periodDays: r.rainPeriodDays) / r.rainPeriodDays;
  if (r.rainMm > 0) {
    step('pe', 'Pe from 0.8P − 25 (P > 75 mm/month) or 0.6P − 10', pe, 'mm/day',
        'Brouwer & Heibloem 1986, FAO Training Manual 3 (needs review)');
  }

  // Step 5: salts.
  double lr = 0;
  if (r.ecWater != null && r.eceThreshold != null) {
    final t = leachingRequirement(ecWater: r.ecWater!, eceThreshold: r.eceThreshold!);
    lr = t.value;
    steps.addAll(t.steps);
  } else {
    conf.add(Confidence.estimate);
  }

  // Step 6: efficiency.
  final ea = r.efficiency ?? defaultEfficiency(r.method);
  if (ea <= 0.3 || ea > 1) throw CalcInputError('efficiency', 'efficiency $ea must be between 0.3 and 1');
  if (r.efficiency == null) conf.add(Confidence.estimate);
  step('ea', r.efficiency == null ? 'Ea (typical for the method)' : 'Ea (given)', ea, '',
      r.efficiency == null ? 'SPEC §6 step 6 (needs review)' : 'farmer');

  final net = math.max(0.0, etc - pe);
  final gross = net / (ea * (1 - lr));
  step('net', 'IRnet = ETc − Pe', net, 'mm/day', 'SPEC §6');
  step('gross', 'IRgross = (ETc − Pe) / (Ea (1 − LR))', gross, 'mm/day', 'SPEC §6');

  // Days between irrigations.
  var interval = 1;
  if (!isLocalised(r.method)) {
    final soil = r.soilTexture == null ? null : typicalSoilWater(r.soilTexture!);
    final fc = r.fieldCapacity ?? soil?.fc;
    final wp = r.wiltingPoint ?? soil?.wp;
    if (fc != null && wp != null && r.rootDepthM != null && r.pTable != null && etc > 0) {
      final raw = readilyAvailableWater(
          fieldCapacity: fc, wiltingPoint: wp, rootDepthM: r.rootDepthM!, pTable: r.pTable!, etcMm: etc);
      steps.addAll(raw.steps);
      interval = math.max(1, (raw.value / etc).floor());
      step('interval', 'interval = RAW / ETc', interval.toDouble(), 'days', 'SPEC §6');
      if (r.fieldCapacity == null) conf.add(Confidence.estimate);
    } else {
      conf.add(Confidence.estimate);
    }
  }
  // Drip and bubblers: daily, as SPEC §6 sets for localised irrigation.

  double? perPlantDay, perPlantEvent, minutes;
  if (r.areaPerPlantM2 != null) {
    perPlantDay = litresFromDepth(depthMm: gross, areaM2: r.areaPerPlantM2!);
    perPlantEvent = perPlantDay * interval;
    step('litres', 'V = IRgross × A', perPlantDay, 'L/plant/day', 'SPEC §6 step 7');
    if (r.emittersPerPlant != null && r.emitterFlowLph != null) {
      minutes = perPlantEvent / (r.emittersPerPlant! * r.emitterFlowLph!) * 60;
      step('minutes', 't = V / (n × q)', minutes, 'min', 'SPEC §6 step 7');
    }
    // A single plant using more than 5 m³ a day means an input is wrong.
    if (perPlantDay > 5000) {
      throw CalcInputError('result', 'more than 5000 L per plant per day: check the spacing and the inputs');
    }
  }

  final sandy = r.soilTexture == SoilTexture.sand || r.soilTexture == SoilTexture.loamySand;
  return IrrigationResult(
    etcMm: etc,
    effectiveRainMm: pe,
    leaching: lr,
    efficiency: ea,
    netMm: net,
    grossMm: gross,
    intervalDays: interval,
    splitInTwo: sandy,
    litresPerPlantPerDay: perPlantDay,
    litresPerPlantPerIrrigation: perPlantEvent,
    runMinutesPerIrrigation: minutes,
    steps: steps,
    confidence: Confidence.weakest(conf),
  );
}

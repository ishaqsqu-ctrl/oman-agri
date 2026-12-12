/// Spraying: spray mix, tanks, product and packs, pre-harvest interval,
/// re-entry, resistance rotation and the weather window (SPEC §8, PLAN 2.2).
/// The dose always comes from the product label (CLAUDE.md rule 3); the
/// engine never raises it.
library;

import 'dart:math' as math;

import 'trace.dart';
import 'units.dart';

/// How the label states the dose.
enum DoseBasis { perLitre, perHectare }

/// What the product label says (entered from the label by the shop or the
/// farmer; never invented by the app).
class PesticideLabel {
  const PesticideLabel({
    required this.dose,
    required this.basis,
    required this.phiDays,
    this.reiHours = 0,
    this.rainFreeHours,
    this.moaGroup,
    this.maxApplicationsPerSeason,
  });

  /// ml or g of product per litre of spray, or per hectare.
  final double dose;
  final DoseBasis basis;

  /// Days between the last spray and harvest (pre-harvest interval).
  final int phiDays;

  /// Hours before anyone may enter the field.
  final int reiHours;

  /// Hours without rain the product needs after spraying, if the label says.
  final int? rainFreeHours;

  /// Mode-of-action group, IRAC (insecticides) or FRAC (fungicides), e.g. "4A".
  final String? moaGroup;
  final int? maxApplicationsPerSeason;
}

class SprayRequest {
  const SprayRequest({
    required this.label,
    required this.tankLitres,
    this.litresPerTree,
    this.trees,
    this.litresPerHa,
    this.areaM2,
    this.packSize,
  });
  final PesticideLabel label;

  /// The sprayer's tank, e.g. 16 L for a knapsack.
  final double tankLitres;

  /// Spray volume per tree × trees, or per hectare × area (SPEC §8).
  final double? litresPerTree;
  final int? trees;
  final double? litresPerHa;
  final double? areaM2;

  /// ml or g in one bottle or bag of the product.
  final double? packSize;
}

class SprayResult {
  const SprayResult({
    required this.sprayLitres,
    required this.productAmount,
    required this.tanks,
    required this.productPerTank,
    required this.packs,
    required this.steps,
  });
  final double sprayLitres;

  /// ml or g of product for the whole job.
  final double productAmount;
  final int tanks;
  final double productPerTank;
  final int? packs;
  final List<CalcStep> steps;
}

/// SPEC §8: spray volume = volume per tree or ha × trees or area; product =
/// volume × dose per litre (or dose per ha × area); tanks and packs whole.
SprayResult spray(SprayRequest r) {
  final steps = <CalcStep>[];
  void step(String id, String f, double v, String u) =>
      steps.add(CalcStep(id: id, formula: f, value: v, unit: u, source: 'SPEC §8; product label'));
  final l = r.label;
  if (l.dose <= 0 || l.dose > 100000) throw CalcInputError('dose', 'label dose ${l.dose} is not plausible');
  if (l.phiDays < 0 || l.phiDays > 365) throw CalcInputError('phi', 'PHI ${l.phiDays} days is not plausible');
  if (r.tankLitres <= 0 || r.tankLitres > 20000) throw CalcInputError('tank', 'tank ${r.tankLitres} L is not plausible');

  double volume;
  if (r.litresPerTree != null && r.trees != null) {
    if (r.litresPerTree! <= 0 || r.litresPerTree! > 100) throw CalcInputError('litresPerTree', 'not plausible');
    if (r.trees! < 1 || r.trees! > 100000) throw CalcInputError('trees', 'not plausible');
    volume = r.litresPerTree! * r.trees!;
    step('volume', 'V = litres per tree × trees', volume, 'L');
  } else if (r.litresPerHa != null && r.areaM2 != null) {
    if (r.litresPerHa! <= 0 || r.litresPerHa! > 5000) throw CalcInputError('litresPerHa', 'not plausible');
    if (r.areaM2! <= 0 || r.areaM2! > 50e6) throw CalcInputError('areaM2', 'not plausible');
    volume = r.litresPerHa! * r.areaM2! / 10000;
    step('volume', 'V = litres per ha × area (ha)', volume, 'L');
  } else {
    throw CalcInputError('volume', 'give litres per tree and trees, or litres per hectare and area');
  }

  double amount;
  if (l.basis == DoseBasis.perLitre) {
    amount = volume * l.dose;
    step('product', 'product = V × label dose per litre', amount, 'ml or g');
  } else {
    if (r.areaM2 == null) throw CalcInputError('areaM2', 'a per-hectare dose needs the area');
    amount = l.dose * r.areaM2! / 10000;
    step('product', 'product = label dose per ha × area (ha)', amount, 'ml or g');
  }
  final tanks = math.max(1, (volume / r.tankLitres - 1e-9).ceil());
  final perTank = amount / volume * math.min(r.tankLitres, volume);
  step('tanks', 'tanks = ⌈V / tank⌉', tanks.toDouble(), '');
  step('per_tank', 'product per full tank = product / V × tank', perTank, 'ml or g');
  int? packs;
  if (r.packSize != null) {
    if (r.packSize! <= 0) throw CalcInputError('packSize', 'pack size must be more than zero');
    packs = math.max(1, (amount / r.packSize! - 1e-9).ceil());
    step('packs', 'packs = ⌈product / pack⌉', packs.toDouble(), '');
  }
  return SprayResult(sprayLitres: volume, productAmount: amount, tanks: tanks, productPerTank: perTank, packs: packs, steps: steps);
}

/// First day harvest is allowed after a spray: spray date + PHI.
DateTime firstHarvestDay(DateTime sprayed, int phiDays) =>
    DateTime(sprayed.year, sprayed.month, sprayed.day + phiDays);

/// True when a planned harvest falls inside the pre-harvest interval.
bool phiConflict(DateTime sprayed, int phiDays, DateTime plannedHarvest) =>
    plannedHarvest.isBefore(firstHarvestDay(sprayed, phiDays));

/// When people may enter the field again.
DateTime reEntryAt(DateTime sprayedAt, int reiHours) => sprayedAt.add(Duration(hours: reiHours));

/// Resistance management (IRAC/FRAC): warn when this spray repeats the mode
/// of action of the previous one on the same field.
bool sameModeAsLast(String? group, List<String?> previousGroups) =>
    group != null && previousGroups.isNotEmpty && previousGroups.last == group;

/// One forecast hour for the spray window.
class SprayHour {
  const SprayHour({required this.time, required this.windKmh, required this.tempC, required this.rainMm, this.dustWarning = false});
  final DateTime time;
  final double windKmh, tempC, rainMm;
  final bool dustWarning;
}

/// SPEC §8 starting limits (the label's own limits win when it gives them):
/// wind 3-15 km/h, below about 30 °C, no rain for the label's rain-free time,
/// no official dust/wind warning.
const sprayWindMinKmh = 3.0, sprayWindMaxKmh = 15.0, sprayMaxTempC = 30.0;

bool hourSuitable(SprayHour h) =>
    h.windKmh >= sprayWindMinKmh && h.windKmh <= sprayWindMaxKmh && h.tempC < sprayMaxTempC && h.rainMm <= 0 && !h.dustWarning;

/// The best spray windows of at least [minHours] consecutive suitable hours,
/// each also followed by [rainFreeHours] dry hours; earliest first.
List<({DateTime from, DateTime to})> sprayWindows(List<SprayHour> hours, {int minHours = 2, int rainFreeHours = 0}) {
  final out = <({DateTime from, DateTime to})>[];
  var i = 0;
  while (i < hours.length) {
    if (!hourSuitable(hours[i])) {
      i++;
      continue;
    }
    var j = i;
    while (j + 1 < hours.length && hourSuitable(hours[j + 1])) {
      j++;
    }
    if (j - i + 1 >= minHours) {
      final after = hours.skip(j + 1).take(rainFreeHours);
      final dry = after.every((h) => h.rainMm <= 0) && after.length == math.min(rainFreeHours, hours.length - j - 1);
      if (dry) out.add((from: hours[i].time, to: hours[j].time.add(const Duration(hours: 1))));
    }
    i = j + 1;
  }
  return out;
}

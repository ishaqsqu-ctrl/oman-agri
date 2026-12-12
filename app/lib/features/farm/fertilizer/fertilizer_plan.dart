import 'package:calc_engine/calc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';

/// Why a farm has no fertilizer plan yet.
enum NoPlanReason { noCrop, noUptakeData, needsYield, needsTrees }

/// One dated dose for the whole plot, as products (PLAN 2.1).
@immutable
class PlannedDose {
  const PlannedDose({required this.date, required this.nutrients, required this.products, required this.tankWarnings});
  final DateTime date;
  final Npk nutrients;
  final List<ProductAmount> products;

  /// 'calcium_phosphate', 'calcium_sulphate' when fertigated together.
  final List<String> tankWarnings;
}

@immutable
class FertilizerPlan {
  const FertilizerPlan({
    required this.need,
    required this.doses,
    required this.method,
    required this.targetYieldTPerHa,
    required this.yieldIsOmaniAverage,
    required this.byTrees,
    this.calcareousHint = false,
  });
  final FertilizerNeed need;
  final List<PlannedDose> doses;
  final FertMethod method;
  final double? targetYieldTPerHa;
  final bool yieldIsOmaniAverage;
  final bool byTrees;

  /// Soil pH above 7.5: iron and zinc chelated or as foliar sprays (SPEC §7).
  final bool calcareousHint;

  /// Every product over the season, summed (for the shopping list and cost).
  List<ProductAmount> get seasonProducts {
    final byId = <String, ProductAmount>{};
    for (final d in doses) {
      for (final p in d.products) {
        final prev = byId[p.product.id];
        byId[p.product.id] = ProductAmount(p.product, (prev?.kg ?? 0) + p.kg);
      }
    }
    return byId.values.toList();
  }
}

FertMethod methodFor(IrrigationMethod m) =>
    m == IrrigationMethod.drip || m == IrrigationMethod.bubbler ? FertMethod.fertigation : FertMethod.broadcast;

FertProduct _engine(FertilizerProductInfo p) => FertProduct(id: p.id, n: p.n, p2o5: p.p2o5, k2o: p.k2o, ca: p.ca, s: p.s);

/// Products used: soluble grades with fertigation (MAP, potassium nitrate,
/// urea); granular ones broadcast (DAP, sulphate of potash, urea). Sulphate
/// of potash rather than muriate: low salt index, B16 p. 103, and SPEC §7
/// (saline soils and water are common in Oman).
({FertProduct p, FertProduct k, FertProduct n})? defaultProducts(List<FertilizerProductInfo> all, FertMethod m) {
  FertilizerProductInfo? find(String id) => all.where((p) => p.id == id).firstOrNull;
  final p = find(m == FertMethod.fertigation ? 'map' : 'dap');
  final k = find(m == FertMethod.fertigation ? 'potassium_nitrate' : 'sop');
  final n = find('urea');
  if (p == null || k == null || n == null) return null;
  return (p: _engine(p), k: _engine(k), n: _engine(n));
}

/// The season's fertilizer plan for a farm, or why there is none.
({FertilizerPlan? plan, NoPlanReason? reason}) farmFertilizerPlan({
  required FarmRecord farm,
  required Crop? crop,
  required List<FertilizerProductInfo> products,
  required DateTime today,
  double? irrigationMmSeason,
}) {
  if (crop == null) return (plan: null, reason: NoPlanReason.noCrop);
  final method = methodFor(farm.irrigation);
  final soil = farm.soil;
  final pClass = soil.pMgKg == null ? null : classifySoilTest(soil.pMgKg!, fao13P);
  final kClass = soil.kMgKg == null ? null : classifySoilTest(soil.kMgKg!, fao13K);
  final sources = defaultProducts(products, method);
  if (sources == null) return (plan: null, reason: NoPlanReason.noUptakeData);

  final byTrees = crop.treeRates.isNotEmpty;
  FertilizerNeed need;
  double? yieldTHa;
  var omaniAverage = false;
  List<FertDose> split;
  late final DateTime Function(FertDose) dateOf;
  if (byTrees) {
    if (farm.trees == null || farm.treeAgeYears == null) return (plan: null, reason: NoPlanReason.needsTrees);
    final rate = crop.treeRates.where((r) => r.covers(farm.treeAgeYears!)).firstOrNull;
    if (rate == null || rate.n == null) return (plan: null, reason: NoPlanReason.noUptakeData);
    // FAO prints "Phosphorus" and "Potassium" without saying element or
    // oxide; they are used here as P2O5 and K2O. NEEDS OWNER REVIEW.
    need = fertilizerNeed(FertilizerRequest(
      areaM2: farm.areaM2,
      method: method,
      treeRateG: Npk(rate.n!, rate.p ?? 0, rate.k ?? 0),
      trees: farm.trees,
      pClass: pClass,
      kClass: kClass,
      waterNo3NMgL: farm.waterNo3N,
      irrigationMmSeason: irrigationMmSeason,
    ));
    split = splitTreeYear(method);
    // The next twelve months, mid-month.
    dateOf = (d) {
      final m = d.dayOffset;
      var y = today.year;
      if (m < today.month || (m == today.month && today.day > 15)) y++;
      return DateTime(y, m, 15);
    };
  } else {
    final u = crop.nutrientUptake;
    if (u == null || !u.perFreshTonne) return (plan: null, reason: NoPlanReason.noUptakeData);
    yieldTHa = farm.targetYieldTPerHa;
    if (yieldTHa == null) {
      yieldTHa = averageYieldTPerHa([
        for (final y in crop.omaniProduction) (areaFeddan: y.areaFeddan, productionT: y.productionT)
      ]);
      omaniAverage = yieldTHa != null;
    }
    if (yieldTHa == null) return (plan: null, reason: NoPlanReason.needsYield);
    need = fertilizerNeed(FertilizerRequest(
      areaM2: farm.areaM2,
      method: method,
      uptake: CropUptake(perTonne: Npk(u.n, u.p2o5, u.k2o)),
      targetYieldTPerHa: yieldTHa,
      pClass: pClass,
      kClass: kClass,
      waterNo3NMgL: farm.waterNo3N,
      irrigationMmSeason: irrigationMmSeason,
    ));
    final stages = crop.stages.map((s) => s.durationDays).toList();
    split = splitSeason(stageDays: stages.isEmpty ? const [120] : stages, method: method, sandy: soil.sandy);
    final planted = farm.plantedOn ?? today;
    dateOf = (d) => DateTime(planted.year, planted.month, planted.day + d.dayOffset);
  }

  final doses = <PlannedDose>[
    for (final d in split)
      () {
        final nut = Npk(need.need.n * d.share.n, need.need.p2o5 * d.share.p2o5, need.need.k2o * d.share.k2o);
        final items = toProducts(nut, pSource: sources.p, kSource: sources.k, nSource: sources.n);
        return PlannedDose(
          date: dateOf(d),
          nutrients: nut,
          products: items,
          tankWarnings: method == FertMethod.fertigation ? tankWarnings([for (final i in items) i.product]) : const [],
        );
      }(),
  ]..sort((a, b) => a.date.compareTo(b.date));

  return (
    plan: FertilizerPlan(
      need: need,
      doses: doses,
      method: method,
      targetYieldTPerHa: yieldTHa,
      yieldIsOmaniAverage: omaniAverage,
      byTrees: byTrees,
      calcareousHint: (soil.ph ?? 0) > 7.5,
    ),
    reason: null,
  );
}

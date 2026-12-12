/// Fertilizer needs, products, splits and cost for one plot and season
/// (SPEC §7, PLAN 2.1). Main source: FAO Fertilizer and Plant Nutrition
/// Bulletin 16, "Plant nutrition for food security" (Roy et al., 2006),
/// cited below as B16 with its page. Values the bulletin does not print are
/// marked NEEDS OWNER REVIEW.
library;

import 'dart:math' as math;

import 'trace.dart';
import 'units.dart';

/// How the fertilizer reaches the roots.
enum FertMethod { broadcast, fertigation }

/// Soil-test fertility classes (B16 Table 13, FAO 1980, p. 78).
enum SoilClass { veryLow, low, medium, high, veryHigh }

/// Nutrients in fertilizer units: N, P2O5 and K2O, kg.
class Npk {
  const Npk(this.n, this.p2o5, this.k2o);
  final double n, p2o5, k2o;
  static const zero = Npk(0, 0, 0);
  Npk operator +(Npk o) => Npk(n + o.n, p2o5 + o.p2o5, k2o + o.k2o);
  Npk operator *(double f) => Npk(n * f, p2o5 * f, k2o * f);
  @override
  String toString() => 'N ${n.toStringAsFixed(2)}, P2O5 ${p2o5.toStringAsFixed(2)}, K2O ${k2o.toStringAsFixed(2)}';
}

/// Limits of one nutrient's soil-test classes: a value below [veryLowBelow]
/// is very low, below [lowBelow] low, and so on (B16 Table 13).
class SoilTestLimits {
  const SoilTestLimits(this.veryLowBelow, this.lowBelow, this.mediumBelow, this.highBelow);
  final double veryLowBelow, lowBelow, mediumBelow, highBelow;
}

/// B16 Table 13 (p. 78), available P and exchangeable K in mg/kg, soils of
/// medium CEC: very low < 5 / < 50, low 5-9 / 50-100, medium 10-17 / 100-175,
/// high 18-25 / 175-300, very high > 25 / > 300.
const fao13P = SoilTestLimits(5, 10, 18, 26);
const fao13K = SoilTestLimits(50, 100, 175, 301);

SoilClass classifySoilTest(double mgPerKg, SoilTestLimits l) {
  if (mgPerKg.isNaN || mgPerKg < 0 || mgPerKg > 10000) {
    throw CalcInputError('soilTest', 'soil test value $mgPerKg mg/kg is not plausible');
  }
  if (mgPerKg < l.veryLowBelow) return SoilClass.veryLow;
  if (mgPerKg < l.lowBelow) return SoilClass.low;
  if (mgPerKg < l.mediumBelow) return SoilClass.medium;
  if (mgPerKg < l.highBelow) return SoilClass.high;
  return SoilClass.veryHigh;
}

/// Share of the crop's P2O5 or K2O uptake to apply, by soil-test class:
/// build up where the soil is poor, replace what the crop takes where it is
/// medium, little or nothing where it is rich (B16 Table 13 gives expected
/// yield without fertilizer of < 50 %, 50-80 %, 80-100 % and 100 %).
/// Uptake rather than uptake ÷ first-year recovery, because P left in the
/// soil keeps working and its long-term recovery "may approach 100 percent"
/// (B16 p. 161). NEEDS OWNER REVIEW: the factors are not printed in a source.
double soilClassFactor(SoilClass c) => switch (c) {
      SoilClass.veryLow => 1.5,
      SoilClass.low => 1.25,
      SoilClass.medium => 1.0,
      SoilClass.high => 0.5,
      SoilClass.veryHigh => 0.0,
    };

/// First-crop recovery of mineral N: 50-70 % (B16 Table 31, p. 160), the
/// middle taken.
const mineralNRecovery = 0.60;

/// Fertigation feeds the roots in step with demand; B16 p. 218: "The saving
/// may be up to 30-50 percent of water and nutrients". The lower end is used.
/// NEEDS OWNER REVIEW.
const fertigationSaving = 0.30;

/// What the crop takes per unit of harvest (B16 Tables 28-29), or per tree.
class CropUptake {
  const CropUptake({required this.perTonne});
  final Npk perTonne;
}

class FertilizerRequest {
  const FertilizerRequest({
    required this.areaM2,
    required this.method,
    this.uptake,
    this.targetYieldTPerHa,
    this.treeRateG,
    this.trees,
    this.pClass,
    this.kClass,
    this.waterNo3NMgL,
    this.irrigationMmSeason,
  });

  final double areaM2;
  final FertMethod method;

  /// Seasonal crops: uptake per tonne × target yield.
  final CropUptake? uptake;
  final double? targetYieldTPerHa;

  /// Trees: grams of N, P2O5 and K2O per tree per year, × number of trees.
  final Npk? treeRateG;
  final int? trees;

  /// Soil-test classes; null without a soil test (the result is an estimate).
  final SoilClass? pClass, kClass;

  /// Nitrate-N in the irrigation water (mg/L) and the season's water (mm):
  /// that N is free fertilizer (FAO-29, nitrogen in irrigation water).
  final double? waterNo3NMgL;
  final double? irrigationMmSeason;
}

class FertilizerNeed {
  const FertilizerNeed({required this.need, required this.steps, required this.confidence});

  /// Nutrients to apply over the season for the whole plot, kg.
  final Npk need;
  final List<CalcStep> steps;
  final Confidence confidence;
}

/// The season's nutrients to apply for a plot (SPEC §7 steps 1-3).
FertilizerNeed fertilizerNeed(FertilizerRequest r) {
  final steps = <CalcStep>[];
  final conf = <Confidence>[];
  void step(String id, String f, double v, String u, String s) =>
      steps.add(CalcStep(id: id, formula: f, value: v, unit: u, source: s));
  if (r.areaM2 <= 0 || r.areaM2 > 50e6) throw CalcInputError('areaM2', 'area ${r.areaM2} m² is not plausible');
  final ha = r.areaM2 / 10000;

  // Step 1: what the crop takes up.
  Npk uptake;
  if (r.treeRateG != null) {
    final n = r.trees;
    if (n == null || n < 1 || n > 100000) throw CalcInputError('trees', 'number of trees $n is not plausible');
    uptake = r.treeRateG! * (n / 1000);
    step('tree_need', 'need = rate (g/tree/year) × trees / 1000', uptake.n, 'kg N', 'FAO Date palm cultivation ch. VI, Tables 44-45');
  } else {
    final u = r.uptake;
    final y = r.targetYieldTPerHa;
    if (u == null || y == null) throw CalcInputError('uptake', 'the crop uptake and target yield are both needed');
    if (y <= 0 || y > 500) throw CalcInputError('targetYield', 'target yield $y t/ha is not plausible');
    uptake = u.perTonne * (y * ha);
    step('uptake_n', 'N uptake = N per tonne × yield (t/ha) × area (ha)', uptake.n, 'kg', 'B16 Tables 28-29, pp. 154-156');
    step('uptake_p', 'P2O5 uptake = P2O5 per tonne × yield × area', uptake.p2o5, 'kg', 'B16 Tables 28-29');
    step('uptake_k', 'K2O uptake = K2O per tonne × yield × area', uptake.k2o, 'kg', 'B16 Tables 28-29');
  }

  // Step 2: what the soil and the water already give.
  final fp = r.pClass == null ? 1.0 : soilClassFactor(r.pClass!);
  final fk = r.kClass == null ? 1.0 : soilClassFactor(r.kClass!);
  if (r.pClass == null || r.kClass == null) conf.add(Confidence.estimate);
  var waterN = 0.0;
  if (r.waterNo3NMgL != null && r.irrigationMmSeason != null) {
    if (r.waterNo3NMgL! < 0 || r.waterNo3NMgL! > 500) {
      throw CalcInputError('waterNo3N', 'nitrate-N ${r.waterNo3NMgL} mg/L is not plausible');
    }
    // 1 mm on 1 ha is 10 m³ = 10 000 L, so mg/L × mm × ha × 0.01 = kg.
    waterN = r.waterNo3NMgL! * r.irrigationMmSeason! * ha * 0.01;
    step('water_n', 'N from water = NO3-N (mg/L) × water (mm) × area (ha) × 0.01', waterN, 'kg',
        'FAO-29 (nitrogen in irrigation water); 1 mm on 1 ha = 10 m³');
  } else {
    conf.add(Confidence.estimate);
  }
  step('p_factor', 'P2O5 share by soil-test class', fp, '', 'B16 Table 13 (factors NEED OWNER REVIEW)');
  step('k_factor', 'K2O share by soil-test class', fk, '', 'B16 Table 13 (factors NEED OWNER REVIEW)');

  // Step 3: losses on the way to the roots.
  final saving = r.method == FertMethod.fertigation ? fertigationSaving : 0.0;
  final n = math.max(0.0, uptake.n / mineralNRecovery - waterN) * (1 - saving);
  final p = uptake.p2o5 * fp * (1 - saving);
  final k = uptake.k2o * fk * (1 - saving);
  step('n_need', 'N = (uptake / ${mineralNRecovery.toStringAsFixed(2)} − water N) × (1 − ${saving.toStringAsFixed(2)})', n,
      'kg', 'B16 Table 31 p. 160; fertigation p. 218');
  step('p_need', 'P2O5 = uptake × class share × (1 − saving)', p, 'kg', 'B16 p. 161 (residual P)');
  step('k_need', 'K2O = uptake × class share × (1 − saving)', k, 'kg', 'B16 Table 13');
  return FertilizerNeed(need: Npk(n, p, k), steps: steps, confidence: Confidence.weakest([Confidence.medium, ...conf]));
}

/// A fertilizer grade (B16 Tables 16-18).
class FertProduct {
  const FertProduct({required this.id, required this.n, required this.p2o5, required this.k2o, this.ca = 0, this.s = 0});
  final String id;
  final double n, p2o5, k2o, ca, s; // percent
}

/// Product needed to give [elementKg] at [pct] percent (SPEC §7 step 5):
/// 100 g N from urea (46 % N) = 217 g urea.
double productKg(double elementKg, double pct) {
  if (pct <= 0 || pct > 100) throw CalcInputError('pct', 'nutrient content $pct % is not plausible');
  if (elementKg < 0) throw CalcInputError('elementKg', 'nutrient amount must be zero or more');
  return elementKg / (pct / 100);
}

class ProductAmount {
  const ProductAmount(this.product, this.kg);
  final FertProduct product;
  final double kg;
}

/// Turns nutrients into products: P first (it brings some N), then K (it may
/// bring N), then the rest of N. [pSource], [kSource] and [nSource] are the
/// farmer's or the defaults' choices.
List<ProductAmount> toProducts(Npk need, {required FertProduct pSource, required FertProduct kSource, required FertProduct nSource}) {
  if (pSource.p2o5 <= 0 || kSource.k2o <= 0 || nSource.n <= 0) {
    throw CalcInputError('products', 'each source must contain its nutrient');
  }
  final out = <ProductAmount>[];
  var nLeft = need.n;
  if (need.p2o5 > 0) {
    final kg = productKg(need.p2o5, pSource.p2o5);
    out.add(ProductAmount(pSource, kg));
    nLeft -= kg * pSource.n / 100;
  }
  if (need.k2o > 0) {
    final kg = productKg(need.k2o, kSource.k2o);
    out.add(ProductAmount(kSource, kg));
    nLeft -= kg * kSource.n / 100;
  }
  if (nLeft > 0) out.add(ProductAmount(nSource, productKg(nLeft, nSource.n)));
  return out;
}

/// Bags to buy: whole bags, never short.
int bags(double kg, double bagKg) {
  if (bagKg <= 0) throw CalcInputError('bagKg', 'bag size must be more than zero');
  return (kg / bagKg - 1e-9).ceil().clamp(0, 1 << 30);
}

/// Cost in rials: Σ kg × price per kg.
double cost(List<ProductAmount> items, Map<String, double> pricePerKg) => items.fold(
      0.0,
      (a, i) {
        final p = pricePerKg[i.product.id];
        if (p == null) return a;
        if (p < 0) throw CalcInputError('price', 'price must be zero or more');
        return a + i.kg * p;
      },
    );

/// One dose on one day: the season's nutrients split by stage.
class FertDose {
  const FertDose(this.dayOffset, this.share, this.label);

  /// Days after planting (seasonal crops) or the month (trees, 1-12).
  final int dayOffset;
  final Npk share; // fraction of the season's N, P2O5, K2O
  final String label;
}

/// How the season's nutrients are spread (B16): P and K "most effective where
/// applied as a basal dressing before or at planting" (p. 242); "total N
/// should be split between a basal and a top-dressing" (p. 239), in "3-5 split
/// applications" (p. 142); on sandy soils split N, and K too, to cut leaching
/// (pp. 86, 202). Fertigation feeds "in synchronization with" demand
/// (p. 218): weekly doses through the season. NEEDS OWNER REVIEW: the exact
/// shares per dose are not printed.
List<FertDose> splitSeason({
  required List<int> stageDays,
  required FertMethod method,
  bool sandy = false,
}) {
  if (stageDays.isEmpty || stageDays.any((d) => d <= 0)) throw CalcInputError('stageDays', 'stage lengths must be positive');
  final total = stageDays.reduce((a, b) => a + b);
  if (method == FertMethod.fertigation) {
    final weeks = math.max(1, (total / 7).floor());
    return [for (var w = 0; w < weeks; w++) FertDose(w * 7, Npk(1 / weeks, 1 / weeks, 1 / weeks), 'week ${w + 1}')];
  }
  // Broadcast: basal at planting, then top-dressings at the start of the
  // following stages (development, mid-season).
  final starts = <int>[0];
  var acc = 0;
  for (var i = 0; i < stageDays.length - 1 && starts.length < (sandy ? 4 : 3); i++) {
    acc += stageDays[i];
    starts.add(acc);
  }
  final nShare = 1 / starts.length;
  final kBasal = sandy ? 0.5 : 1.0;
  return [
    for (var i = 0; i < starts.length; i++)
      FertDose(
        starts[i],
        Npk(nShare, i == 0 ? 1.0 : 0.0,
            i == 0 ? kBasal : (sandy ? (1 - kBasal) / (starts.length - 1) : 0.0)),
        i == 0 ? 'basal' : 'top-dressing $i',
      ),
  ];
}

/// Trees by calendar month (FAO Date palm cultivation ch. VI, section
/// III.7.1): broadcast in February and July (northern hemisphere); fertigation
/// N monthly for 8 months from November (Table 46 footnote: "per month for a
/// period of 8 months"; the text says "November till August", 10 months:
/// NEEDS OWNER REVIEW), P and K every 3 months (4 doses).
List<FertDose> splitTreeYear(FertMethod method) {
  if (method == FertMethod.broadcast) {
    return const [FertDose(2, Npk(0.5, 0.5, 0.5), 'February'), FertDose(7, Npk(0.5, 0.5, 0.5), 'July')];
  }
  const nMonths = [11, 12, 1, 2, 3, 4, 5, 6, 7, 8];
  const pkMonths = [11, 2, 5, 8];
  return [
    for (final m in nMonths.take(8)) FertDose(m, Npk(1 / 8, pkMonths.contains(m) ? 0.25 : 0, pkMonths.contains(m) ? 0.25 : 0), 'month $m'),
    for (final m in pkMonths.where((m) => !nMonths.take(8).contains(m))) FertDose(m, const Npk(0, 0.25, 0.25), 'month $m'),
  ];
}

/// Mixing warnings for one tank (SPEC §7): calcium nitrate with phosphates or
/// sulphates precipitates and blocks drippers.
List<String> tankWarnings(List<FertProduct> inTank) {
  final hasCa = inTank.any((p) => p.ca > 0);
  final hasP = inTank.any((p) => p.p2o5 > 0);
  final hasS = inTank.any((p) => p.s > 0);
  return [if (hasCa && hasP) 'calcium_phosphate', if (hasCa && hasS) 'calcium_sulphate'];
}

/// Omani average yield in t/ha from area (feddan) and production (t) for some
/// years (NCSI yearbook Table 5-2): total production ÷ total area ÷ the feddan
/// in ha (4200 m², Ministerial Decision 84/2020). Null without usable rows.
double? averageYieldTPerHa(List<({double areaFeddan, double productionT})> years) {
  final ok = years.where((y) => y.areaFeddan > 0 && y.productionT >= 0).toList();
  if (ok.isEmpty) return null;
  final area = ok.fold<double>(0, (a, y) => a + y.areaFeddan);
  final prod = ok.fold<double>(0, (a, y) => a + y.productionT);
  return prod / area / (omaniFeddanM2 / 10000);
}

/// Whole packs to buy for [kg] and what they cost: packs × pack price.
({int packs, double cost}) packsCost(double kg, double packKg, double packPrice) {
  if (packPrice < 0) throw CalcInputError('price', 'price must be zero or more');
  final n = bags(kg, packKg);
  return (packs: n, cost: n * packPrice);
}

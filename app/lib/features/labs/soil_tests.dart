import 'dart:convert';
import 'dart:math';

import 'package:calc_engine/calc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';

/// One soil laboratory report for a farm (PLAN 4.1). Kept on the device, so
/// the history works offline; the newest report also updates the farm's soil,
/// which the fertilizer plan reads.
@immutable
class SoilTest {
  const SoilTest({
    required this.id,
    required this.farmId,
    required this.date,
    this.ecDsm,
    this.ecBasis = EcBasis.unknown,
    this.ph,
    this.organicMatterPct,
    this.limePct,
    this.pMgKg,
    this.kMgKg,
    this.sandPct,
    this.siltPct,
    this.clayPct,
    this.lab,
  });

  final String id, farmId;
  final DateTime date;
  final double? ecDsm;

  /// Which extract the lab measured EC in; only the saturated paste (ECe)
  /// can be compared with the crop's tolerance.
  final EcBasis ecBasis;
  final double? ph, organicMatterPct, limePct, pMgKg, kMgKg;
  final double? sandPct, siltPct, clayPct;
  final String? lab;

  /// Soil salinity comparable with crop tables, when the lab gave ECe.
  double? get ece => ecBasis == EcBasis.saturatedPaste ? ecDsm : null;

  /// USDA texture from the particle sizes, when all three add up.
  UsdaTexture? get texture {
    final s = sandPct, si = siltPct, c = clayPct;
    if (s == null || si == null || c == null) return null;
    try {
      return usdaTexture(s, si, c);
    } catch (_) {
      return null;
    }
  }

  bool get isEmpty =>
      [ecDsm, ph, organicMatterPct, limePct, pMgKg, kMgKg, sandPct, siltPct, clayPct].every((v) => v == null);

  Map<String, dynamic> toJson() => {
    'id': id,
    'farm': farmId,
    'date': date.toIso8601String().substring(0, 10),
    'ec': ?ecDsm,
    'ec_basis': ecBasis.name,
    'ph': ?ph,
    'om': ?organicMatterPct,
    'lime': ?limePct,
    'p': ?pMgKg,
    'k': ?kMgKg,
    'sand': ?sandPct,
    'silt': ?siltPct,
    'clay': ?clayPct,
    'lab': ?lab,
  };

  static SoilTest? tryParse(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], farm = j['farm'], date = DateTime.tryParse('${j['date']}');
    if (id is! String || farm is! String || date == null) return null;
    double? d(Object? v) => v is num ? v.toDouble() : null;
    return SoilTest(
      id: id,
      farmId: farm,
      date: date,
      ecDsm: d(j['ec']),
      ecBasis: EcBasis.values.where((b) => b.name == j['ec_basis']).firstOrNull ?? EcBasis.unknown,
      ph: d(j['ph']),
      organicMatterPct: d(j['om']),
      limePct: d(j['lime']),
      pMgKg: d(j['p']),
      kMgKg: d(j['k']),
      sandPct: d(j['sand']),
      siltPct: d(j['silt']),
      clayPct: d(j['clay']),
      lab: j['lab'] is String ? j['lab'] as String : null,
    );
  }

  SoilTest withId(String newId) => SoilTest.tryParse({...toJson(), 'id': newId})!;
}

const soilTestsPrefKey = 'farm.soil_tests.v1';

final soilTestsProvider = NotifierProvider<SoilTestsController, List<SoilTest>>(SoilTestsController.new);

/// All farms' reports, newest first.
class SoilTestsController extends Notifier<List<SoilTest>> {
  @override
  List<SoilTest> build() {
    final raw = ref.read(sharedPreferencesProvider).getString(soilTestsPrefKey);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return [for (final e in list) ?SoilTest.tryParse(e)]..sort((a, b) => b.date.compareTo(a.date));
    } catch (_) {
      return const [];
    }
  }

  List<SoilTest> forFarm(String farmId) => [
    for (final t in state)
      if (t.farmId == farmId) t,
  ];

  /// Saves the report; when it is the farm's newest, the farm's soil takes its
  /// values so the fertilizer plan and the advisor use them.
  Future<void> add(SoilTest t) async {
    final saved = t.withId('${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}');
    state = [saved, ...state]..sort((a, b) => b.date.compareTo(a.date));
    await _save();
    await _applyNewest(t.farmId);
  }

  Future<void> remove(String id) async {
    final farm = state.where((t) => t.id == id).firstOrNull?.farmId;
    state = [
      for (final t in state)
        if (t.id != id) t,
    ];
    await _save();
    if (farm != null) await _applyNewest(farm);
  }

  Future<void> _applyNewest(String farmId) async {
    final newest = forFarm(farmId).firstOrNull;
    final farm = ref.read(farmRecordsProvider).where((f) => f.id == farmId).firstOrNull;
    if (newest == null || farm == null) return;
    final updated = applySoilTest(farm, newest);
    if (updated != null) await ref.read(farmRecordsProvider.notifier).replace(updated);
  }

  Future<void> _save() =>
      ref.read(sharedPreferencesProvider).setString(soilTestsPrefKey, jsonEncode([for (final t in state) t.toJson()]));
}

/// The farm with the report's values as its soil (level: lab). Values the
/// report does not have keep what the farm had; EC is copied only as ECe,
/// because the farm's soil EC is read as saturated-paste salinity.
FarmRecord? applySoilTest(FarmRecord farm, SoilTest t) {
  final s = farm.soil;
  final soil = SoilInfo(
    level: SoilLevel.lab,
    hand: s.hand,
    gravel: s.gravel,
    saltCrust: s.saltCrust,
    infiltration: s.infiltration,
    sandPct: t.texture != null ? t.sandPct : s.sandPct,
    siltPct: t.texture != null ? t.siltPct : s.siltPct,
    clayPct: t.texture != null ? t.clayPct : s.clayPct,
    ecDsm: t.ece ?? s.ecDsm,
    ph: t.ph ?? s.ph,
    organicMatterPct: t.organicMatterPct ?? s.organicMatterPct,
    texture: t.texture ?? s.texture,
    pMgKg: t.pMgKg ?? s.pMgKg,
    kMgKg: t.kMgKg ?? s.kMgKg,
  );
  return FarmRecord.tryParse(farm.toJson()..['soil'] = soil.toJson());
}

// ---------------------------------------------------------------------------
// Reading the report

/// How a value looks to the farmer: fine, worth watching, a problem.
enum Tone { good, watch, problem }

enum SoilItem { salinity, ph, lime, organicMatter, phosphorus, potassium }

/// One line of the report: the engine's class and what it means for this crop.
@immutable
class SoilReading {
  const SoilReading(
    this.item,
    this.value,
    this.tone, {
    this.klass,
    this.yieldPct,
    this.cropFit,
    this.ironZincRisk = false,
    this.needsPaste = false,
    this.needsTexture = false,
    this.soilClass,
  });
  final SoilItem item;
  final double value;
  final Tone tone;

  /// The engine's class (PhClass, LimeLevel, SalinityClass, OmClass).
  final Enum? klass;

  /// Salinity: the crop's expected yield, percent.
  final double? yieldPct;

  /// pH against the crop's range.
  final CropFit? cropFit;
  final bool ironZincRisk;

  /// EC not measured in the saturated paste: cannot be compared.
  final bool needsPaste;

  /// Organic matter without a texture the table covers.
  final bool needsTexture;

  /// P and K: the FAO Bulletin 16 class the fertilizer plan uses.
  final SoilClass? soilClass;
}

/// Reads every value the report has, for [crop] when known.
List<SoilReading> readSoilTest(SoilTest t, {CropRequirements? crop, UsdaTexture? farmTexture}) {
  final out = <SoilReading>[];
  final ec = t.ecDsm;
  if (ec != null) {
    if (t.ecBasis != EcBasis.saturatedPaste) {
      out.add(SoilReading(SoilItem.salinity, ec, Tone.watch, needsPaste: true));
    } else {
      final k = soilSalinityClass(ec);
      final a = crop?.eceThreshold;
      final y = a == null ? null : salinityYieldPct(ece: ec, threshold: a, slope: crop?.eceSlope);
      final tone = a != null
          ? (ec <= a ? Tone.good : ((y ?? 0) >= 80 ? Tone.watch : Tone.problem))
          : (k.index <= SalinityClass.low.index
                ? Tone.good
                : (k == SalinityClass.moderate ? Tone.watch : Tone.problem));
      out.add(SoilReading(SoilItem.salinity, ec, tone, klass: k, yieldPct: a == null ? null : y));
    }
  }
  final ph = t.ph;
  if (ph != null) {
    final fit = phFit(ph, min: crop?.phMin, max: crop?.phMax);
    final risk = ph > ironZincRiskPh;
    final tone = fit == null || fit == CropFit.within ? (risk ? Tone.watch : Tone.good) : Tone.problem;
    out.add(SoilReading(SoilItem.ph, ph, tone, klass: phClass(ph), cropFit: fit, ironZincRisk: risk));
  }
  final lime = t.limePct;
  if (lime != null) {
    final k = limeLevel(lime);
    out.add(SoilReading(SoilItem.lime, lime, k == LimeLevel.high ? Tone.watch : Tone.good, klass: k));
  }
  final om = t.organicMatterPct;
  if (om != null) {
    final tex = t.texture ?? farmTexture;
    final k = tex == null ? null : organicMatterClass(om, tex);
    out.add(
      SoilReading(
        SoilItem.organicMatter,
        om,
        k == null ? Tone.watch : (k.index <= OmClass.low.index ? Tone.watch : Tone.good),
        klass: k,
        needsTexture: k == null,
      ),
    );
  }
  for (final (item, v, limits) in [(SoilItem.phosphorus, t.pMgKg, fao13P), (SoilItem.potassium, t.kMgKg, fao13K)]) {
    if (v == null) continue;
    final c = classifySoilTest(v, limits);
    final tone = switch (c) {
      SoilClass.veryLow || SoilClass.low => Tone.problem,
      SoilClass.medium => Tone.watch,
      _ => Tone.good,
    };
    out.add(SoilReading(item, v, tone, soilClass: c));
  }
  return out;
}

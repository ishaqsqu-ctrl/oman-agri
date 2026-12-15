import 'dart:convert';

import 'package:calc_engine/calc_engine.dart'
    show AreaUnit, Confidence, IrrigationMethod, LatLon, SoilTexture, UsdaTexture, fromSquareMetres, isSandy, waterGroup;
import 'package:intl/intl.dart' show NumberFormat;
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/auth.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/features/farm/farm_location.dart' show nearestWilayat;
import 'package:oman_agri/features/map/map_labels.dart' show PlaceName, placeNamesProvider;
import 'package:supabase_flutter/supabase_flutter.dart';

/// How much the farmer told us about the soil (SPEC §5): each level raises
/// the confidence of the schedules.
enum SoilLevel { map, description, lab }

/// The hand-feel test (SPEC §5 level 2): gritty, smooth, sticky.
enum HandTexture { sandy, loamy, clayey }

/// How fast a bucket of water soaks in (level 2).
enum Infiltration { fast, medium, slow }

enum WaterSource { well, falaj, municipal, desalinated, other }

@immutable
class SoilInfo {
  const SoilInfo({
    this.level = SoilLevel.map,
    this.hand,
    this.gravel,
    this.saltCrust,
    this.infiltration,
    this.sandPct,
    this.siltPct,
    this.clayPct,
    this.ecDsm,
    this.ph,
    this.organicMatterPct,
    this.texture,
    this.pMgKg,
    this.kMgKg,
  });
  final SoilLevel level;
  final HandTexture? hand;
  final bool? gravel, saltCrust;
  final Infiltration? infiltration;
  final double? sandPct, siltPct, clayPct, ecDsm, ph, organicMatterPct;

  /// Available P (Olsen) and exchangeable K, mg/kg, from the lab report.
  final double? pMgKg, kMgKg;

  /// USDA texture class: chosen from the lab report or worked out from the
  /// particle sizes (engine); wins over the hand-feel test.
  final UsdaTexture? texture;

  /// The FAO-56 soil-water group the irrigation engine uses.
  SoilTexture? get waterTexture => texture != null
      ? waterGroup(texture!)
      : switch (hand) {
          HandTexture.sandy => SoilTexture.sand,
          HandTexture.loamy => SoilTexture.loam,
          HandTexture.clayey => SoilTexture.clay,
          null => null,
        };

  /// Light soils: more fertilizer splits.
  bool get sandy => texture != null ? isSandy(texture!) : hand == HandTexture.sandy;

  Confidence get confidence => switch (level) {
    SoilLevel.map => Confidence.estimate,
    SoilLevel.description => Confidence.medium,
    SoilLevel.lab => Confidence.precise,
  };

  /// The database's texture names (soil_profiles.texture).
  /// The silty clay loam group is stored as clay_loam, the nearest name the
  /// table allows.
  String? get textureName => switch (waterTexture) {
    SoilTexture.sand => 'sand',
    SoilTexture.loamySand => 'loamy_sand',
    SoilTexture.sandyLoam => 'sandy_loam',
    SoilTexture.loam => 'loam',
    SoilTexture.siltLoam => 'silt_loam',
    SoilTexture.siltyClayLoam => 'clay_loam',
    SoilTexture.clay => 'clay',
    null => null,
  };

  Map<String, dynamic> toJson() => {
    'level': level.name,
    'hand': ?hand?.name,
    'gravel': ?gravel,
    'salt_crust': ?saltCrust,
    'infiltration': ?infiltration?.name,
    'sand': ?sandPct,
    'silt': ?siltPct,
    'clay': ?clayPct,
    'ec': ?ecDsm,
    'ph': ?ph,
    'om': ?organicMatterPct,
    'texture': ?texture?.name,
    'p': ?pMgKg,
    'k': ?kMgKg,
  };

  static SoilInfo fromJson(Map j) {
    T? e<T extends Enum>(List<T> vs, Object? n) => vs.where((v) => v.name == n).firstOrNull;
    double? d(Object? v) => v is num ? v.toDouble() : null;
    return SoilInfo(
      level: e(SoilLevel.values, j['level']) ?? SoilLevel.map,
      hand: e(HandTexture.values, j['hand']),
      gravel: j['gravel'] as bool?,
      saltCrust: j['salt_crust'] as bool?,
      infiltration: e(Infiltration.values, j['infiltration']),
      sandPct: d(j['sand']),
      siltPct: d(j['silt']),
      clayPct: d(j['clay']),
      ecDsm: d(j['ec']),
      ph: d(j['ph']),
      organicMatterPct: d(j['om']),
      texture: e(UsdaTexture.values, j['texture']),
      pMgKg: d(j['p']),
      kMgKg: d(j['k']),
    );
  }
}

/// One farm with one plot, as the add-farm journey creates it (SPEC §3).
@immutable
class FarmRecord {
  const FarmRecord({
    required this.id,
    required this.name,
    required this.location,
    this.boundary = const [],
    required this.areaM2,
    this.cropId,
    this.plantedOn,
    required this.irrigation,
    this.soil = const SoilInfo(),
    this.waterSource,
    this.waterEc,
    this.systemFlowLph,
    this.waterNo3N,
    this.trees,
    this.treeAgeYears,
    this.targetYieldTPerHa,
    required this.createdAt,
    this.remoteId,
  });
  final String id, name;
  final LatLon location;

  /// Plot corners drawn on the map; empty when the area was typed.
  final List<LatLon> boundary;
  final double areaM2;
  final String? cropId;
  final DateTime? plantedOn;
  final IrrigationMethod irrigation;
  final SoilInfo soil;
  final WaterSource? waterSource;

  /// Irrigation water salinity from the farmer's meter, dS/m.
  final double? waterEc;

  /// Total flow of the irrigation system (L/h), for pump minutes; optional.
  final double? systemFlowLph;

  /// Nitrate-N in the irrigation water, mg/L (water test).
  final double? waterNo3N;

  /// Trees and palms: how many, and how old (fertilizer per tree).
  final int? trees;
  final int? treeAgeYears;

  /// The farmer's expected harvest, t/ha; null uses the Omani average.
  final double? targetYieldTPerHa;
  final DateTime createdAt;

  /// The farms row once synced to the account.
  final String? remoteId;

  FarmRecord synced(String remote) => copyWith(remoteId: remote);

  FarmRecord copyWith({
    String? remoteId,
    double? Function()? systemFlowLph,
    double? Function()? targetYieldTPerHa,
    int? Function()? trees,
    int? Function()? treeAgeYears,
  }) => FarmRecord(
    id: id,
    name: name,
    location: location,
    boundary: boundary,
    areaM2: areaM2,
    cropId: cropId,
    plantedOn: plantedOn,
    irrigation: irrigation,
    soil: soil,
    waterSource: waterSource,
    waterEc: waterEc,
    systemFlowLph: systemFlowLph != null ? systemFlowLph() : this.systemFlowLph,
    waterNo3N: waterNo3N,
    trees: trees != null ? trees() : this.trees,
    treeAgeYears: treeAgeYears != null ? treeAgeYears() : this.treeAgeYears,
    targetYieldTPerHa: targetYieldTPerHa != null ? targetYieldTPerHa() : this.targetYieldTPerHa,
    createdAt: createdAt,
    remoteId: remoteId ?? this.remoteId,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'lat': location.lat,
    'lon': location.lon,
    'boundary': [
      for (final p in boundary) [p.lat, p.lon],
    ],
    'area_m2': areaM2,
    'crop_id': ?cropId,
    'planted_on': ?plantedOn?.toIso8601String().substring(0, 10),
    'irrigation': irrigation.name,
    'soil': soil.toJson(),
    'water_source': ?waterSource?.name,
    'water_ec': ?waterEc,
    'flow_lph': ?systemFlowLph,
    'no3n': ?waterNo3N,
    'trees': ?trees,
    'tree_age': ?treeAgeYears,
    'target_yield': ?targetYieldTPerHa,
    'created_at': createdAt.toIso8601String(),
    'remote_id': ?remoteId,
  };

  static FarmRecord? tryParse(Object? j) {
    if (j is! Map || j['id'] is! String || j['lat'] is! num || j['lon'] is! num || j['area_m2'] is! num) return null;
    final method = IrrigationMethod.values.where((m) => m.name == j['irrigation']).firstOrNull;
    if (method == null) return null;
    return FarmRecord(
      id: j['id'] as String,
      name: j['name'] as String? ?? '',
      location: LatLon((j['lat'] as num).toDouble(), (j['lon'] as num).toDouble()),
      boundary: [
        for (final p in (j['boundary'] as List? ?? const []))
          if (p is List && p.length == 2) LatLon((p[0] as num).toDouble(), (p[1] as num).toDouble()),
      ],
      areaM2: (j['area_m2'] as num).toDouble(),
      cropId: j['crop_id'] as String?,
      plantedOn: DateTime.tryParse('${j['planted_on']}'),
      irrigation: method,
      soil: j['soil'] is Map ? SoilInfo.fromJson(j['soil'] as Map) : const SoilInfo(),
      waterSource: WaterSource.values.where((s) => s.name == j['water_source']).firstOrNull,
      waterEc: (j['water_ec'] as num?)?.toDouble(),
      systemFlowLph: (j['flow_lph'] as num?)?.toDouble(),
      waterNo3N: (j['no3n'] as num?)?.toDouble(),
      trees: (j['trees'] as num?)?.toInt(),
      treeAgeYears: (j['tree_age'] as num?)?.toInt(),
      targetYieldTPerHa: (j['target_yield'] as num?)?.toDouble(),
      createdAt: DateTime.tryParse('${j['created_at']}') ?? DateTime.now(),
      remoteId: j['remote_id'] as String?,
    );
  }
}

const farmRecordsPrefKey = 'farm.records.v1';

/// The farmer's farms, kept on the device so they work offline, and copied to
/// the account when signed in.
final farmRecordsProvider = NotifierProvider<FarmRecordsController, List<FarmRecord>>(FarmRecordsController.new);

class FarmRecordsController extends Notifier<List<FarmRecord>> {
  @override
  List<FarmRecord> build() {
    final raw = ref.read(sharedPreferencesProvider).getString(farmRecordsPrefKey);
    if (raw == null) return const [];
    try {
      return [for (final j in jsonDecode(raw) as List) ?FarmRecord.tryParse(j)];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _save() => ref
      .read(sharedPreferencesProvider)
      .setString(farmRecordsPrefKey, jsonEncode([for (final f in state) f.toJson()]));

  /// Saves on the device first; then tries the account. Returns whether it
  /// reached the account (false offline or signed out: it stays on the device).
  Future<bool> add(FarmRecord f) async {
    state = [...state.where((x) => x.id != f.id), f];
    await _save();
    return syncPending();
  }

  Future<void> replace(FarmRecord f) async {
    state = [for (final x in state) x.id == f.id ? f : x];
    await _save();
  }

  /// Copies farms not yet on the account. Safe to call any time.
  Future<bool> syncPending() async {
    // The screens that save watch accountProvider, so it is resolved here.
    final account = ref.read(accountProvider).asData?.value;
    if (account == null) return false;
    final sync = ref.read(farmSyncProvider);
    // The farm's wilayat, for the infestation alerts (4.2); nearest centre.
    List<PlaceName> places = const [];
    try {
      places = await ref.read(placeNamesProvider.future);
    } catch (_) {}
    var all = true;
    for (final f in [...state]) {
      if (f.remoteId != null) continue;
      try {
        final remote = await sync.push(f, wilayatId: nearestWilayat(places, f.location.lat, f.location.lon)?.id);
        state = [for (final x in state) x.id == f.id ? x.synced(remote) : x];
        await _save();
      } catch (_) {
        all = false;
      }
    }
    return all;
  }
}

/// Writes one farm to the account's tables (migration 20261130000006_farms.sql).
abstract class FarmSync {
  /// Returns the new farms.id.
  Future<String> push(FarmRecord f, {String? wilayatId});
}

final farmSyncProvider = Provider<FarmSync>((ref) => SupabaseFarmSync());

/// Geography values as EWKT, which PostGIS accepts through the REST API.
String pointWkt(LatLon p) => 'SRID=4326;POINT(${p.lon} ${p.lat})';
String polygonWkt(List<LatLon> ring) {
  final closed = [...ring, ring.first];
  return 'SRID=4326;POLYGON((${closed.map((p) => '${p.lon} ${p.lat}').join(',')}))';
}

class SupabaseFarmSync implements FarmSync {
  SupabaseClient get _c => Supabase.instance.client;

  @override
  Future<String> push(FarmRecord f, {String? wilayatId}) async {
    final farm = await _c
        .from('farms')
        .insert({'name': f.name, 'location': pointWkt(f.location), 'wilayat_id': ?wilayatId})
        .select('id')
        .single();
    final farmId = farm['id'] as String;
    final plot = await _c
        .from('plots')
        .insert({
          'farm_id': farmId,
          'name': f.name,
          if (f.boundary.length >= 3) 'boundary': polygonWkt(f.boundary) else 'area_m2': f.areaM2,
          'crop_id': ?f.cropId,
          'planted_on': ?f.plantedOn?.toIso8601String().substring(0, 10),
        })
        .select('id')
        .single();
    final plotId = plot['id'] as String;
    await _c.from('irrigation_systems').insert({'plot_id': plotId, 'method': f.irrigation.name});
    final s = f.soil;
    await _c.from('soil_profiles').insert({
      'plot_id': plotId,
      'level': s.level.name,
      'confidence': s.confidence.name,
      'texture': ?s.textureName,
      'sand_pct': ?s.sandPct,
      'silt_pct': ?s.siltPct,
      'clay_pct': ?s.clayPct,
      'ec_dsm': ?s.ecDsm,
      'ph': ?s.ph,
      'organic_matter_pct': ?s.organicMatterPct,
      'has_gravel': ?s.gravel,
      'salt_crust': ?s.saltCrust,
      'source': s.level == SoilLevel.map ? 'map' : 'farmer',
    });
    if (f.waterEc != null && f.waterSource != null) {
      await _c.from('water_tests').insert({'farm_id': farmId, 'source': f.waterSource!.name, 'ec_dsm': f.waterEc});
    }
    return farmId;
  }
}

/// "2,500 م² (0.60 فدان)": square metres and Omani feddans (engine conversion).
String areaLabel(AppLocalizations l, double m2) => l.farmArea(
  NumberFormat.decimalPattern('en').format(m2.round()),
  fromSquareMetres(m2, AreaUnit.feddan).toStringAsFixed(2),
);

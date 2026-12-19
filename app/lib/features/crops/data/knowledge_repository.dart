import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config.dart';
import '../../../core/locale_controller.dart';
import 'models.dart';
import 'snapshot_cache.dart';

abstract class SnapshotSource {
  Future<KnowledgeSnapshot> load();
}

class CachedSnapshotSource implements SnapshotSource {
  CachedSnapshotSource(this.cache);
  final SnapshotCache cache;

  @override
  Future<KnowledgeSnapshot> load() async {
    final s = await cache.read();
    if (s == null) throw StateError('no cached snapshot');
    return s;
  }
}

class BundledSnapshotSource implements SnapshotSource {
  BundledSnapshotSource({this.assetPath = 'assets/seed/knowledge.json'});
  final String assetPath;

  @override
  Future<KnowledgeSnapshot> load() async {
    final text = await rootBundle.loadString(assetPath);
    return KnowledgeSnapshot.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}

class SupabaseSnapshotSource implements SnapshotSource {
  SupabaseSnapshotSource(this.client, {this.pageSize = 1000});
  final SupabaseClient client;

  /// PostgREST returns at most 1000 rows per request by default, so read in
  /// pages until a short page comes back.
  final int pageSize;

  Future<List<Map<String, dynamic>>> _all(String table) async {
    final out = <Map<String, dynamic>>[];
    for (var from = 0; ; from += pageSize) {
      final page = List<Map<String, dynamic>>.from(await client.from(table).select().range(from, from + pageSize - 1));
      out.addAll(page);
      if (page.length < pageSize) return out;
    }
  }

  /// Every table the bundled snapshot has (data/export_snapshot.py), so the
  /// server copy never silently lacks pests, fertilizers or banned pesticides.
  static const tables = [
    'sources',
    'governorates',
    'wilayats',
    'crops',
    'crop_requirements',
    'crop_stages',
    'crop_kc_monthly',
    'crop_water_params',
    'crop_field_trials',
    'crop_nutrient_uptake',
    'tree_nutrient_rates',
    'omani_crop_production',
    'crop_pests',
    'crop_planting_windows',
    'crop_chill',
    'pests',
    'banned_pesticides',
    'fertilizer_products',
    'soil_test_classes',
    'nutrient_recovery',
    'research_library',
    'innovative_practices',
  ];

  @override
  Future<KnowledgeSnapshot> load() async {
    final results = await Future.wait([for (final t in tables) _all(t)]);
    final r = {for (var i = 0; i < tables.length; i++) tables[i]: results[i]};
    return assembleSnapshot(
      sources: r['sources']!,
      governorates: r['governorates']!,
      wilayats: r['wilayats']!,
      crops: r['crops']!,
      cropRequirements: r['crop_requirements']!,
      cropStages: r['crop_stages']!,
      cropKcMonthly: r['crop_kc_monthly']!,
      cropWater: r['crop_water_params']!,
      cropTrials: r['crop_field_trials']!,
      cropUptake: r['crop_nutrient_uptake']!,
      treeRates: r['tree_nutrient_rates']!,
      production: r['omani_crop_production']!,
      cropPests: r['crop_pests']!,
      plantingWindows: r['crop_planting_windows']!,
      cropChill: r['crop_chill']!,
      pests: r['pests']!,
      bannedPesticides: r['banned_pesticides']!,
      fertilizerProducts: r['fertilizer_products']!,
      soilTestClasses: r['soil_test_classes']!,
      nutrientRecovery: r['nutrient_recovery']!,
      researchLibrary: r['research_library']!,
      practices: r['innovative_practices']!,
    );
  }
}

/// Joins the knowledge table row-sets into a snapshot, in the same shape as
/// data/export_snapshot.py builds the bundled one.
/// generatedAt is the fetch time: server data is authoritative at that moment.
KnowledgeSnapshot assembleSnapshot({
  required List<Map<String, dynamic>> sources,
  required List<Map<String, dynamic>> governorates,
  required List<Map<String, dynamic>> wilayats,
  required List<Map<String, dynamic>> crops,
  required List<Map<String, dynamic>> cropRequirements,
  required List<Map<String, dynamic>> cropStages,
  List<Map<String, dynamic>> cropKcMonthly = const [],
  List<Map<String, dynamic>> cropWater = const [],
  List<Map<String, dynamic>> cropTrials = const [],
  List<Map<String, dynamic>> cropUptake = const [],
  List<Map<String, dynamic>> treeRates = const [],
  List<Map<String, dynamic>> production = const [],
  List<Map<String, dynamic>> cropPests = const [],
  List<Map<String, dynamic>> plantingWindows = const [],
  List<Map<String, dynamic>> cropChill = const [],
  List<Map<String, dynamic>> pests = const [],
  List<Map<String, dynamic>> bannedPesticides = const [],
  List<Map<String, dynamic>> fertilizerProducts = const [],
  List<Map<String, dynamic>> soilTestClasses = const [],
  List<Map<String, dynamic>> nutrientRecovery = const [],
  List<Map<String, dynamic>> researchLibrary = const [],
  List<Map<String, dynamic>> practices = const [],
  DateTime? now,
}) {
  Map<String, Map<String, dynamic>> one(List<Map<String, dynamic>> rows) => {
    for (final r in rows) r['crop_id'] as String: r,
  };
  Map<String, List<Map<String, dynamic>>> many(List<Map<String, dynamic>> rows, [String? sortBy]) {
    final m = <String, List<Map<String, dynamic>>>{};
    for (final r in rows) {
      m.putIfAbsent(r['crop_id'] as String, () => []).add(r);
    }
    if (sortBy != null) {
      for (final l in m.values) {
        l.sort((a, b) => Comparable.compare(a[sortBy] as Comparable, b[sortBy] as Comparable));
      }
    }
    return m;
  }

  final reqs = one(cropRequirements);
  final water = one(cropWater);
  final trials = one(cropTrials);
  final uptake = one(cropUptake);
  final chill = one(cropChill);
  final stages = many(cropStages, 'seq');
  final months = many(cropKcMonthly, 'month');
  final rates = many(treeRates, 'age_from_years');
  final prod = many(production, 'year');
  final links = many(cropPests, 'pest_id');
  final windows = many(plantingWindows); // Crop.fromJson sorts them.
  return KnowledgeSnapshot.fromJson({
    'schema_version': 1,
    'generated_at': (now ?? DateTime.now()).toUtc().toIso8601String(),
    'sources': sources,
    'governorates': governorates,
    'wilayats': wilayats,
    'crops': [
      for (final c in crops)
        {
          ...c,
          'requirements': reqs[c['id']],
          'stages': stages[c['id']] ?? const [],
          'kc_monthly': months[c['id']] ?? const [],
          'water': water[c['id']],
          'field_trial': trials[c['id']],
          'nutrient_uptake': uptake[c['id']],
          'tree_rates': rates[c['id']] ?? const [],
          'omani_production': prod[c['id']] ?? const [],
          'pests': links[c['id']] ?? const [],
          'planting_windows': windows[c['id']] ?? const [],
          'chill': chill[c['id']],
        },
    ],
    'banned_pesticides': bannedPesticides,
    'fertilizer_products': fertilizerProducts,
    'soil_test_classes': soilTestClasses,
    'nutrient_recovery': nutrientRecovery,
    'pests': pests,
    'research_library': researchLibrary,
    'innovative_practices': practices,
  });
}

class KnowledgeRepository {
  KnowledgeRepository({
    required this.chain,
    required this.includeDrafts,
    this.cache,
    this.networkTimeout = const Duration(seconds: 8),
  });

  final List<SnapshotSource> chain;
  final bool includeDrafts;
  final SnapshotCache? cache;
  final Duration networkTimeout;

  static bool _isLocal(SnapshotSource s) => s is CachedSnapshotSource || s is BundledSnapshotSource;

  /// Network sources are tried first (with a timeout). If they all fail, the
  /// cached and bundled snapshots are both loaded and the later generatedAt
  /// wins (tie goes to the cache), so an app update's newer bundle beats a
  /// stale cache.
  Future<KnowledgeSnapshot> load() async {
    Object? lastError;
    for (final source in chain.where((s) => !_isLocal(s))) {
      try {
        final snap = await source.load().timeout(networkTimeout);
        await _maybeWriteCache(snap);
        return _filter(snap);
      } catch (e) {
        lastError = e;
      }
    }
    KnowledgeSnapshot? cached, bundled;
    for (final source in chain.where(_isLocal)) {
      try {
        final snap = await source.load();
        if (source is CachedSnapshotSource) {
          cached ??= snap;
        } else {
          bundled ??= snap;
        }
      } catch (e) {
        lastError = e;
      }
    }
    final best = (cached != null && bundled != null)
        ? (bundled.generatedAt.isAfter(cached.generatedAt) ? bundled : cached)
        : (cached ?? bundled);
    if (best == null) throw Exception('No knowledge source available: $lastError');
    return _filter(best);
  }

  Future<void> _maybeWriteCache(KnowledgeSnapshot snap) async {
    final c = cache;
    if (c == null) return;
    try {
      if (snap.crops.isEmpty) {
        final existing = await c.read();
        if (existing != null && existing.crops.isNotEmpty) return;
      }
      await c.write(snap);
    } catch (_) {
      // A failing cache must not break loading.
    }
  }

  KnowledgeSnapshot _filter(KnowledgeSnapshot s) {
    if (includeDrafts) return s;
    bool ok(KnowledgeMeta m) => m.isPublished;
    return s.withContent(
      crops: [
        for (final c in s.crops)
          if (ok(c.meta))
            c.copyWith(
              requirements: () => c.requirements != null && ok(c.requirements!.meta) ? c.requirements : null,
              // A partial Kc curve misstates water needs: all or nothing.
              stages: c.stages.every((x) => ok(x.meta)) ? c.stages : const [],
              // Each month stands alone (a source may cover only some months).
              kcMonthly: [
                for (final m in c.kcMonthly)
                  if (ok(m.meta)) m,
              ],
              pests: [
                for (final l in c.pests)
                  if (ok(l.meta) && (s.pests[l.pestId]?.meta.isPublished ?? false)) l,
              ],
              plantingWindows: [
                for (final w in c.plantingWindows)
                  if (ok(w.meta)) w,
              ],
              chill: () => c.chill != null && ok(c.chill!.meta) ? c.chill : null,
            ),
      ],
      pests: {
        for (final p in s.pests.values)
          if (ok(p.meta)) p.id: p,
      },
      governorates: s.governorates.where((r) => ok(r.meta)).toList(),
      wilayats: s.wilayats.where((r) => ok(r.meta)).toList(),
      researchLibrary: s.researchLibrary.where((r) => ok(r.meta)).toList(),
      practices: s.practices.where((r) => ok(r.meta)).toList(),
    );
  }
}

final snapshotCacheProvider = FutureProvider<SnapshotCache>(
  (ref) => createSnapshotCache(ref.watch(sharedPreferencesProvider)),
);

/// Whether this build shows draft rows (and the draft banner). Tests override.
final includeDraftsProvider = Provider<bool>((ref) => showDrafts);

final knowledgeProvider = FutureProvider<KnowledgeSnapshot>((ref) async {
  final cache = await ref.watch(snapshotCacheProvider.future);
  final drafts = ref.watch(includeDraftsProvider);
  final repo = KnowledgeRepository(
    chain: [
      // The server only serves published rows to the app, so a review build
      // that shows drafts reads the bundled file (which has every row).
      if (hasBackend && !drafts) SupabaseSnapshotSource(Supabase.instance.client),
      CachedSnapshotSource(cache),
      BundledSnapshotSource(),
    ],
    includeDrafts: drafts,
    cache: cache,
  );
  return repo.load();
});

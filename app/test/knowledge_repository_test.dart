import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/data/snapshot_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

String fixtureText() => File('test/fixtures/knowledge_min.json').readAsStringSync();
Map<String, dynamic> fixtureJson() => jsonDecode(fixtureText()) as Map<String, dynamic>;

class FakeSource implements SnapshotSource {
  FakeSource(this.snap, {this.fail = false});
  final KnowledgeSnapshot snap;
  final bool fail;
  int calls = 0;
  @override
  Future<KnowledgeSnapshot> load() async {
    calls++;
    if (fail) throw Exception('network down');
    return snap;
  }
}

class FakeBundled extends BundledSnapshotSource {
  FakeBundled(this.snap);
  final KnowledgeSnapshot snap;
  @override
  Future<KnowledgeSnapshot> load() async => snap;
}

class HangingSource implements SnapshotSource {
  @override
  Future<KnowledgeSnapshot> load() => Completer<KnowledgeSnapshot>().future;
}

class MemCache implements SnapshotCache {
  KnowledgeSnapshot? stored;
  int writes = 0;
  @override
  Future<KnowledgeSnapshot?> read() async => stored;
  @override
  Future<void> write(KnowledgeSnapshot s) async {
    writes++;
    stored = s;
  }
}

KnowledgeSnapshot snapWith(List<String> cropIds, {String stamp = '2026-11-03T00:00:00+00:00'}) {
  final j = fixtureJson();
  j['generated_at'] = stamp;
  j['crops'] = [
    for (final id in cropIds) {...(j['crops'] as List).first as Map<String, dynamic>, 'id': id},
  ];
  return KnowledgeSnapshot.fromJson(j);
}

void main() {
  group('models', () {
    test('parses fixture', () {
      final s = KnowledgeSnapshot.fromJson(fixtureJson());
      final tomato = s.crops.firstWhere((c) => c.id == 'tomato');
      expect(tomato.stages, hasLength(4));
      expect(tomato.requirements!.tOptHigh, 27.5);
      expect(tomato.requirements!.textures, ['sand', 'loam']);
      expect(tomato.categories, [CropCategory.vegetable]);
      expect(tomato.meta.status, KnowledgeStatus.published);
      expect(tomato.meta.sourceId, 'src_a');
      expect(tomato.meta.sourcePage, 'Table 12');
      expect(s.sources['src_a']!.publisher, 'Test publisher');
      expect(tomato.localizedName(const Locale('ar')), 'طماطم');
      expect(tomato.localizedName(const Locale('en')), 'Tomato');
    });

    test('decimal field arriving as int parses', () {
      final s = KnowledgeSnapshot.fromJson(fixtureJson());
      final tomato = s.crops.firstWhere((c) => c.id == 'tomato');
      expect(tomato.stages.first.kc, 1.0);
      expect(tomato.requirements!.tMin, 10.0);
      expect(tomato.requirements!.altMax, 1500);
    });

    test('unknown category skipped, unknown status becomes draft', () {
      final s = KnowledgeSnapshot.fromJson(fixtureJson());
      final lime = s.crops.firstWhere((c) => c.id == 'lime');
      expect(lime.categories, [CropCategory.fruit, CropCategory.tree]);
      final okra = s.crops.firstWhere((c) => c.id == 'okra');
      expect(okra.meta.status, KnowledgeStatus.draft);
    });
  });

  group('KnowledgeRepository', () {
    test('falls back to bundled when network fails and no cache', () async {
      final bundled = snapWith(['bundled_crop']);
      final repo = KnowledgeRepository(
        chain: [FakeSource(bundled, fail: true), CachedSnapshotSource(MemCache()), FakeBundled(bundled)],
        includeDrafts: false,
      );
      final s = await repo.load();
      expect(s.crops.map((c) => c.id), ['bundled_crop']);
    });

    test('uses cache when network fails', () async {
      final cache = MemCache()..stored = snapWith(['cached_crop']);
      final repo = KnowledgeRepository(
        chain: [
          FakeSource(snapWith([]), fail: true),
          CachedSnapshotSource(cache),
          FakeBundled(snapWith(['bundled_crop'], stamp: '2020-01-01T00:00:00+00:00')),
        ],
        includeDrafts: false,
      );
      expect((await repo.load()).crops.map((c) => c.id), ['cached_crop']);
    });

    test('writes network result to cache, but not cache/bundle results', () async {
      final cache = MemCache();
      final net = FakeSource(snapWith(['net_crop']));
      final repo = KnowledgeRepository(
        chain: [
          net,
          FakeSource(snapWith(['b'])),
        ],
        includeDrafts: false,
        cache: cache,
      );
      await repo.load();
      expect(cache.writes, 1);
      expect(cache.stored!.crops.single.id, 'net_crop');

      final cache2 = MemCache()..stored = snapWith(['c']);
      final repo2 = KnowledgeRepository(
        chain: [FakeSource(snapWith([]), fail: true), CachedSnapshotSource(cache2)],
        includeDrafts: false,
        cache: cache2,
      );
      expect((await repo2.load()).crops.single.id, 'c');
      expect(cache2.writes, 0);
    });

    test('cache older than bundle -> bundle wins; newer -> cache wins; tie -> cache', () async {
      Future<String> run(String cacheStamp, String bundleStamp) async {
        final repo = KnowledgeRepository(
          chain: [
            FakeSource(snapWith([]), fail: true),
            CachedSnapshotSource(MemCache()..stored = snapWith(['cached'], stamp: cacheStamp)),
            FakeBundled(snapWith(['bundled'], stamp: bundleStamp)),
          ],
          includeDrafts: false,
        );
        return (await repo.load()).crops.single.id;
      }

      expect(await run('2026-01-01T00:00:00Z', '2026-06-01T00:00:00Z'), 'bundled');
      expect(await run('2026-06-01T00:00:00Z', '2026-01-01T00:00:00Z'), 'cached');
      expect(await run('2026-06-01T00:00:00Z', '2026-06-01T00:00:00Z'), 'cached');
    });

    test('hung network times out and falls through', () async {
      final repo = KnowledgeRepository(
        chain: [
          HangingSource(),
          FakeBundled(snapWith(['bundled'])),
        ],
        includeDrafts: false,
        networkTimeout: const Duration(milliseconds: 50),
      );
      expect((await repo.load()).crops.single.id, 'bundled');
    });

    test('empty network snapshot does not overwrite non-empty cache', () async {
      final cache = MemCache()..stored = snapWith(['cached']);
      final repo = KnowledgeRepository(chain: [FakeSource(snapWith([]))], includeDrafts: false, cache: cache);
      expect((await repo.load()).crops, isEmpty);
      expect(cache.writes, 0);
      expect(cache.stored!.crops.single.id, 'cached');
    });

    test('hides drafts by default', () async {
      final repo = KnowledgeRepository(
        chain: [FakeSource(KnowledgeSnapshot.fromJson(fixtureJson()))],
        includeDrafts: false,
      );
      final s = await repo.load();
      expect(s.crops.map((c) => c.id), ['tomato']);
    });

    test('shows drafts when includeDrafts', () async {
      final repo = KnowledgeRepository(
        chain: [FakeSource(KnowledgeSnapshot.fromJson(fixtureJson()))],
        includeDrafts: true,
      );
      expect((await repo.load()).crops, hasLength(3));
    });

    test('all-draft data yields empty crops by default (no draft leakage)', () async {
      final j = fixtureJson();
      for (final c in j['crops'] as List) {
        (c as Map<String, dynamic>)['status'] = 'draft';
      }
      final repo = KnowledgeRepository(chain: [FakeSource(KnowledgeSnapshot.fromJson(j))], includeDrafts: false);
      expect((await repo.load()).crops, isEmpty);
    });

    test('partial stages: any draft stage drops the whole curve', () async {
      final j = fixtureJson();
      (((j['crops'] as List).first as Map)['stages'] as List).last['status'] = 'draft';
      final repo = KnowledgeRepository(chain: [FakeSource(KnowledgeSnapshot.fromJson(j))], includeDrafts: false);
      expect((await repo.load()).crops.single.stages, isEmpty);
    });

    test('monthly kc: drafts are dropped month by month, published kept', () async {
      final j = fixtureJson();
      final crop = (j['crops'] as List).first as Map<String, dynamic>;
      Map<String, dynamic> month(int m, String status) => {
        'month': m,
        'kc': 0.7,
        'status': status,
        'source_id': crop['source_id'],
        'reviewed_by': status == 'published' ? 'r' : null,
        'reviewed_at': status == 'published' ? '2026-11-04' : null,
      };
      crop['kc_monthly'] = [month(6, 'published'), month(5, 'published'), month(7, 'draft')];
      final hidden = KnowledgeRepository(chain: [FakeSource(KnowledgeSnapshot.fromJson(j))], includeDrafts: false);
      expect((await hidden.load()).crops.single.kcMonthly.map((m) => m.month), [5, 6]);
      final shown = KnowledgeRepository(chain: [FakeSource(KnowledgeSnapshot.fromJson(j))], includeDrafts: true);
      expect((await shown.load()).crops.firstWhere((c) => c.id == crop['id']).kcMonthly.map((m) => m.month), [5, 6, 7]);
    });

    test('throws when every source fails', () async {
      final repo = KnowledgeRepository(chain: [FakeSource(snapWith([]), fail: true)], includeDrafts: false);
      expect(repo.load(), throwsA(isA<Exception>()));
    });
  });

  group('assembleSnapshot', () {
    test('joins requirements and stages by crop and sorts stages by seq', () {
      Map<String, dynamic> m(Map<String, dynamic> x) => {'status': 'published', 'source_id': 'src_a', ...x};
      final s = assembleSnapshot(
        sources: [
          {'id': 'src_a', 'title': 't', 'publisher': 'Test publisher', 'type': 'other'},
        ],
        governorates: [],
        wilayats: [],
        crops: [
          m({
            'id': 'a',
            'name_ar': 'أ',
            'name_en': 'A',
            'categories': ['fruit'],
          }),
          m({
            'id': 'b',
            'name_ar': 'ب',
            'name_en': 'B',
            'categories': ['fruit'],
          }),
        ],
        cropRequirements: [
          m({'crop_id': 'b', 't_min': 5}),
        ],
        cropStages: [
          m({'crop_id': 'a', 'seq': 2, 'stage': 'mid', 'duration_days': 5, 'kc': 1}),
          m({'crop_id': 'a', 'seq': 1, 'stage': 'initial', 'duration_days': 5, 'kc': 0.4}),
          m({'crop_id': 'b', 'seq': 1, 'stage': 'initial', 'duration_days': 5, 'kc': 0.5}),
        ],
        cropKcMonthly: [
          m({'crop_id': 'b', 'month': 2, 'kc': 0.8}),
          m({'crop_id': 'b', 'month': 1, 'kc': 0.75}),
        ],
        now: DateTime.utc(2026, 11, 3),
      );
      final a = s.crops.firstWhere((c) => c.id == 'a');
      final b = s.crops.firstWhere((c) => c.id == 'b');
      expect(a.stages.map((x) => x.seq), [1, 2]);
      expect(a.requirements, isNull);
      expect(b.requirements!.tMin, 5.0);
      expect(b.stages, hasLength(1));
      expect(a.kcMonthly, isEmpty);
      expect(b.kcMonthly.map((x) => x.month), [1, 2]);
      expect(b.kcMonthly.first.kc, 0.75);
      expect(s.generatedAt, DateTime.utc(2026, 11, 3));
    });
  });

  test('research library: only reviewed papers reach a farmer build', () async {
    Map<String, dynamic> paper(String id, String status) => {
      'id': id,
      'title': 'T $id',
      'doi': '10.1/$id',
      'crop_ids': 'a;b',
      'status': status,
      'source_id': 'src_a',
      if (status == 'published') 'reviewed_by': 'Owner',
      if (status == 'published') 'reviewed_at': '2026-12-18T00:00:00Z',
    };
    final s = assembleSnapshot(
      sources: [
        {'id': 'src_a', 'title': 't', 'publisher': 'p', 'type': 'other'},
      ],
      governorates: [],
      wilayats: [],
      crops: [],
      cropRequirements: [],
      cropStages: [],
      researchLibrary: [paper('p1', 'published'), paper('p2', 'draft')],
    );
    expect(s.researchLibrary.first.cropIds, ['a', 'b']);
    expect(s.researchLibrary.first.link, 'https://doi.org/10.1/p1');
    final repo = KnowledgeRepository(chain: [FakeSource(s)], includeDrafts: false);
    expect([for (final r in (await repo.load()).researchLibrary) r.id], ['p1']);
  });

  test('planting windows: sorted, and only published ones survive the filter', () async {
    Map<String, dynamic> m(Map<String, dynamic> x) => {'status': 'published', 'source_id': 'src_a', ...x};
    Map<String, dynamic> win(String region, int sm, int sd, String status) => m({
      'crop_id': 'a',
      'region': region,
      'start_month': sm,
      'start_day': sd,
      'end_month': sm,
      'end_day': 28,
      'status': status,
      if (status == 'published') 'reviewed_by': 'Owner',
      if (status == 'published') 'reviewed_at': '2026-12-18T00:00:00Z',
    });
    final s = assembleSnapshot(
      sources: [
        {'id': 'src_a', 'title': 't', 'publisher': 'p', 'type': 'other'},
      ],
      governorates: [],
      wilayats: [],
      crops: [
        m({
          'id': 'a',
          'name_ar': 'أ',
          'name_en': 'A',
          'categories': ['field'],
          'reviewed_by': 'Owner',
          'reviewed_at': '2026-12-18T00:00:00Z',
        }),
      ],
      cropRequirements: [],
      cropStages: [],
      plantingWindows: [
        win('oman', 11, 15, 'published'),
        win('dhofar', 10, 25, 'published'),
        win('oman', 3, 1, 'draft'),
      ],
    );
    final all = s.crops.single.plantingWindows;
    expect([for (final p in all) '${p.region}/${p.startMonth}'], ['dhofar/10', 'oman/3', 'oman/11']);
    final repo = KnowledgeRepository(chain: [FakeSource(s)], includeDrafts: false);
    final shown = (await repo.load()).crops.single.plantingWindows;
    expect([for (final p in shown) '${p.region}/${p.startMonth}'], ['dhofar/10', 'oman/11']);
  });

  test('server tables assemble into the same snapshot as the bundled file', () {
    final j = jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>;
    final crops = [for (final c in j['crops'] as List) c as Map<String, dynamic>];
    List<Map<String, dynamic>> flatOne(String key) => [
      for (final c in crops)
        if (c[key] != null) {...(c[key] as Map<String, dynamic>), 'crop_id': c['id']},
    ];
    List<Map<String, dynamic>> flatMany(String key) => [
      for (final c in crops)
        for (final r in (c[key] as List? ?? const [])) {...(r as Map<String, dynamic>), 'crop_id': c['id']},
    ];
    List<Map<String, dynamic>> top(String key) => [for (final r in j[key] as List) r as Map<String, dynamic>];
    const nested = {
      'requirements', 'stages', 'kc_monthly', 'water', 'field_trial', 'nutrient_uptake', 'tree_rates', //
      'omani_production', 'pests', 'planting_windows', 'chill',
    };
    // Rows come back from the server in any order.
    final s = assembleSnapshot(
      sources: top('sources').reversed.toList(),
      governorates: top('governorates'),
      wilayats: top('wilayats'),
      crops: [
        for (final c in crops)
          {
            for (final e in c.entries)
              if (!nested.contains(e.key)) e.key: e.value,
          },
      ],
      cropRequirements: flatOne('requirements'),
      cropStages: flatMany('stages').reversed.toList(),
      cropKcMonthly: flatMany('kc_monthly').reversed.toList(),
      cropWater: flatOne('water'),
      cropTrials: flatOne('field_trial'),
      cropUptake: flatOne('nutrient_uptake'),
      treeRates: flatMany('tree_rates').reversed.toList(),
      production: flatMany('omani_production').reversed.toList(),
      cropPests: flatMany('pests').reversed.toList(),
      plantingWindows: flatMany('planting_windows').reversed.toList(),
      cropChill: flatOne('chill'),
      pests: top('pests'),
      bannedPesticides: top('banned_pesticides'),
      fertilizerProducts: top('fertilizer_products'),
      soilTestClasses: top('soil_test_classes'),
      nutrientRecovery: top('nutrient_recovery'),
      researchLibrary: top('research_library').reversed.toList(),
      practices: top('innovative_practices'),
    );
    final bundled = KnowledgeSnapshot.fromJson(j);
    expect(s.crops.length, bundled.crops.length);
    expect(s.pests.keys.toSet(), bundled.pests.keys.toSet());
    expect(s.fertilizerProducts.length, bundled.fertilizerProducts.length);
    expect(s.bannedPesticides.length, bundled.bannedPesticides.length);
    expect({for (final r in s.researchLibrary) r.id: r.link}, {for (final r in bundled.researchLibrary) r.id: r.link});
    expect(bundled.researchLibrary, hasLength(37));
    expect({for (final p in s.practices) p.id: p.kind}, {for (final p in bundled.practices) p.id: p.kind});
    expect(bundled.practices, hasLength(5));
    for (final c in bundled.crops) {
      final x = s.crops.firstWhere((y) => y.id == c.id);
      expect([for (final p in x.pests) p.pestId], [for (final p in c.pests) p.pestId], reason: c.id);
      expect([for (final st in x.stages) st.seq], [for (final st in c.stages) st.seq], reason: c.id);
      expect([for (final m in x.kcMonthly) m.month], [for (final m in c.kcMonthly) m.month], reason: c.id);
      expect(x.water == null, c.water == null, reason: c.id);
      expect(x.nutrientUptake == null, c.nutrientUptake == null, reason: c.id);
      expect(x.treeRates.length, c.treeRates.length, reason: c.id);
      expect(x.chill?.hoursMin, c.chill?.hoursMin, reason: c.id);
      String w(CropPlantingWindow p) => '${p.region}/${p.startMonth}/${p.startDay}';
      expect([for (final p in x.plantingWindows) w(p)], [for (final p in c.plantingWindows) w(p)], reason: c.id);
    }
  });

  group('SnapshotCache', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('prefs cache round-trips', () async {
      SharedPreferences.setMockInitialValues({});
      final cache = PrefsSnapshotCache(await SharedPreferences.getInstance());
      expect(await cache.read(), isNull);
      await cache.write(KnowledgeSnapshot.fromJson(fixtureJson()));
      final back = await cache.read();
      expect(back!.crops, hasLength(3));
      expect(back.crops.first.stages, hasLength(4));
    });

    test('corrupt prefs cache is a miss', () async {
      SharedPreferences.setMockInitialValues({'knowledge_snapshot': '{not json'});
      final cache = PrefsSnapshotCache(await SharedPreferences.getInstance());
      expect(await cache.read(), isNull);
    });

    test('file cache round-trips and corrupt file is a miss', () async {
      final dir = Directory.systemTemp.createTempSync('snap');
      final f = File('${dir.path}/knowledge_snapshot.json');
      final cache = FileSnapshotCache(f);
      expect(await cache.read(), isNull);
      await cache.write(KnowledgeSnapshot.fromJson(fixtureJson()));
      expect((await cache.read())!.crops, hasLength(3));
      f.writeAsStringSync('garbage');
      expect(await cache.read(), isNull);
      dir.deleteSync(recursive: true);
    });
  });
}

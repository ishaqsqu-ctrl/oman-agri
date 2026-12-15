import 'dart:convert';
import 'dart:io';

import 'package:calc_engine/calc_engine.dart' show Confidence, IrrigationMethod, LatLon, UsdaTexture;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/auth.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/farm_location.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/farm_store.dart';
import 'package:oman_agri/features/farm/journey/add_farm_screen.dart';
import 'package:oman_agri/features/farm/journey/farm_map.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/journey/first_irrigation.dart';
import 'package:oman_agri/features/map/map_labels.dart';
import 'package:oman_agri/features/map/map_screen.dart';
import 'package:oman_agri/features/map/suitability.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Crops exactly as the app ships them.
final _crops = [
  for (final c in (jsonDecode(File('assets/seed/knowledge.json').readAsStringSync())['crops'] as List))
    Crop.fromJson(c as Map<String, dynamic>),
];
Crop _crop(String id) => _crops.firstWhere((c) => c.id == id);

// A Batinah-like coast: mild winter, hot summer; loamy, slightly alkaline.
const _tavg = [20.0, 21.0, 24.0, 28.0, 32.0, 34.0, 34.0, 33.0, 31.0, 28.0, 24.0, 21.0];
EnvCell _cell(int col, int row) => EnvCell(
  col: col,
  row: row,
  elev: 20,
  tavg: _tavg,
  tmin: [for (final t in _tavg) t - 5],
  tmax: [for (final t in _tavg) t + 6],
  sand: 50,
  silt: 30,
  clay: 20,
  ph: 7.4,
  ec: 1.0,
);

// Lon 55–59, lat 20–24: covers the journey's starting view of Oman.
final _map = MapData(
  originLon: 55,
  originLat: 24,
  cellDeg: 1,
  cols: 4,
  rows: 4,
  cells: [
    for (var r = 0; r < 4; r++)
      for (var c = 0; c < 4; c++) _cell(c, r),
  ],
  outline: const [],
);

/// Stands in for MapLibre (no WebGL in tests): a 300 × 300 box whose taps
/// become coordinates around the camera, coarse when zoomed out and about a
/// metre per pixel when zoomed in.
Widget _fakeMap({
  required LatLon center,
  required double zoom,
  required LatLon? point,
  required List<LatLon> corners,
  required ValueChanged<LatLon> onTap,
}) {
  final k = zoom < 10 ? 0.002 : 0.00001;
  return GestureDetector(
    key: const ValueKey('fake-map'),
    behavior: HitTestBehavior.opaque,
    onTapUp: (d) =>
        onTap(LatLon(center.lat - (d.localPosition.dy - 150) * k, center.lon + (d.localPosition.dx - 150) * k)),
    child: Container(color: const Color(0xFF9DB8A0), child: Text('${corners.length}')),
  );
}

class _FakeSync implements FarmSync {
  final pushed = <FarmRecord>[];
  final wilayats = <String?>[];
  @override
  Future<String> push(FarmRecord f, {String? wilayatId}) async {
    pushed.add(f);
    wilayats.add(wilayatId);
    return 'remote-1';
  }
}

Future<(SharedPreferences, ProviderContainer)> _pump(
  WidgetTester tester, {
  LatLon? located,
  Account? account,
  FarmSync? sync,
}) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({localePrefKey: 'ar'});
  final sp = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      todayProvider.overrideWithValue(DateTime(2026, 11, 29)),
      mapDataProvider.overrideWith((ref) async => _map),
      placeNamesProvider.overrideWith(
        (ref) async => const [
          PlaceName(kind: 'wilayat', id: 'sohar', nameAr: 'صحار', nameEn: 'Sohar', lat: 21.0, lon: 57.0, rank: 1),
        ],
      ),
      knowledgeProvider.overrideWith(
        (ref) async => KnowledgeSnapshot(generatedAt: DateTime.utc(2026), sources: const {}, crops: _crops),
      ),
      farmMapBuilderProvider.overrideWithValue(_fakeMap),
      locateProvider.overrideWithValue(() async => located),
      accountProvider.overrideWith((ref) => Stream.value(account)),
      if (sync != null) farmSyncProvider.overrideWithValue(sync),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: buildTheme(),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const AddFarmScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (sp, container);
}

void main() {
  var taps = 0;
  Future<void> tap(WidgetTester t, Finder f) async {
    taps++;
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> tapMapAt(WidgetTester t, Offset o) async {
    taps++;
    await t.tapAt(t.getTopLeft(find.byKey(const ValueKey('fake-map'))) + o);
    await t.pumpAndSettle();
  }

  /// The first crop the engine suggests, and its id.
  Future<String> pickFirstSuggestion(WidgetTester t) async {
    final f = find.byWidgetPredicate(
      (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.endsWith('-s'),
    );
    final id = (t.widget(f.first).key! as ValueKey<String>).value
        .replaceFirst('j-crop-', '')
        .replaceFirst(RegExp(r'-s$'), '');
    await tap(t, f.first);
    return id;
  }

  bool nextEnabled(WidgetTester t) => t.widget<FilledButton>(find.byKey(const ValueKey('j-next'))).onPressed != null;

  testWidgets('the whole journey in a dozen taps: place, drawn plot, suggested crop, drip, defaults, save', (
    tester,
  ) async {
    taps = 0;
    final (sp, c) = await _pump(tester);
    expect(find.text('أين مزرعتك؟'), findsOneWidget);
    expect(nextEnabled(tester), isFalse);

    await tapMapAt(tester, const Offset(150, 150)); // Oman's centre, 21 N 57 E
    expect(find.text('قرب صحار'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('j-next')));

    // Step 2: three corners, about 100 m × 100 m.
    expect(find.text('ما مساحة القطعة؟'), findsOneWidget);
    expect(nextEnabled(tester), isFalse);
    await tapMapAt(tester, const Offset(100, 100));
    await tapMapAt(tester, const Offset(200, 100));
    await tapMapAt(tester, const Offset(200, 200));
    expect(find.byKey(const ValueKey('j-area-result')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('j-area-result'))).data,
      matches(RegExp(r'المساحة: [\d,]+ م²')),
    );
    await tap(tester, find.byKey(const ValueKey('j-next')));

    // Step 3: the suggestions list the engine's suitable crops for November.
    expect(find.text('اقترح لي'), findsOneWidget);
    final cropId = await pickFirstSuggestion(tester);
    await tap(tester, find.byKey(const ValueKey('j-next')));

    // Step 4: irrigation.
    expect(nextEnabled(tester), isFalse);
    await tap(tester, find.byKey(const ValueKey('j-irr-drip')));
    await tap(tester, find.byKey(const ValueKey('j-next')));

    // Step 5: soil and water are optional; "I don't know" is the default.
    expect(find.text('لا أعرف'), findsOneWidget);
    expect(nextEnabled(tester), isTrue);
    await tap(tester, find.byKey(const ValueKey('j-next')));

    // Step 6: today's water from the engine, in litres, with how it was computed.
    expect(find.text('مزرعتك جاهزة'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const ValueKey('j-litres'))).data, matches(RegExp(r'^[\d,]+ لتر$')));
    expect(find.text('درجة الثقة: تقديرية'), findsOneWidget);
    expect(find.text('كيف حُسبت؟'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('j-next'))); // save

    expect(taps, lessThanOrEqualTo(12));
    final farms = c.read(farmRecordsProvider);
    expect(farms, hasLength(1));
    final f = farms.single;
    expect(f.name, 'مزرعتي');
    expect(f.boundary, hasLength(3));
    expect(f.areaM2, greaterThan(1000));
    expect(f.cropId, cropId);
    expect(f.irrigation, IrrigationMethod.drip);
    expect(f.soil.level, SoilLevel.map);
    expect(f.remoteId, isNull); // signed out: kept on the phone
    expect(c.read(farmLocationProvider)!.placeId, 'sohar');
    expect(c.read(farmProvider).single.cropId, cropId);
    // Survives a restart.
    expect(FarmRecord.tryParse((jsonDecode(sp.getString(farmRecordsPrefKey)!) as List).single)!.areaM2, f.areaM2);
  });

  testWidgets('typed area, lab soil with a bad sum is held back, signed in: synced to the account', (tester) async {
    final sync = _FakeSync();
    final (_, c) = await _pump(
      tester,
      located: const LatLon(21.5, 57.5),
      account: const Account(id: 'u1', email: null),
      sync: sync,
    );
    await tap(tester, find.byKey(const ValueKey('j-locate')));
    await tap(tester, find.byKey(const ValueKey('j-next')));
    await tap(tester, find.text('اكتب المساحة'));
    await tester.enterText(find.byKey(const ValueKey('j-area')), '2500');
    await tester.pumpAndSettle();
    expect(find.text('المساحة: 2,500 م² (0.60 فدان)'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('j-next')));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('j-search')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byKey(const ValueKey('j-search')), 'طماطم');
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey('j-crop-tomato')));
    await tap(tester, find.byKey(const ValueKey('j-next')));
    await tap(tester, find.byKey(const ValueKey('j-irr-flood')));
    await tap(tester, find.byKey(const ValueKey('j-next')));
    await tap(tester, find.text('تحليل مختبر'));
    // Without particle sizes the texture is picked from the list.
    expect(find.byKey(const ValueKey('j-texture')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('j-lab-sand')), '85');
    await tester.enterText(find.byKey(const ValueKey('j-lab-silt')), '10');
    await tester.enterText(find.byKey(const ValueKey('j-lab-clay')), '20');
    await tester.pumpAndSettle();
    expect(find.text('مجموع الرمل والسلت والطين يجب أن يقارب 100.'), findsOneWidget);
    expect(nextEnabled(tester), isFalse);
    await tester.enterText(find.byKey(const ValueKey('j-lab-clay')), '5');
    await tester.pumpAndSettle();
    // With them, the engine works out the USDA class: loamy sand.
    expect(find.byKey(const ValueKey('j-texture-computed')), findsOneWidget);
    expect(find.text('رملية طميية'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('j-water-ec')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byKey(const ValueKey('j-water-ec')), '3');
    await tester.pumpAndSettle();
    expect(nextEnabled(tester), isTrue);
    await tap(tester, find.byKey(const ValueKey('j-next')));
    // Sandy lab soil: the engine splits each irrigation in two.
    expect(find.text('التربة رملية: قسّم الرية إلى نصفين، صباحاً ومساءً.'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('j-next')));

    final f = c.read(farmRecordsProvider).single;
    expect(f.areaM2, 2500);
    expect(f.boundary, isEmpty);
    expect(f.soil.level, SoilLevel.lab);
    expect(f.soil.texture, UsdaTexture.loamySand);
    expect(f.soil.textureName, 'loamy_sand');
    expect(f.soil.sandy, isTrue);
    expect(f.soil.confidence, Confidence.precise);
    expect(f.waterEc, 3);
    expect(sync.pushed, hasLength(1));
    expect(sync.wilayats.single, isNotNull); // nearest wilayat, for the infestation alerts
    expect(f.remoteId, 'remote-1');
  });

  testWidgets('a point outside Oman is refused; a failed location says so', (tester) async {
    await _pump(tester, located: const LatLon(35, 40));
    await tap(tester, find.byKey(const ValueKey('j-locate')));
    expect(find.text('هذه النقطة خارج عُمان. التطبيق مخصص لمزارع عُمان.'), findsOneWidget);
    expect(nextEnabled(tester), isFalse);
  });

  testWidgets('location off or refused: ask to tap the map instead', (tester) async {
    await _pump(tester);
    await tap(tester, find.byKey(const ValueKey('j-locate')));
    expect(find.text('تعذّر تحديد موقعك. اضغط على الخريطة بدلاً من ذلك.'), findsOneWidget);
  });

  testWidgets('a crossing boundary is explained and blocks the next step', (tester) async {
    await _pump(tester);
    await tapMapAt(tester, const Offset(150, 150));
    await tap(tester, find.byKey(const ValueKey('j-next')));
    for (final o in const [Offset(100, 100), Offset(200, 200), Offset(200, 100), Offset(100, 200)]) {
      await tapMapAt(tester, o);
    }
    expect(find.text('الحدود تتقاطع؛ اضغط الأركان بالترتيب حول القطعة.'), findsOneWidget);
    expect(nextEnabled(tester), isFalse);
    await tap(tester, find.text('تراجع'));
    expect(nextEnabled(tester), isTrue);
  });

  group('records and the first irrigation', () {
    test('a farm round-trips through storage; geography goes out as EWKT', () {
      final f = FarmRecord(
        id: 'a',
        name: 'مزرعة الوادي',
        location: const LatLon(23.0, 57.5),
        boundary: const [LatLon(23, 57.5), LatLon(23, 57.501), LatLon(23.001, 57.501)],
        areaM2: 5000,
        cropId: 'tomato',
        plantedOn: DateTime(2026, 11, 1),
        irrigation: IrrigationMethod.bubbler,
        soil: const SoilInfo(level: SoilLevel.description, hand: HandTexture.clayey, saltCrust: true),
        waterSource: WaterSource.well,
        waterEc: 2.4,
        createdAt: DateTime(2026, 11, 29),
      );
      final back = FarmRecord.tryParse(jsonDecode(jsonEncode(f.toJson())))!;
      expect(back.boundary.last.lat, 23.001);
      expect(back.soil.hand, HandTexture.clayey);
      expect(back.soil.textureName, 'clay');
      expect(back.soil.confidence, Confidence.medium);
      expect(back.plantedOn, DateTime(2026, 11, 1));
      expect(pointWkt(f.location), 'SRID=4326;POINT(57.5 23.0)');
      expect(polygonWkt(f.boundary), 'SRID=4326;POLYGON((57.5 23.0,57.501 23.0,57.501 23.001,57.5 23.0))');
      expect(FarmRecord.tryParse({'id': 'x'}), isNull);
    });

    test('first irrigation: gross mm × area in litres, every interval; no Kc, no number', () {
      final farm = FarmRecord(
        id: 'a',
        name: 'x',
        location: const LatLon(24.3, 56.7),
        areaM2: 1000,
        cropId: 'tomato',
        plantedOn: DateTime(2026, 11, 29),
        irrigation: IrrigationMethod.drip,
        createdAt: DateTime(2026, 11, 29),
      );
      final r = firstIrrigation(farm: farm, crop: _crop('tomato'), cell: _cell(0, 0), today: DateTime(2026, 11, 29))!;
      expect(r.litresPerDay, closeTo(r.result.grossMm * 1000, 1e-6));
      expect(r.litresPerIrrigation, closeTo(r.litresPerDay * r.result.intervalDays, 1e-6));
      expect(r.result.confidence, Confidence.estimate);
      expect(r.result.steps.map((s) => s.id), contains('etc'));
      const bare = Crop(
        id: 'x',
        nameAr: 'س',
        nameEn: 'X',
        meta: KnowledgeMeta(status: KnowledgeStatus.draft, sourceId: 's'),
      );
      expect(firstIrrigation(farm: farm, crop: bare, cell: _cell(0, 0), today: DateTime(2026, 11, 29)), isNull);
    });

    test('the map style: satellite with a key, free streets without', () {
      expect(basemapStyle(key: 'k1'), 'https://api.maptiler.com/maps/hybrid/style.json?key=k1');
      expect(basemapStyle(key: ''), 'https://tiles.openfreemap.org/styles/liberty');
    });
  });
}

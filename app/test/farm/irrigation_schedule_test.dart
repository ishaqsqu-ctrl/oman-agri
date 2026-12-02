import 'dart:convert';
import 'dart:io';

import 'package:calc_engine/calc_engine.dart' show IrrigationMethod, LatLon;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/crop_detail_screen.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/journey/farms_section.dart';
import 'package:oman_agri/features/farm/journey/first_irrigation.dart';
import 'package:oman_agri/features/farm/journey/irrigation_schedule.dart';
import 'package:oman_agri/features/map/map_screen.dart';
import 'package:oman_agri/features/map/suitability.dart';
import 'package:oman_agri/features/weather/weather.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _crops = [
  for (final c in (jsonDecode(File('assets/seed/knowledge.json').readAsStringSync())['crops'] as List))
    Crop.fromJson(c as Map<String, dynamic>)
];
Crop _crop(String id) => _crops.firstWhere((c) => c.id == id);

// The real Sohar forecast, 2–8 Dec 2026.
final _weather = OpenMeteoSource.parse(
    jsonDecode(File('test/fixtures/open_meteo_sohar.json').readAsStringSync()),
    fetchedAt: DateTime(2026, 12, 2, 8));

const _tavg = [20.0, 21.0, 24.0, 28.0, 32.0, 34.0, 34.0, 33.0, 31.0, 28.0, 24.0, 21.0];
EnvCell _cell(int col, int row) => EnvCell(
    col: col, row: row, elev: 16, tavg: _tavg, tmin: [for (final t in _tavg) t - 5], tmax: [for (final t in _tavg) t + 6]);
final _map = MapData(
    originLon: 56, originLat: 25, cellDeg: 1, cols: 2, rows: 2,
    cells: [for (var r = 0; r < 2; r++) for (var c = 0; c < 2; c++) _cell(c, r)], outline: const []);

FarmRecord _farm({IrrigationMethod m = IrrigationMethod.drip, double? flow}) => FarmRecord(
      id: 'f1',
      name: 'مزرعة صحار',
      location: const LatLon(24.35, 56.7),
      areaM2: 1000,
      cropId: 'tomato',
      plantedOn: DateTime(2026, 12, 2),
      irrigation: m,
      systemFlowLph: flow,
      createdAt: DateTime(2026, 12, 2),
    );

class _Src implements WeatherSource {
  @override
  WeatherOrigin get origin => WeatherOrigin.openMeteo;
  @override
  Future<WeatherReport> forecast({required double lat, required double lon}) async => _weather;
}

Future<(SharedPreferences, ProviderContainer)> _pump(WidgetTester t, Widget home, {FarmRecord? farm}) async {
  t.view.physicalSize = const Size(420, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    localePrefKey: 'ar',
    if (farm != null) farmRecordsPrefKey: jsonEncode([farm.toJson()]),
  });
  final sp = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(sp),
    todayProvider.overrideWithValue(DateTime(2026, 12, 2)),
    mapDataProvider.overrideWith((ref) async => _map),
    knowledgeProvider.overrideWith((ref) async => KnowledgeSnapshot(generatedAt: DateTime.utc(2026), sources: const {}, crops: _crops)),
    weatherSourcesProvider.overrideWithValue([_Src()]),
  ]);
  addTearDown(c.dispose);
  await t.pumpWidget(UncontrolledProviderScope(
    container: c,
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
      home: home,
    ),
  ));
  await t.pumpAndSettle();
  return (sp, c);
}

void main() {
  group('the season plan', () {
    test('drip tomato from planting: daily, forecast days by Penman-Monteith, then monthly normals', () {
      final plan = farmPlan(farm: _farm(), crop: _crop('tomato'), cell: _cell(0, 0), today: DateTime(2026, 12, 2), weather: _weather);
      final season = _crop('tomato').stages.fold<int>(0, (a, s) => a + s.durationDays);
      expect(plan, hasLength(season)); // one irrigation a day to harvest
      expect(plan.first.date, DateTime(2026, 12, 2));
      // Forecast days carry the Penman-Monteith step, later days Hargreaves.
      expect(plan.first.steps.firstWhere((s) => s.id == 'et0').formula, contains('900/(T+273)'));
      expect(plan[10].steps.firstWhere((s) => s.id == 'et0').formula, contains('0.0023'));
      for (final p in plan) {
        expect(p.litres, closeTo(p.steps.firstWhere((s) => s.id == 'gross').value * 1000, 1e-6));
        expect(p.minutes, isNull); // flow not given
      }
    });

    test('with the system flow, minutes follow litres / flow', () {
      final plan = farmPlan(farm: _farm(flow: 2000), crop: _crop('tomato'), cell: _cell(0, 0), today: DateTime(2026, 12, 2), weather: _weather);
      expect(plan.first.minutes, closeTo(plan.first.litres / 2000 * 60, 1e-9));
    });

    test('basins: irrigations spaced by the soil\'s readily available water, each carrying those days', () {
      final f = FarmRecord.tryParse({
        ..._farm(m: IrrigationMethod.flood).toJson(),
        'soil': {'level': 'description', 'hand': 'loamy'},
      })!;
      final plan = farmPlan(farm: f, crop: _crop('tomato'), cell: _cell(0, 0), today: DateTime(2026, 12, 2), weather: _weather);
      expect(plan.first.coversDays, greaterThan(1));
      expect(plan[1].date.difference(plan[0].date).inDays, plan[0].coversDays);
    });
  });

  testWidgets('farm card: today\'s litres and "Done", remembered on the phone', (t) async {
    final (sp, c) = await _pump(t, const Scaffold(body: SingleChildScrollView(child: FarmsSection())), farm: _farm());
    final task = t.widget<Text>(find.byKey(const ValueKey('task-f1'))).data!;
    expect(task, matches(RegExp(r'^اسقِ اليوم [\d,]+ لتر$')));
    expect(find.text('أدخل تدفق نظام الري لمعرفة الدقائق'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('done-f1')));
    await t.pumpAndSettle();
    expect(find.text('سُجّل: تم الري اليوم'), findsOneWidget);
    expect(jsonDecode(sp.getString(irrigationDonePrefKey)!), {'f1': ['2026-12-02']});
    await t.tap(find.byKey(const ValueKey('undo-f1')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('done-f1')), findsOneWidget);
  });

  testWidgets('schedule page: dates in both calendars, flow gives minutes, how it was computed', (t) async {
    final (_, c) = await _pump(t, const IrrigationScheduleScreen(farmId: 'f1'), farm: _farm());
    expect(find.byKey(const ValueKey('s-2026-12-02')), findsOneWidget);
    expect(find.textContaining('1448'), findsWidgets); // Hijri year
    expect(find.text('كيف حُسبت؟'), findsWidgets);
    expect(find.textContaining('شغّل المضخة'), findsNothing);
    await t.tap(find.byKey(const ValueKey('s-flow')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('s-flow-field')), '2000');
    await t.tap(find.byKey(const ValueKey('s-flow-save')));
    await t.pumpAndSettle();
    expect(c.read(farmRecordsProvider).single.systemFlowLph, 2000);
    expect(find.textContaining('شغّل المضخة'), findsWidgets);
  });

  testWidgets('crop page: no Kc until «كيف حُسبت؟» is opened (rule 5)', (t) async {
    await _pump(t, const CropDetailScreen(cropId: 'tomato'));
    expect(find.textContaining('Kc'), findsNothing);
    await t.scrollUntilVisible(find.byKey(const ValueKey('crop-how')), 200, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byKey(const ValueKey('crop-how')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('crop-how')));
    await t.pumpAndSettle();
    expect(find.textContaining('Kc'), findsWidgets);
  });
}

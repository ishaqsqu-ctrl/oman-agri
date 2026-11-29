import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/crops_list_screen.dart';
import 'package:oman_agri/features/farm/farm_location.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/map/map_labels.dart';
import 'package:oman_agri/features/map/map_screen.dart';
import 'package:oman_agri/features/map/suitability.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _m = KnowledgeMeta(status: KnowledgeStatus.published, sourceId: 's', reviewedBy: 'r', reviewedAt: '2026-11-04');

EnvCell _cell(int col, double t) => EnvCell(
    col: col, row: 0, elev: 50, tavg: List.filled(12, t), tmin: List.filled(12, t - 6), tmax: List.filled(12, t + 6));

// Two cells: a mild one (Nizwa) and a hot one (Haima).
final _map = MapData(
    originLon: 56, originLat: 24, cellDeg: 1, cols: 2, rows: 1, cells: [_cell(0, 22), _cell(1, 34)], outline: const []);

const _tomato = Crop(
  id: 'tomato',
  nameAr: 'طماطم',
  nameEn: 'Tomato',
  categories: [CropCategory.vegetable],
  requirements: CropRequirements(tMin: 7, tOptLow: 20, tOptHigh: 27, tMax: 35, seasonDaysMin: 30, meta: _m),
  meta: _m,
);

Future<SharedPreferences> _pump(WidgetTester tester, Widget home, {Map<String, Object> prefs = const {}}) async {
  tester.view.physicalSize = const Size(420, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({localePrefKey: 'ar', ...prefs});
  final sp = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      todayProvider.overrideWithValue(DateTime(2026, 11, 29)),
      mapDataProvider.overrideWith((ref) async => _map),
      placeNamesProvider.overrideWith((ref) async => const [
            PlaceName(kind: 'wilayat', id: 'nizwa', nameAr: 'نزوى', nameEn: 'Nizwa', lat: 23.5, lon: 56.5, rank: 1),
            PlaceName(kind: 'wilayat', id: 'hayma', nameAr: 'هيماء', nameEn: 'Hayma', lat: 23.5, lon: 57.5, rank: 1),
          ]),
      knowledgeProvider.overrideWith(
          (ref) async => KnowledgeSnapshot(generatedAt: DateTime.utc(2026), sources: const {}, crops: const [_tomato])),
    ],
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
      home: Scaffold(body: home),
    ),
  ));
  await tester.pumpAndSettle();
  return sp;
}

void main() {
  testWidgets('home asks for the wilayat, then suggests what to plant there now', (tester) async {
    final sp = await _pump(tester, const CropsListScreen());
    expect(find.byKey(const ValueKey('farm-location-prompt')), findsOneWidget);
    expect(find.byKey(const ValueKey('plant-now')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('farm-location-pick')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('wilayat-search')), 'نزو');
    await tester.pumpAndSettle();
    expect(find.text('هيماء'), findsNothing);
    await tester.tap(find.text('نزوى'));
    await tester.pumpAndSettle();
    expect(find.text('مزرعتك في نزوى'), findsOneWidget);
    expect(find.text('يناسب الزراعة في نوفمبر في منطقتك'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('plant-now')), matching: find.text('طماطم')), findsOneWidget);
    expect(sp.getString(farmLocationPrefKey), contains('nizwa'));
  });

  testWidgets('a hot location suggests nothing it cannot back', (tester) async {
    await _pump(tester, const CropsListScreen(),
        prefs: {farmLocationPrefKey: '{"lat":23.5,"lon":57.5,"place":"hayma"}'});
    expect(find.text('مزرعتك في هيماء'), findsOneWidget);
    expect(find.text('لا محاصيل موثّقة تناسب حرارة منطقتك للزراعة في هذا الشهر.'), findsOneWidget);
  });

  test('a saved location survives junk', () {
    expect(FarmLocation.tryParse({'lat': 23.5, 'lon': 56.5})?.lat, 23.5);
    expect(FarmLocation.tryParse({'lat': 'x'}), isNull);
    expect(FarmLocation.tryParse(null), isNull);
  });
}

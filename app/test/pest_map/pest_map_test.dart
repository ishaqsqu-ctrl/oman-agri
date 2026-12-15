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
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/map/map_data.dart';
import 'package:oman_agri/features/map/map_labels.dart';
import 'package:oman_agri/features/pest_map/pest_map.dart';
import 'package:oman_agri/features/pest_map/pest_map_screen.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _snap = KnowledgeSnapshot.fromJson(
  jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>,
);

// A farm next to Nizwa's centre.
final _farm = FarmRecord(
  id: 'f1',
  name: 'نخيل نزوى',
  location: const LatLon(22.94, 57.53),
  areaM2: 4200,
  cropId: 'date_palm',
  irrigation: IrrigationMethod.flood,
  createdAt: DateTime(2026, 12, 1),
);

PestCount _c(String w, String p, int n, {String ar = 'الدوباس'}) =>
    PestCount(wilayatId: w, pestId: p, nameAr: ar, nameEn: p, cases: n, lastSeen: DateTime(2026, 12, 10));

class _FakeRepo implements PestMapRepository {
  _FakeRepo(this.rows, {this.fail = false});
  final Map<int, List<PestCount>> rows;
  bool fail;
  final asked = <int>[];
  var marked = 0;

  @override
  Future<List<PestCount>> fetch(int days) async {
    asked.add(days);
    if (fail) throw Exception('offline');
    return rows[days] ?? const [];
  }

  @override
  Future<int> unreadAlerts() async => 1;

  @override
  Future<void> markAlertsRead() async => marked++;
}

Future<ProviderContainer> _pump(
  WidgetTester t,
  Widget home,
  _FakeRepo repo, {
  Map<String, Object> prefs = const {},
}) async {
  t.view.physicalSize = const Size(420, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    localePrefKey: 'ar',
    farmRecordsPrefKey: jsonEncode([_farm.toJson()]),
    ...prefs,
  });
  final sp = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      knowledgeProvider.overrideWith((ref) async => _snap),
      pestMapRepositoryProvider.overrideWithValue(repo),
      placeNamesProvider.overrideWith(
        (ref) async => const [
          PlaceName(kind: 'wilayat', id: 'nizwa', nameAr: 'نزوى', nameEn: 'Nizwa', lat: 22.9333, lon: 57.5333, rank: 1),
          PlaceName(
            kind: 'wilayat',
            id: 'bahla',
            nameAr: 'بهلاء',
            nameEn: 'Bahla',
            lat: 22.9789,
            lon: 57.3047,
            rank: 2,
          ),
          PlaceName(kind: 'wilayat', id: 'sohar', nameAr: 'صحار', nameEn: 'Sohar', lat: 24.3474, lon: 56.7094, rank: 1),
        ],
      ),
      mapDataProvider.overrideWith(
        (ref) async => MapData(
          originLon: 52,
          originLat: 27,
          cellDeg: 1,
          cols: 1,
          rows: 1,
          cells: const [],
          outline: const [
            [Offset(52, 17), Offset(60, 17), Offset(60, 26.5), Offset(52, 26.5)],
          ],
        ),
      ),
    ],
  );
  addTearDown(c.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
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
    ),
  );
  await t.pumpAndSettle();
  return c;
}

void main() {
  test('wilayats are ordered by confirmed cases, and rows survive the offline copy', () {
    final d = PestMapData([
      _c('bahla', 'dubas_bug', 1),
      _c('nizwa', 'dubas_bug', 2),
      _c('nizwa', 'spider_mite', 3),
    ], fetchedAt: DateTime(2026, 12, 15));
    expect([for (final g in d.byWilayat()) g.$1], ['nizwa', 'bahla']);
    expect(d.byWilayat().first.$2.first.pestId, 'spider_mite');
    final back = PestCount.tryParse(jsonDecode(jsonEncode(_c('nizwa', 'dubas_bug', 2).toJson())))!;
    expect((back.wilayatId, back.cases, back.lastSeen), ('nizwa', 2, DateTime(2026, 12, 10)));
  });

  testWidgets('the map puts the farmer\'s wilayat first, lists every wilayat and answers the alerts', (t) async {
    final repo = _FakeRepo({
      30: [_c('nizwa', 'dubas_bug', 2), _c('sohar', 'spider_mite', 4, ar: 'العنكبوت الأحمر')],
      7: const [],
    });
    await _pump(t, const PestMapScreen(), repo);
    expect(repo.marked, 1);
    final mine = find.byKey(const ValueKey('pm-mine'));
    expect(find.descendant(of: mine, matching: find.text('نزوى')), findsOneWidget);
    expect(find.descendant(of: mine, matching: find.text('الدوباس')), findsOneWidget);
    expect(find.byKey(const ValueKey('pm-w-sohar')), findsOneWidget);
    expect(find.byKey(const ValueKey('pm-w-nizwa')), findsOneWidget);
    expect(find.byKey(const ValueKey('pm-map')), findsOneWidget);
    // Sohar has more cases: listed before Nizwa.
    expect(
      t.getTopLeft(find.byKey(const ValueKey('pm-w-sohar'))).dy,
      lessThan(t.getTopLeft(find.byKey(const ValueKey('pm-w-nizwa'))).dy),
    );

    await t.tap(find.text('أسبوع'));
    await t.pumpAndSettle();
    expect(repo.asked, contains(7));
    expect(find.byKey(const ValueKey('pm-mine-none')), findsOneWidget);
    expect(find.byKey(const ValueKey('pm-empty')), findsOneWidget);
  });

  testWidgets('offline, the last copy kept on the phone is shown with its date', (t) async {
    final repo = _FakeRepo(const {}, fail: true);
    final cached = jsonEncode({
      'at': '2026-12-12T08:00:00.000',
      'rows': [_c('nizwa', 'dubas_bug', 2).toJson()],
    });
    await _pump(t, const PestMapScreen(), repo, prefs: {pestMapPrefKey(30): cached});
    expect(find.byKey(const ValueKey('pm-offline')), findsOneWidget);
    expect(find.byKey(const ValueKey('pm-w-nizwa')), findsOneWidget);
  });

  testWidgets('the farm tab warns when a pest was confirmed in the farm\'s wilayat this week', (t) async {
    final repo = _FakeRepo({
      7: [_c('nizwa', 'dubas_bug', 1), _c('sohar', 'spider_mite', 4, ar: 'العنكبوت الأحمر')],
    });
    await _pump(t, const Scaffold(body: PestNearbyBanner()), repo);
    expect(find.text('ظهور الدوباس في ولايتك هذا الأسبوع'), findsOneWidget);
    expect(find.textContaining('العنكبوت'), findsNothing); // another wilayat
  });

  testWidgets('no banner when nothing was confirmed nearby', (t) async {
    await _pump(
      t,
      const Scaffold(body: PestNearbyBanner()),
      _FakeRepo({
        7: [_c('sohar', 'spider_mite', 4)],
      }),
    );
    expect(find.byKey(const ValueKey('pm-banner')), findsNothing);
  });
}

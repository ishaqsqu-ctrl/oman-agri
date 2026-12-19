import 'dart:convert';
import 'dart:io';

import 'package:calc_engine/calc_engine.dart' show FertMethod, IrrigationMethod, LatLon;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/fertilizer/fertilizer_plan.dart';
import 'package:oman_agri/features/farm/fertilizer/fertilizer_screen.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/map/map_screen.dart';
import 'package:oman_agri/features/map/suitability.dart';
import 'package:oman_agri/features/notifications/reminders.dart';
import 'package:oman_agri/features/weather/weather.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/features/farm/fertilizer/fertilizer_shops.dart';
import 'package:oman_agri/features/store/store_repository.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _snap = KnowledgeSnapshot.fromJson(
    jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>);
Crop _crop(String id) => _snap.crops.firstWhere((c) => c.id == id);

FarmRecord _farm({String crop = 'tomato', IrrigationMethod m = IrrigationMethod.drip, int? trees, int? age, double? yieldT}) =>
    FarmRecord(
      id: 'f1',
      name: 'مزرعة الوادي',
      location: const LatLon(24.35, 56.7),
      areaM2: 10000,
      cropId: crop,
      plantedOn: DateTime(2026, 12, 1),
      irrigation: m,
      trees: trees,
      treeAgeYears: age,
      targetYieldTPerHa: yieldT,
      createdAt: DateTime(2026, 12, 1),
    );

Shop _shop(String id, String name, {String w = 'seeb'}) =>
    Shop(id: id, ownerId: 'o', name: name, wilayatId: w, phone: '99999999', whatsapp: '99999999', status: ShopStatus.approved);
ShopProduct _p(String shop, String generic, double price, double pack) =>
    ShopProduct(id: '$shop-$generic', shopId: shop, name: 'Brand $generic', category: ProductCategory.fertilizer, priceOmr: price, genericId: generic, packKg: pack);

class _Store implements StoreRepository {
  _Store(this.offers);
  final List<FertOffer> offers;
  @override
  Future<List<FertOffer>> fertilizerOffers(Set<String> ids) async => [for (final o in offers) if (ids.contains(o.product.genericId)) o];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  test('cheapest whole-pack offer per fertilizer; a product without a priced offer stays unpriced', () {
    final season = farmFertilizerPlan(
            farm: _farm(m: IrrigationMethod.flood, yieldT: 40), crop: _crop('tomato'), products: _snap.fertilizerProducts, today: DateTime(2026, 12, 1))
        .plan!
        .seasonProducts;
    final a = _shop('a', 'محل الوادي'), b = _shop('b', 'مشتل السيح');
    final lines = bestOffers(season, [
      FertOffer(a, _p('a', 'urea', 9.5, 50)),
      FertOffer(b, _p('b', 'urea', 4.5, 25)),
      FertOffer(a, _p('a', 'dap', 14, 50)),
    ]);
    final urea = lines.firstWhere((x) => x.need.product.id == 'urea');
    final kg = urea.need.kg;
    final atA = (kg / 50).ceil() * 9.5, atB = (kg / 25).ceil() * 4.5;
    expect(urea.cost, closeTo(atA < atB ? atA : atB, 1e-9));
    expect(lines.firstWhere((x) => x.need.product.id == 'sop').offer, isNull);
  });

  test('payment never changes the recommendation: a sponsored pricier shop is not chosen (SPEC §17)', () {
    final season = farmFertilizerPlan(
            farm: _farm(m: IrrigationMethod.flood, yieldT: 40), crop: _crop('tomato'), products: _snap.fertilizerProducts, today: DateTime(2026, 12, 1))
        .plan!
        .seasonProducts;
    final cheap = _shop('a', 'محل الوادي');
    final plain = _shop('b', 'مشتل السيح');
    final paid = Shop(
        id: 'b', ownerId: 'o-b', name: 'مشتل السيح', wilayatId: plain.wilayatId, phone: plain.phone,
        status: ShopStatus.approved, sponsoredUntil: DateTime(2027, 12, 31));
    List<BuyLine> pick(Shop b) => bestOffers(season, [
          FertOffer(b, _p('b', 'urea', 20, 50)),
          FertOffer(cheap, _p('a', 'urea', 5, 50)),
        ]);
    final before = pick(plain), after = pick(paid);
    expect(after.map((l) => l.need.product.id), before.map((l) => l.need.product.id));
    expect(after.map((l) => l.need.kg), before.map((l) => l.need.kg));
    expect(after.map((l) => l.offer?.shop.id), before.map((l) => l.offer?.shop.id));
    expect(after.map((l) => l.cost), before.map((l) => l.cost));
    expect(after.firstWhere((l) => l.need.product.id == 'urea').offer!.shop.id, 'a');
  });

  group('the plan', () {
    test('drip tomato: weekly soluble doses, Omani average yield, an estimate without tests', () {
      final r = farmFertilizerPlan(farm: _farm(), crop: _crop('tomato'), products: _snap.fertilizerProducts, today: DateTime(2026, 12, 1));
      final p = r.plan!;
      expect(p.method, FertMethod.fertigation);
      expect(p.yieldIsOmaniAverage, isTrue);
      expect(p.targetYieldTPerHa, closeTo(79.05, 0.05)); // NCSI 2023-2025
      expect(p.doses.length, greaterThan(10));
      expect(p.doses.first.date, DateTime(2026, 12, 1));
      expect(p.seasonProducts.map((i) => i.product.id).toSet(), {'map', 'potassium_nitrate', 'urea'});
      expect(p.need.need.n, closeTo(2.8 * 79.05 / 0.6 * 0.7, 1));
    });

    test('flood: granular DAP, SOP and urea; P all at planting', () {
      final p = farmFertilizerPlan(
              farm: _farm(m: IrrigationMethod.flood, yieldT: 40), crop: _crop('tomato'), products: _snap.fertilizerProducts, today: DateTime(2026, 12, 1))
          .plan!;
      expect(p.method, FertMethod.broadcast);
      expect(p.yieldIsOmaniAverage, isFalse);
      expect(p.doses.first.products.map((i) => i.product.id), contains('dap'));
      expect(p.doses.skip(1).every((d) => d.products.every((i) => i.product.id == 'urea')), isTrue);
    });

    test('date palm by trees: February and July broadcast; asks for trees first', () {
      expect(farmFertilizerPlan(farm: _farm(crop: 'date_palm', m: IrrigationMethod.flood), crop: _crop('date_palm'),
                  products: _snap.fertilizerProducts, today: DateTime(2026, 12, 1))
              .reason,
          NoPlanReason.needsTrees);
      final p = farmFertilizerPlan(
              farm: _farm(crop: 'date_palm', m: IrrigationMethod.flood, trees: 100, age: 8),
              crop: _crop('date_palm'),
              products: _snap.fertilizerProducts,
              today: DateTime(2026, 12, 1))
          .plan!;
      expect(p.byTrees, isTrue);
      expect(p.doses.map((d) => d.date), [DateTime(2027, 2, 15), DateTime(2027, 7, 15)]);
      expect(p.need.need.n, closeTo(0.525 * 100 / 0.6, 1e-6));
    });

    test('a crop without sourced data gets no numbers', () {
      expect(farmFertilizerPlan(farm: _farm(crop: 'garlic'), crop: _crop('garlic'), products: _snap.fertilizerProducts, today: DateTime(2026, 12, 1)).reason,
          NoPlanReason.noUptakeData);
    });

    test('a soil test of rich P and K cuts those products', () {
      final rich = FarmRecord.tryParse({
        ..._farm(m: IrrigationMethod.flood, yieldT: 40).toJson(),
        'soil': {'level': 'lab', 'p': 30, 'k': 400, 'ph': 8.1},
      })!;
      final p = farmFertilizerPlan(farm: rich, crop: _crop('tomato'), products: _snap.fertilizerProducts, today: DateTime(2026, 12, 1)).plan!;
      expect(p.need.need.p2o5, 0);
      expect(p.need.need.k2o, 0);
      expect(p.calcareousHint, isTrue);
    });
  });

  test('reminders: 3 days before to buy, on the day to apply, none in the past', () {
    final r = buildFertReminders(
      doses: {
        _farm(): [(date: DateTime(2026, 12, 5), what: 'يوريا 12 كغم'), (date: DateTime(2026, 12, 2), what: 'داب 8 كغم')],
      },
      prefs: const ReminderPrefs(),
      now: DateTime(2026, 12, 1, 7),
      title: 'التسميد',
      buy: (d, w) => 'اشترِ لدفعة $d: $w',
      apply: (w) => 'سمّد اليوم: $w',
      dateText: (d) => '${d.day}/${d.month}',
    );
    expect(r.map((x) => (x.at, x.body)), [
      (DateTime(2026, 12, 2, 6), 'اشترِ لدفعة 5/12: يوريا 12 كغم'),
      (DateTime(2026, 12, 5, 6), 'سمّد اليوم: يوريا 12 كغم'),
      (DateTime(2026, 12, 2, 6), 'سمّد اليوم: داب 8 كغم'),
    ]);
    expect(r.first.title, 'التسميد · مزرعة الوادي');
  });

  testWidgets('screen: season products, how it was computed, "Fertilized", soil test entry', (t) async {
    t.view.physicalSize = const Size(420, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      localePrefKey: 'ar',
      farmRecordsPrefKey: jsonEncode([_farm(m: IrrigationMethod.flood, yieldT: 40).toJson()]),
    });
    final sp = await SharedPreferences.getInstance();
    const tavg = [20.0, 21.0, 24.0, 28.0, 32.0, 34.0, 34.0, 33.0, 31.0, 28.0, 24.0, 21.0];
    final cell = EnvCell(col: 0, row: 0, elev: 16, tavg: tavg, tmin: [for (final x in tavg) x - 5], tmax: [for (final x in tavg) x + 6]);
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      todayProvider.overrideWithValue(DateTime(2026, 12, 1)),
      knowledgeProvider.overrideWith((ref) async => _snap),
      mapDataProvider.overrideWith((ref) async => MapData(originLon: 56, originLat: 25, cellDeg: 1, cols: 1, rows: 1, cells: [cell], outline: const [])),
      weatherSourcesProvider.overrideWithValue(const []),
      hasBackendProvider.overrideWithValue(true),
      storeRepositoryProvider.overrideWithValue(_Store([FertOffer(_shop('a', 'محل الوادي'), _p('a', 'urea', 9.5, 50))])),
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
        home: const FertilizerScheduleScreen(farmId: 'f1'),
      ),
    ));
    await t.pumpAndSettle();
    expect(find.text('نثر السماد على التربة'), findsOneWidget);
    expect(find.text('إنتاجك المتوقع: 40 طن/هكتار'), findsOneWidget);
    final season = t.widget<Text>(find.byKey(const ValueKey('f-season'))).data!;
    expect(season, contains('يوريا'));
    expect(season, contains('سلفات البوتاسيوم'));
    expect(find.text('درجة الثقة: تقديرية'), findsOneWidget);
    // Where to buy: the shop's urea in whole packs, a season cost, a WhatsApp order.
    expect(find.textContaining('محل الوادي:'), findsOneWidget);
    expect(find.byKey(const ValueKey('f-cost')), findsOneWidget);
    expect(find.text('(بعض الأسمدة بلا سعر في المتجر)'), findsOneWidget);
    expect(find.byKey(const ValueKey('f-order-a')), findsOneWidget);

    await t.ensureVisible(find.byKey(const ValueKey('f-done-2026-12-01')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('f-done-2026-12-01')));
    await t.pumpAndSettle();
    expect(jsonDecode(sp.getString(fertDonePrefKey)!), {'f1': ['2026-12-01']});

    // Rich soil test: P and K drop out of the season.
    await t.drag(find.byType(ListView), const Offset(0, 4000));
    await t.pumpAndSettle();
    await t.tap(find.text('أدخل التحاليل'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('f-field-0')), '30');
    await t.enterText(find.byKey(const ValueKey('f-field-1')), '400');
    await t.tap(find.byKey(const ValueKey('f-save')));
    await t.pumpAndSettle();
    expect(c.read(farmRecordsProvider).single.soil.pMgKg, 30);
    expect(t.widget<Text>(find.byKey(const ValueKey('f-season'))).data!, isNot(contains('سلفات البوتاسيوم')));
  });
}

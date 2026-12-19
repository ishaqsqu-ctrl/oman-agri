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
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/spray/spray_record.dart';
import 'package:oman_agri/features/farm/spray/spray_screen.dart';
import 'package:oman_agri/features/notifications/reminders.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/features/map/map_labels.dart' show placeNamesProvider;
import 'package:oman_agri/features/store/store_repository.dart';
import 'package:oman_agri/features/weather/weather.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _snap = KnowledgeSnapshot.fromJson(
    jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>);

final _palms = FarmRecord(
  id: 'f1',
  name: 'نخيل الوادي',
  location: const LatLon(23.0, 57.5),
  areaM2: 5000,
  cropId: 'date_palm',
  irrigation: IrrigationMethod.flood,
  trees: 50,
  treeAgeYears: 10,
  createdAt: DateTime(2026, 12, 1),
);

SprayRecord _rec({String group = '4A', DateTime? done}) => SprayRecord(
      id: 's1',
      farmId: 'f1',
      pest: 'الدوباس',
      productName: 'Brand X',
      label: LabelInfo(activeIngredient: 'Imidacloprid', dose: 0.5, perHectare: false, phiDays: 21, reiHours: 12, moaGroup: group, packSize: 100, packUnit: 'ml'),
      tankLitres: 16,
      litresPerTree: 10,
      plannedOn: DateTime(2026, 12, 20),
      plannedHarvest: DateTime(2027, 1, 5),
      doneAt: done,
    );

class _NoWeather implements WeatherSource {
  @override
  WeatherOrigin get origin => WeatherOrigin.openMeteo;
  @override
  Future<WeatherReport> forecast({required double lat, required double lon}) async => throw const WeatherUnavailable('off');
}

void main() {
  test('a spray survives storage and the engine counts tanks and bottles from the label', () {
    final back = SprayRecord.tryParse(jsonDecode(jsonEncode(_rec().toJson())))!;
    expect(back.label.phiDays, 21);
    final r = computeSpray(back, areaM2: _palms.areaM2, trees: _palms.trees);
    expect(r.sprayLitres, 500); // 10 L × 50 palms
    expect(r.productAmount, 250); // 0.5 ml/L
    expect(r.tanks, 32);
    expect(r.packs, 3);
  });

  test('reminder on the day of a planned spray; none once done', () {
    final r = buildSprayReminders(
      sprays: [_rec(), _rec(done: DateTime(2026, 12, 20))],
      farmNames: {'f1': 'نخيل الوادي'},
      prefs: const ReminderPrefs(),
      now: DateTime(2026, 12, 12, 7),
      title: 'الرش',
      text: (f, p, pest) => 'رش اليوم في $f: $p لـ $pest',
    );
    expect(r.single.at, DateTime(2026, 12, 20, 6));
    expect(r.single.body, 'رش اليوم في نخيل الوادي: Brand X لـ الدوباس');
  });

  testWidgets('adding a spray: a prohibited active ingredient is refused; a valid one shows the PHI clash and saves',
      (t) async {
    t.view.physicalSize = const Size(420, 2000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({localePrefKey: 'ar', farmRecordsPrefKey: jsonEncode([_palms.toJson()])});
    final sp = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      todayProvider.overrideWithValue(DateTime(2026, 12, 20)),
      knowledgeProvider.overrideWith((ref) async => _snap),
      weatherSourcesProvider.overrideWithValue([_NoWeather()]),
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
        home: const SprayScreen(farmId: 'f1'),
      ),
    ));
    await t.pumpAndSettle();
    expect(find.textContaining('المكافحة المتكاملة'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('sp-add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('sp-pest')), 'الدوباس');
    await t.enterText(find.byKey(const ValueKey('sp-ai')), 'Acephate');
    await t.enterText(find.byKey(const ValueKey('sp-dose')), '1');
    await t.enterText(find.byKey(const ValueKey('sp-phi')), '21');
    await t.enterText(find.byKey(const ValueKey('sp-volume')), '10');
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('sp-banned')), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const ValueKey('sp-save'))).onPressed, isNull);

    await t.enterText(find.byKey(const ValueKey('sp-ai')), 'Imidacloprid');
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('sp-banned')), findsNothing);
    final preview = find.byKey(const ValueKey('sp-preview'));
    expect(preview, findsOneWidget);
    expect(find.descendant(of: preview, matching: find.textContaining('500 لتر محلول = 32 خزان')), findsOneWidget);
    expect(find.descendant(of: preview, matching: find.textContaining('أول يوم يسمح فيه بالحصاد')), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('sp-save')));
    await t.tap(find.byKey(const ValueKey('sp-save')));
    await t.pumpAndSettle();
    final saved = c.read(spraysProvider).single;
    expect(saved.label.activeIngredient, 'Imidacloprid');
    expect(saved.litresPerTree, 10);
    expect(find.text('Imidacloprid · الدوباس'), findsOneWidget);
    await t.tap(find.byKey(ValueKey('sp-done-${saved.id}')));
    await t.pumpAndSettle();
    expect(c.read(spraysProvider).single.doneAt, isNotNull);
  });

  testWidgets('a planned spray shows the cheapest shop for its active ingredient, packs and cost', (t) async {
    t.view.physicalSize = const Size(420, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      localePrefKey: 'ar',
      farmRecordsPrefKey: jsonEncode([_palms.toJson()]),
      spraysPrefKey: jsonEncode([_rec().toJson()]),
    });
    final sp = await SharedPreferences.getInstance();
    const shop = Shop(id: 'sh', ownerId: 'o', name: 'محل الخير', wilayatId: 'w', phone: '9', whatsapp: '91234567',
        status: ShopStatus.approved);
    final offer = FertOffer(
        shop,
        const ShopProduct(id: 'p', shopId: 'sh', name: 'Brand X', category: ProductCategory.pesticide, priceOmr: 3,
            label: LabelInfo(activeIngredient: 'Imidacloprid', dose: 0.5, perHectare: false, phiDays: 21, packSize: 100,
                packUnit: 'ml')));
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      todayProvider.overrideWithValue(DateTime(2026, 12, 19)),
      knowledgeProvider.overrideWith((ref) async => _snap),
      weatherSourcesProvider.overrideWithValue([_NoWeather()]),
      hasBackendProvider.overrideWithValue(true),
      pesticideOffersProvider.overrideWith((ref) async => [offer]),
      placeNamesProvider.overrideWith((ref) async => const []),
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
        home: const SprayScreen(farmId: 'f1'),
      ),
    ));
    await t.pumpAndSettle();
    // 50 palms × 10 L = 500 L × 0.5 ml/L = 250 ml → 3 × 100 ml × 3 OMR = 9.
    final buy = find.byKey(const ValueKey('sp-buy-s1'));
    expect(buy, findsOneWidget);
    expect(find.descendant(of: buy, matching: find.text('محل الخير: 3 × عبوة 100 ml = 9.000 ر.ع')), findsOneWidget);
    expect(find.byKey(const ValueKey('sp-order-s1')), findsOneWidget);
  });
}

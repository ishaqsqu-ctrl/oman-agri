import 'dart:convert';
import 'dart:io';

import 'package:calc_engine/calc_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/labs/lab_screen.dart';
import 'package:oman_agri/features/labs/soil_tests.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _snap = KnowledgeSnapshot.fromJson(
  jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>,
);
CropRequirements get _tomato => _snap.crops.firstWhere((c) => c.id == 'tomato').requirements!;

final _farm = FarmRecord(
  id: 'f1',
  name: 'مزرعة الطماطم',
  location: const LatLon(23.6, 58.2),
  areaM2: 4200,
  cropId: 'tomato',
  irrigation: IrrigationMethod.drip,
  soil: const SoilInfo(ecDsm: 1.2, ph: 7.0),
  createdAt: DateTime(2026, 12, 1),
);

SoilTest _t({
  double? ec,
  EcBasis basis = EcBasis.saturatedPaste,
  double? ph,
  double? p,
  double? om,
  double? sand,
  double? silt,
  double? clay,
}) => SoilTest(
  id: 'x',
  farmId: 'f1',
  date: DateTime(2026, 12, 1),
  ecDsm: ec,
  ecBasis: basis,
  ph: ph,
  pMgKg: p,
  organicMatterPct: om,
  sandPct: sand,
  siltPct: silt,
  clayPct: clay,
);

void main() {
  test('reading a report for tomato: salinity yield, pH against the crop, iron-zinc note, low phosphorus', () {
    final r = {for (final x in readSoilTest(_t(ec: 4.5, ph: 8.0, p: 3), crop: _tomato)) x.item: x};
    // FAO-29 tomato: threshold 2.5, slope 9.9 → 100 − 9.9 × 2 = 80.2 %.
    expect(r[SoilItem.salinity]!.yieldPct, closeTo(80.2, 0.01));
    expect(r[SoilItem.salinity]!.tone, Tone.watch);
    expect(r[SoilItem.salinity]!.klass, SalinityClass.high);
    expect(r[SoilItem.ph]!.cropFit, CropFit.above);
    expect(r[SoilItem.ph]!.ironZincRisk, isTrue);
    expect(r[SoilItem.ph]!.tone, Tone.problem);
    expect(r[SoilItem.phosphorus]!.tone, Tone.problem);
  });

  test('EC not from a saturated paste is not compared and not copied to the farm', () {
    final t = _t(ec: 2.0, basis: EcBasis.ratio1to5, ph: 7.8);
    expect(readSoilTest(t, crop: _tomato).first.needsPaste, isTrue);
    final f = applySoilTest(_farm, t)!;
    expect(f.soil.level, SoilLevel.lab);
    expect(f.soil.ecDsm, 1.2);
    expect(f.soil.ph, 7.8);
  });

  test('organic matter is rated by texture; without one it asks for texture', () {
    final noTex = readSoilTest(_t(om: 0.5)).single;
    expect(noTex.needsTexture, isTrue);
    final sandy = readSoilTest(_t(om: 0.5, sand: 85, silt: 10, clay: 5)).single;
    expect(sandy.needsTexture, isFalse);
    expect(sandy.klass, isA<OmClass>());
  });

  Future<ProviderContainer> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(420, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      localePrefKey: 'ar',
      farmRecordsPrefKey: jsonEncode([_farm.toJson()]),
    });
    final sp = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        knowledgeProvider.overrideWith((ref) async => _snap),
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
          home: const LabScreen(farmId: 'f1'),
        ),
      ),
    );
    await t.pumpAndSettle();
    return c;
  }

  testWidgets('the report form refuses an empty report and texture that does not add up', (t) async {
    final c = await pump(t);
    expect(find.byKey(const ValueKey('lab-none')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('lab-add')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lab-save')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('lab-error')), findsOneWidget); // nothing entered

    await t.enterText(find.byKey(const ValueKey('lab-ec')), '4.5');
    await t.tap(find.byKey(const ValueKey('lab-basis')));
    await t.pumpAndSettle();
    await t.tap(find.text('عجينة مشبعة (ECe)').last);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('lab-ph')), '8');
    await t.enterText(find.byKey(const ValueKey('lab-p')), '3');
    await t.enterText(find.byKey(const ValueKey('lab-sand')), '70');
    await t.enterText(find.byKey(const ValueKey('lab-silt')), '20');
    await t.enterText(find.byKey(const ValueKey('lab-clay')), '2');
    await t.ensureVisible(find.byKey(const ValueKey('lab-save')));
    await t.tap(find.byKey(const ValueKey('lab-save')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('lab-error')), findsOneWidget); // 70 + 20 + 2 = 92: does not add up
    expect(c.read(soilTestsProvider), isEmpty);
  });

  testWidgets('a valid report saves, updates the farm and links phosphorus to the fertilizer plan', (t) async {
    final c = await pump(t);
    await t.tap(find.byKey(const ValueKey('lab-add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('lab-ec')), '4.5');
    await t.tap(find.byKey(const ValueKey('lab-basis')));
    await t.pumpAndSettle();
    await t.tap(find.text('عجينة مشبعة (ECe)').last);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('lab-ph')), '٨');
    await t.enterText(find.byKey(const ValueKey('lab-p')), '3');
    await t.ensureVisible(find.byKey(const ValueKey('lab-save')));
    await t.tap(find.byKey(const ValueKey('lab-save')));
    await t.pumpAndSettle();
    final saved = c.read(soilTestsProvider).single;
    expect(saved.ph, 8);
    final farm = c.read(farmRecordsProvider).single;
    expect(farm.soil.level, SoilLevel.lab);
    expect(farm.soil.ecDsm, 4.5);
    expect(farm.soil.pMgKg, 3);
    expect(find.byKey(const ValueKey('lab-tone-salinity-watch')), findsOneWidget);
    expect(find.byKey(const ValueKey('lab-tone-ph-problem')), findsOneWidget);
    expect(find.textContaining('80%'), findsOneWidget);
    expect(find.byKey(const ValueKey('lab-fert-phosphorus')), findsOneWidget);

    await t.tap(find.byKey(ValueKey('lab-del-${saved.id}')));
    await t.pumpAndSettle();
    expect(c.read(soilTestsProvider), isEmpty);
    expect(find.byKey(const ValueKey('lab-none')), findsOneWidget);
  });
}

// Crop page section «مواعيد الزراعة في التجارب العُمانية» (research merge
// step 2): shows published windows with the governorate name, hides drafts,
// and lays out at a narrow phone with doubled text.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/crop_detail_screen.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The real bundled data with wheat's windows marked reviewed, except the
/// whole-Oman one, which stays a draft.
KnowledgeSnapshot _snap() {
  final j = jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>;
  for (final c in j['crops'] as List) {
    if (c['id'] != 'wheat_omani') continue;
    for (final w in c['planting_windows'] as List) {
      if (w['region'] == 'oman') continue;
      w['status'] = 'published';
      w['reviewed_by'] = 'Owner';
      w['reviewed_at'] = '2026-12-18T00:00:00Z';
    }
  }
  return KnowledgeSnapshot.fromJson(j);
}

Future<void> _pump(WidgetTester tester, String locale, {double width = 390, double scale = 1}) async {
  tester.view.physicalSize = Size(width, 760);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({localePrefKey: locale});
  final prefs = await SharedPreferences.getInstance();
  final repo = KnowledgeRepository(chain: [_Fixed(_snap())], includeDrafts: false);
  final shown = await tester.runAsync(repo.load);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        includeDraftsProvider.overrideWithValue(false),
        knowledgeProvider.overrideWith((ref) async => shown!),
      ],
      child: MaterialApp(
        theme: buildTheme(),
        locale: Locale(locale),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Scaffold(body: CropDetailScreen(cropId: 'wheat_omani')),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
}

class _Fixed implements SnapshotSource {
  _Fixed(this.s);
  final KnowledgeSnapshot s;
  @override
  Future<KnowledgeSnapshot> load() async => s;
}

void main() {
  testWidgets('published windows show with governorate names; the draft one is hidden', (tester) async {
    await _pump(tester, 'ar');
    final section = find.byKey(const ValueKey('crop-trial-windows'));
    await tester.scrollUntilVisible(section, 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('مواعيد الزراعة في التجارب العُمانية'), findsOneWidget);
    expect(find.descendant(of: section, matching: find.text('الداخلية')), findsOneWidget);
    expect(find.descendant(of: section, matching: find.text('ظفار')), findsOneWidget);
    expect(find.descendant(of: section, matching: find.text('كل عُمان')), findsNothing);
    expect(find.descendant(of: section, matching: find.textContaining('من 25 أكتوبر')), findsOneWidget);
  });

  testWidgets('English, narrow phone, doubled text: no layout errors', (tester) async {
    await _pump(tester, 'en', width: 320, scale: 2);
    final section = find.byKey(const ValueKey('crop-trial-windows'));
    await tester.scrollUntilVisible(section, 200, scrollable: find.byType(Scrollable).first);
    expect(find.descendant(of: section, matching: find.text('From October 25 to October 31')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

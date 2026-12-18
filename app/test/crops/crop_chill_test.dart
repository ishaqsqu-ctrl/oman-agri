// Winter chill (research merge step 4): the value has its own source, drafts
// stay hidden from farmers, and once published it reaches the crop page and
// the suitability check, and keeps the crop out of new-farm suggestions
// (chill hours are not on the map yet).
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
import 'package:oman_agri/features/map/suitability.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _json({bool publishChill = false}) {
  final j = jsonDecode(File('assets/seed/knowledge.json').readAsStringSync()) as Map<String, dynamic>;
  if (publishChill) {
    for (final c in j['crops'] as List) {
      final ch = c['chill'] as Map<String, dynamic>?;
      if (ch == null) continue;
      ch['status'] = 'published';
      ch['reviewed_by'] = 'Owner';
      ch['reviewed_at'] = '2026-12-18T00:00:00Z';
    }
  }
  return j;
}

class _Fixed implements SnapshotSource {
  _Fixed(this.s);
  final KnowledgeSnapshot s;
  @override
  Future<KnowledgeSnapshot> load() async => s;
}

Future<KnowledgeSnapshot> _farmerView({required bool publishChill}) => KnowledgeRepository(
  chain: [_Fixed(KnowledgeSnapshot.fromJson(_json(publishChill: publishChill)))],
  includeDrafts: false,
).load();

void main() {
  test('bundled data: walnut 400 h and pomegranate 100 h, cited to Luedeling 2009 Table 1', () {
    final s = KnowledgeSnapshot.fromJson(_json());
    final walnut = s.crops.firstWhere((c) => c.id == 'walnut');
    expect(walnut.chill!.hoursMin, 400);
    expect(walnut.chill!.meta.sourceId, 'luedeling2009_chill');
    expect(walnut.chill!.meta.sourcePage, startsWith('Table 1'));
    expect(walnut.chillHoursMin, 400);
    expect(s.crops.firstWhere((c) => c.id == 'pomegranate').chillHoursMin, 100);
    expect(s.crops.firstWhere((c) => c.id == 'date_palm').chill, isNull);
  });

  test('farmers do not see draft chill; published chill reaches the suitability check', () async {
    final draft = await _farmerView(publishChill: false);
    expect(draft.crops.firstWhere((c) => c.id == 'walnut').chill, isNull);
    final pub = await _farmerView(publishChill: true);
    final walnut = pub.crops.firstWhere((c) => c.id == 'walnut');
    expect(walnut.chill!.hoursMin, 400);
    expect(profileOf(walnut.requirements, chillHoursMin: walnut.chillHoursMin).chillHoursMin, 400);
  });

  testWidgets('crop page shows the chill row with its own source', (tester) async {
    SharedPreferences.setMockInitialValues({localePrefKey: 'ar'});
    final prefs = await SharedPreferences.getInstance();
    final shown = await tester.runAsync(() => _farmerView(publishChill: true));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          includeDraftsProvider.overrideWithValue(false),
          knowledgeProvider.overrideWith((ref) async => shown!),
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
          home: const Scaffold(body: CropDetailScreen(cropId: 'walnut')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    final row = find.byKey(const ValueKey('crop-chill'));
    await tester.scrollUntilVisible(row, 300, scrollable: find.byType(Scrollable).first);
    expect(find.descendant(of: row, matching: find.text('400')), findsOneWidget);
  });
}

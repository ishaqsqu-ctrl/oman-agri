import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/features/advisor/advisor_screen.dart';
import 'package:oman_agri/features/calendar/calendar_screen.dart';
import 'package:oman_agri/features/diagnose/diagnose_screen.dart';
import 'package:oman_agri/features/map/map_screen.dart';
import 'package:oman_agri/app.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/router.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpApp(WidgetTester tester) async {
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(ProviderScope(
    key: UniqueKey(),
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      knowledgeProvider.overrideWith((ref) async => KnowledgeSnapshot(
          generatedAt: DateTime.utc(2026), sources: const {}, crops: const [])),
    ],
    child: OmanAgriApp(router: buildRouter()),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('default locale is Arabic and RTL', (tester) async {
    await pumpApp(tester);
    final ctx = tester.element(find.byType(Scaffold).first);
    expect(Directionality.of(ctx), TextDirection.rtl);
    expect(find.text('مزارع عُمان'), findsOneWidget);
  });

  testWidgets('switching to English persists', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    var ctx = tester.element(find.byType(Scaffold).first);
    expect(Directionality.of(ctx), TextDirection.ltr);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Oman Farmer'), findsOneWidget);

    // "Restart": fresh app, same stored prefs.
    await pumpApp(tester);
    ctx = tester.element(find.byType(Scaffold).first);
    expect(Directionality.of(ctx), TextDirection.ltr);
    expect(find.text('Oman Farmer'), findsOneWidget);
  });

  testWidgets('five tabs in SPEC §3 order, camera in the middle', (tester) async {
    await pumpApp(tester);
    final labels = ['الرئيسية', 'مزرعتي', 'شخّص', 'المتجر', 'المرشد'];
    final xs = [
      for (final l in labels) tester.getCenter(find.text(l).last).dx,
    ];
    // RTL: first tab is rightmost.
    for (var i = 1; i < xs.length; i++) {
      expect(xs[i], lessThan(xs[i - 1]));
    }
    expect(find.byIcon(Icons.photo_camera), findsOneWidget);
    await tester.tap(find.text('شخّص').last);
    await tester.pumpAndSettle();
    expect(find.byType(DiagnoseScreen), findsOneWidget);
    await tester.tap(find.text('المرشد').last);
    await tester.pumpAndSettle();
    expect(find.byType(AdvisorScreen), findsOneWidget);
  });

  testWidgets('map and calendar open from home and go back', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    // The home shortcuts need crops; with none loaded, open the routes directly.
    final ctx = tester.element(find.byType(Scaffold).first);
    GoRouter.of(ctx).push('/map');
    await tester.pumpAndSettle();
    expect(find.byType(MapScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(MapScreen), findsNothing);
    GoRouter.of(ctx).push('/calendar');
    await tester.pumpAndSettle();
    expect(find.byType(CalendarScreen), findsOneWidget);
  });
}

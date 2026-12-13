import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/app.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/router.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:shared_preferences/shared_preferences.dart';

KnowledgeMeta _m(KnowledgeStatus s) => KnowledgeMeta(
    status: s,
    sourceId: 'src_a',
    sourcePage: 'ch. XII §5',
    reviewedBy: s == KnowledgeStatus.published ? 'test-reviewer' : null,
    reviewedAt: s == KnowledgeStatus.published ? '2026-12-01' : null);

final _pub = _m(KnowledgeStatus.published);

KnowledgeSnapshot _snap({KnowledgeStatus rpwStatus = KnowledgeStatus.published}) => KnowledgeSnapshot(
      generatedAt: DateTime.utc(2026, 12, 1),
      sources: {'src_a': const Source(id: 'src_a', title: 'Fixture', publisher: 'P', year: 2002)},
      pests: {
        'dubas_bug': Pest(
            id: 'dubas_bug',
            nameAr: 'دوباس النخيل',
            nameEn: 'Dubas bug',
            scientificName: 'Ommatissus lybicus',
            kind: PestKind.insect,
            symptomsAr: 'ندوة عسلية على السعف',
            preventionAr: 'تقليم وتهوية',
            meta: _pub),
        'red_palm_weevil': Pest(
            id: 'red_palm_weevil',
            nameAr: 'سوسة النخيل الحمراء',
            nameEn: 'Red palm weevil',
            kind: PestKind.insect,
            referral: PestReferral.ministry,
            referralReasonAr: 'آفة حجرية',
            meta: _m(rpwStatus)),
      },
      crops: [
        Crop(id: 'date_palm', nameAr: 'نخيل التمر', nameEn: 'Date palm', categories: const [CropCategory.tree], meta: _pub, pests: [
          CropPestLink(pestId: 'dubas_bug', partsAr: 'السعف', activeMonths: const [2, 3, 4, 5], meta: _pub),
          CropPestLink(pestId: 'red_palm_weevil', partsAr: 'الجذع', meta: _pub),
        ]),
        Crop(id: 'lentil', nameAr: 'عدس', nameEn: 'Lentil', categories: const [CropCategory.legume], meta: _pub),
      ],
    );

class _Src implements SnapshotSource {
  _Src(this.s);
  final KnowledgeSnapshot s;
  @override
  Future<KnowledgeSnapshot> load() async => s;
}

Future<GoRouter> _pump(WidgetTester tester, KnowledgeSnapshot snap, {required DateTime today}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({localePrefKey: 'ar'});
  final prefs = await SharedPreferences.getInstance();
  final repo = KnowledgeRepository(chain: [_Src(snap)], includeDrafts: false);
  final router = buildRouter();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      includeDraftsProvider.overrideWithValue(false),
      knowledgeProvider.overrideWith((ref) => repo.load()),
      todayProvider.overrideWithValue(today),
    ],
    child: OmanAgriApp(router: router),
  ));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('library lists the crop pests, active first, with referral chip', (tester) async {
    final r = await _pump(tester, _snap(), today: DateTime(2026, 3, 10));
    r.push('/pests?crop=date_palm');
    await tester.pumpAndSettle();
    expect(find.text('مكتبة الآفات والأمراض'), findsOneWidget);
    // Lentil has no pests, so it is not offered.
    expect(find.byKey(const ValueKey('pl-crop-lentil')), findsNothing);
    expect(find.byKey(const ValueKey('pl-dubas_bug')), findsOneWidget);
    expect(find.text('نشطة هذا الشهر'), findsOneWidget);
    expect(find.text('بلّغ الوزارة'), findsOneWidget);
    final y1 = tester.getTopLeft(find.byKey(const ValueKey('pl-dubas_bug'))).dy;
    final y2 = tester.getTopLeft(find.byKey(const ValueKey('pl-red_palm_weevil'))).dy;
    expect(y1, lessThan(y2), reason: 'active pest first');

    await tester.tap(find.byKey(const ValueKey('pl-active')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pl-red_palm_weevil')), findsNothing);
    expect(find.byKey(const ValueKey('pl-dubas_bug')), findsOneWidget);
  });

  testWidgets('out of season the activity filter empties the list', (tester) async {
    final r = await _pump(tester, _snap(), today: DateTime(2026, 7, 1));
    r.push('/pests?crop=date_palm');
    await tester.pumpAndSettle();
    expect(find.text('نشطة هذا الشهر'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('pl-active')));
    await tester.pumpAndSettle();
    expect(find.textContaining('لا توجد آفات مسجلة'), findsOneWidget);
  });

  testWidgets('detail shows referral banner, signs, prevention and no-pesticide note', (tester) async {
    final r = await _pump(tester, _snap(), today: DateTime(2026, 3, 10));
    r.push('/pest/red_palm_weevil?crop=date_palm');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pd-referral')), findsOneWidget);
    expect(find.textContaining('بلّغ وزارة الثروة الزراعية'), findsOneWidget);
    expect(find.text('آفة حجرية'), findsOneWidget);
    expect(find.textContaining('أشهر النشاط في عُمان غير موثقة'), findsOneWidget);
    expect(find.textContaining('لا يذكر التطبيق مبيداً'), findsOneWidget);

    r.push('/pest/dubas_bug?crop=date_palm');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pd-referral')), findsNothing);
    expect(find.text('ندوة عسلية على السعف'), findsOneWidget);
    expect(find.text('تقليم وتهوية'), findsOneWidget);
    expect(find.text('الجزء المصاب: السعف'), findsOneWidget);
    expect(find.byKey(const ValueKey('pd-m-date_palm-12')), findsOneWidget);
  });

  testWidgets('draft pests stay hidden from farmers', (tester) async {
    final r = await _pump(tester, _snap(rpwStatus: KnowledgeStatus.draft), today: DateTime(2026, 3, 10));
    r.push('/pests?crop=date_palm');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pl-dubas_bug')), findsOneWidget);
    expect(find.byKey(const ValueKey('pl-red_palm_weevil')), findsNothing);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/app.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/router.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

KnowledgeMeta _m(KnowledgeStatus s) => KnowledgeMeta(
  status: s,
  sourceId: 'src_a',
  sourcePage: 'Chapter I',
  reviewedBy: s == KnowledgeStatus.published ? 'test-reviewer' : null,
  reviewedAt: s == KnowledgeStatus.published ? '2026-12-01' : null,
);

InnovativePractice _p(String id, String kind, KnowledgeStatus s, {List<String> crops = const []}) => InnovativePractice(
  id: id,
  kind: kind,
  titleAr: 'عنوان $id',
  titleEn: 'Title $id',
  summaryAr: 'ملخص $id',
  summaryEn: 'Summary $id',
  benefitsAr: 'فائدة $id',
  cautionsAr: 'تحذير $id',
  cropIds: crops,
  meta: _m(s),
);

KnowledgeSnapshot _snap(List<InnovativePractice> practices) => KnowledgeSnapshot(
  generatedAt: DateTime.utc(2026, 12, 1),
  sources: {'src_a': const Source(id: 'src_a', title: 'Fixture', publisher: 'P', year: 2002)},
  crops: [
    Crop(
      id: 'date_palm',
      nameAr: 'نخيل التمر',
      nameEn: 'Date palm',
      categories: const [CropCategory.tree],
      meta: _m(KnowledgeStatus.published),
    ),
  ],
  practices: practices,
);

class _Src implements SnapshotSource {
  _Src(this.s);
  final KnowledgeSnapshot s;
  @override
  Future<KnowledgeSnapshot> load() async => s;
}

Future<GoRouter> _pump(WidgetTester tester, KnowledgeSnapshot snap) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({localePrefKey: 'ar'});
  final prefs = await SharedPreferences.getInstance();
  final repo = KnowledgeRepository(chain: [_Src(snap)], includeDrafts: false);
  final router = buildRouter();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        includeDraftsProvider.overrideWithValue(false),
        knowledgeProvider.overrideWith((ref) => repo.load()),
      ],
      child: OmanAgriApp(router: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('published practices show with benefits, cautions and crops; drafts stay hidden', (tester) async {
    final r = await _pump(
      tester,
      _snap([
        _p('palm_understorey', 'oasis_layers', KnowledgeStatus.published, crops: ['date_palm']),
        _p('hydroponics', 'hydroponics', KnowledgeStatus.draft),
      ]),
    );
    r.push('/practices');
    await tester.pumpAndSettle();
    expect(find.text('حلول مبتكرة'), findsOneWidget);
    expect(find.byKey(const ValueKey('ip-palm_understorey')), findsOneWidget);
    expect(find.text('فائدة palm_understorey'), findsOneWidget);
    expect(find.text('تحذير palm_understorey'), findsOneWidget);
    expect(find.text('نخيل التمر'), findsOneWidget);
    expect(find.byKey(const ValueKey('ip-hydroponics')), findsNothing);
  });

  testWidgets('with nothing published the screen says so', (tester) async {
    final r = await _pump(tester, _snap([_p('x', 'rotation', KnowledgeStatus.draft)]));
    r.push('/practices');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ip-empty')), findsOneWidget);
  });

  test('practice JSON parses crop ids and languages', () {
    final p = InnovativePractice.fromJson({
      'id': 'a',
      'kind': 'rotation',
      'title_ar': 'دورة',
      'title_en': 'Rotation',
      'summary_ar': 'س',
      'summary_en': 'S',
      'cautions_en': '',
      'crop_ids': 'tomato; cucumber',
      'status': 'draft',
      'source_id': 'src_a',
    });
    expect(p.cropIds, ['tomato', 'cucumber']);
    expect(p.title('en'), 'Rotation');
    expect(p.cautions('en'), isNull);
  });
}

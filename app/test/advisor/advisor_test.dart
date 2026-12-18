import 'dart:convert';

import 'package:calc_engine/calc_engine.dart'
    show
        Confidence,
        FertMethod,
        FertProduct,
        FertilizerNeed,
        IrrigationMethod,
        LatLon,
        Npk,
        PlannedIrrigation,
        ProductAmount;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/app.dart';
import 'package:oman_agri/core/auth.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/router.dart';
import 'package:oman_agri/features/advisor/advisor_chat.dart';
import 'package:oman_agri/features/advisor/advisor_tools.dart';
import 'package:oman_agri/features/consult/consult_repository.dart' show ConsultTopic;
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/fertilizer/fertilizer_plan.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/journey/irrigation_schedule.dart';
import 'package:shared_preferences/shared_preferences.dart';

KnowledgeMeta _meta(KnowledgeStatus s, [String? page]) =>
    KnowledgeMeta(status: s, sourceId: 's', sourcePage: page, reviewedBy: 'r', reviewedAt: '2026-12-01');

final _snap = KnowledgeSnapshot(
  generatedAt: DateTime.utc(2026, 12, 1),
  sources: const {'s': Source(id: 's', title: 'Date palm pests of Oman', publisher: 'MAFWR', year: 2015)},
  pests: {
    'dubas_bug': Pest(
      id: 'dubas_bug',
      nameAr: 'دوباس النخيل',
      nameEn: 'Dubas bug',
      kind: PestKind.insect,
      symptomsAr: 'ندوة عسلية على السعف',
      meta: _meta(KnowledgeStatus.draft, 'p. 12'),
    ),
    'red_palm_weevil': Pest(
      id: 'red_palm_weevil',
      nameAr: 'سوسة النخيل الحمراء',
      nameEn: 'Red palm weevil',
      kind: PestKind.insect,
      referral: PestReferral.ministry,
      meta: _meta(KnowledgeStatus.published),
    ),
    'tomato_blight': Pest(
      id: 'tomato_blight',
      nameAr: 'اللفحة المتأخرة',
      nameEn: 'Late blight',
      kind: PestKind.oomycete,
      meta: _meta(KnowledgeStatus.published),
    ),
  },
  crops: [
    Crop(
      id: 'date_palm',
      nameAr: 'نخيل التمر',
      nameEn: 'Date palm',
      categories: const [CropCategory.tree],
      meta: _meta(KnowledgeStatus.published),
      pests: [
        CropPestLink(pestId: 'dubas_bug', activeMonths: const [4, 5], meta: _meta(KnowledgeStatus.published)),
        CropPestLink(pestId: 'red_palm_weevil', meta: _meta(KnowledgeStatus.published)),
      ],
    ),
  ],
  bannedPesticides: [BannedPesticide(commonName: 'Endosulfan', useAr: 'مبيد حشري')],
  fertilizerProducts: const [
    FertilizerProductInfo(id: 'urea', nameAr: 'يوريا', nameEn: 'Urea', n: 46, p2o5: 0, k2o: 0),
    FertilizerProductInfo(id: 'magnesium_sulphate', nameAr: 'سلفات المغنيسيوم', nameEn: 'Magnesium sulphate', n: 0, p2o5: 0, k2o: 0, s: 13, mg: 10),
  ],
);

final _farm = FarmRecord(
  id: 'f1',
  name: 'مزرعة الوادي',
  location: const LatLon(22.93456, 57.53123),
  areaM2: 4200,
  cropId: 'date_palm',
  plantedOn: DateTime(2020, 3, 1),
  irrigation: IrrigationMethod.bubbler,
  waterSource: WaterSource.well,
  waterEc: 2.4,
  trees: 60,
  createdAt: DateTime(2026, 12, 1),
);

PlannedIrrigation _irr(int day, double litres, double? minutes) => PlannedIrrigation(
  date: DateTime(2026, 12, day),
  coversDays: 1,
  litres: litres,
  minutes: minutes,
  splitInTwo: false,
  confidence: Confidence.medium,
  steps: const [],
);

final _fertPlan = FertilizerPlan(
  need: const FertilizerNeed(need: Npk(10, 0, 0), steps: [], confidence: Confidence.estimate),
  doses: [
    PlannedDose(
      date: DateTime(2026, 12, 20),
      nutrients: const Npk(4.6, 0, 0),
      products: const [ProductAmount(FertProduct(id: 'urea', n: 46, p2o5: 0, k2o: 0), 10.04)],
      tankWarnings: const [],
    ),
  ],
  method: FertMethod.broadcast,
  targetYieldTPerHa: null,
  yieldIsOmaniAverage: true,
  byTrees: true,
);

AdvisorToolbox _tools({FarmSchedule? schedule, KnowledgeSnapshot? snap}) => AdvisorToolbox(
  snapshot: snap ?? _snap,
  farms: [_farm],
  irrigation: (id) async => schedule ?? Planned([_irr(15, 1234.6, 41.4), _irr(16, 1200, null)]),
  fertilizer: (id) async => (plan: _fertPlan, reason: null),
);

/// Plays back scripted model turns and records what was sent.
class FakeBackend implements AdvisorBackend {
  FakeBackend(this.turns);
  final List<Object> turns; // AdvisorReply or AdvisorFailure
  final sent = <List<Map<String, Object?>>>[];

  @override
  Future<AdvisorReply> send(List<Map<String, Object?>> messages, String locale) async {
    // Copy through JSON, as the network would.
    sent.add([for (final m in jsonDecode(jsonEncode(messages)) as List) Map<String, Object?>.from(m as Map)]);
    final t = turns.removeAt(0);
    if (t is AdvisorFailure) throw AdvisorException(t);
    return t as AdvisorReply;
  }
}

AdvisorReply _text(String s) => AdvisorReply(
  content: [
    {'type': 'thinking', 'thinking': '', 'signature': 'sig-1'},
    {'type': 'text', 'text': s},
  ],
  stopReason: 'end_turn',
  quotaLeft: 58,
);

AdvisorReply _toolUse(String id, String name, Map<String, Object?> input) => AdvisorReply(
  content: [
    {'type': 'thinking', 'thinking': '', 'signature': 'sig-$id'},
    {'type': 'tool_use', 'id': id, 'name': name, 'input': input},
  ],
  stopReason: 'tool_use',
);

ProviderContainer _container(FakeBackend backend) {
  final c = ProviderContainer(
    overrides: [
      advisorBackendProvider.overrideWithValue(backend),
      advisorToolboxProvider.overrideWith((ref) async => _tools()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Map<String, Object?> _toolResult(Map<String, Object?> userTurn) {
  final block = (userTurn['content'] as List).single as Map;
  return jsonDecode(((block['content'] as List).single as Map)['text'] as String) as Map<String, Object?>;
}

void main() {
  group('tools', () {
    test('search finds a pest by its Arabic name, with source and review flag', () async {
      final r = await _tools().run('search_library', {'query': 'الدوباس', 'crop_id': null});
      final hit = (r['results'] as List).single as Map;
      expect(hit['id'], 'dubas_bug');
      expect(hit['needs_review'], isTrue);
      expect((hit['source'] as Map)['title'], 'Date palm pests of Oman');
      expect((hit['source'] as Map)['page_or_table'], 'p. 12');
    });

    test('search shows secondary nutrients of a fertilizer', () async {
      final r = await _tools().run('search_library', {'query': 'المغنيسيوم', 'crop_id': null});
      final hit = (r['results'] as List).single as Map;
      expect(hit['mg_pct'], 10);
      expect(hit['s_pct'], 13);
      expect(hit.containsKey('ca_pct'), isFalse);
    });

    test('research papers come after library entries, as further reading', () async {
      ResearchPaper paper(String id, String title, List<String> crops, {String? note, String? doi}) =>
          ResearchPaper(id: id, title: title, cropIds: crops, noteAr: note, doi: doi, year: 2019,
              meta: _meta(KnowledgeStatus.draft, 'row 2'));
      final snap = _snap.withContent(
        crops: _snap.crops,
        governorates: const [],
        wilayats: const [],
        researchLibrary: [
          paper('khan_2019', 'Susceptibility of O. lybicus to deltamethrin', ['date_palm'],
              note: 'مقاومة الدوباس', doi: '10.1038/x'),
          paper('tomato_2020', 'Tomato farms in Al-Batinah', ['tomato'], note: 'كفاءة مزارع الطماطم والدوباس'),
          for (var i = 0; i < 5; i++) paper('g$i', 'General $i', const [], note: 'الدوباس عام'),
        ],
      );
      final r = await _tools(snap: snap).run('search_library', {'query': 'الدوباس', 'crop_id': null});
      final items = (r['results'] as List).cast<Map>();
      expect(items.first['id'], 'dubas_bug'); // the pest card first
      final papers = items.where((h) => h['type'] == 'research_paper').toList();
      expect(papers, hasLength(AdvisorToolbox.maxPapers));
      final khan = papers.firstWhere((h) => h['id'] == 'khan_2019');
      expect(khan['link'], 'https://doi.org/10.1038/x');
      expect(khan['use'], 'further_reading_not_a_recommendation');
      expect(khan['needs_review'], isTrue);
      // A crop filter keeps that crop's papers and general ones, not other crops'.
      final palm = await _tools(snap: snap).run('search_library', {'query': 'الدوباس', 'crop_id': 'date_palm'});
      final ids = [for (final h in (palm['results'] as List).cast<Map>()) h['id']];
      expect(ids, isNot(contains('tomato_2020')));
    });

    test('a paper matches by the Arabic name of its crop', () async {
      final snap = _snap.withContent(
        crops: _snap.crops,
        governorates: const [],
        wilayats: const [],
        researchLibrary: [
          ResearchPaper(id: 'p', title: 'Climate change and O. lybicus', cropIds: const ['date_palm'],
              meta: _meta(KnowledgeStatus.draft)),
        ],
      );
      final r = await _tools(snap: snap).run('search_library', {'query': 'النخيل', 'crop_id': null});
      expect([for (final h in (r['results'] as List).cast<Map>()) h['id']], contains('p'));
    });

    test('search limited to a crop leaves out other crops\' pests', () async {
      final all = await _tools().run('search_library', {'query': 'اللفحة', 'crop_id': null});
      expect((all['results'] as List).length, 1);
      final palm = await _tools().run('search_library', {'query': 'اللفحة', 'crop_id': 'date_palm'});
      expect(palm['results'], isEmpty);
    });

    test('pest card says when the Ministry must be told', () async {
      final r = await _tools().run('pest_info', {'pest_id': 'red_palm_weevil'});
      expect(r['referral'], 'ministry');
      expect((r['crops'] as List).single, containsPair('crop_id', 'date_palm'));
      expect(await _tools().run('pest_info', {'pest_id': 'nope'}), {'error': 'not_found'});
    });

    test('farms are listed without their exact position', () async {
      final f = ((await _tools().run('list_farms', {}))['farms'] as List).single as Map;
      expect(f['id'], 'f1');
      expect(f['crop_name_ar'], 'نخيل التمر');
      expect(f['water_salinity_ds_m'], 2.4);
      expect(f.keys, isNot(containsAll(['lat', 'lon', 'boundary'])));
      expect(f.containsKey('lat'), isFalse);
    });

    test('irrigation amounts are the engine\'s, rounded for the farmer', () async {
      final r = await _tools().run('irrigation_plan', {'farm_id': 'f1'});
      final items = r['irrigations'] as List;
      expect(items.first, containsPair('litres', 1235));
      expect(items.first, containsPair('pump_minutes', 41));
      expect(items.first, containsPair('date', '2026-12-15'));
      expect(items[1], containsPair('pump_minutes_missing', 'system flow not entered'));
    });

    test('missing farm data is named, not guessed', () async {
      final r = await _tools(schedule: const NoWaterData()).run('irrigation_plan', {'farm_id': 'f1'});
      expect(r, {'error': 'missing_data', 'missing': 'location_or_weather'});
      expect(await _tools().run('irrigation_plan', {'farm_id': 'x'}), {'error': 'farm_not_found'});
    });

    test('fertilizer doses come from the engine with product names', () async {
      final r = await _tools().run('fertilizer_plan', {'farm_id': 'f1'});
      final dose = (r['doses'] as List).single as Map;
      expect(dose['products'], [
        {'product': 'يوريا', 'kg': 10.0},
      ]);
      expect(r['method'], 'broadcast');
    });

    test('banned pesticides are recognised (Decision 160/2023)', () async {
      final banned = await _tools().run('check_pesticide', {'name': 'endosulfan'});
      expect(banned['banned'], isTrue);
      final ok = await _tools().run('check_pesticide', {'name': 'Abamectin'});
      expect(ok['banned'], isFalse);
    });

    test('unknown tool answers with an error, not a crash', () async {
      expect(await _tools().run('delete_everything', {}), {'error': 'unknown_tool'});
    });
  });

  group('conversation loop', () {
    test('runs the asked tool on the phone and sends the result back with the model turn unchanged', () async {
      final first = _toolUse('t1', 'irrigation_plan', {'farm_id': 'f1'});
      final backend = FakeBackend([first, _text('اسقِ 1235 لتراً يوم 15 ديسمبر.')]);
      final c = _container(backend);
      await c.read(advisorChatProvider.notifier).ask('كم أسقي؟', locale: 'ar');

      expect(backend.sent, hasLength(2));
      final second = backend.sent[1];
      expect(jsonEncode(second[1]['content']), jsonEncode(first.content));
      final result = (second[2]['content'] as List).single as Map;
      expect(result['tool_use_id'], 't1');
      expect((_toolResult(second[2])['irrigations'] as List).first, containsPair('litres', 1235));

      final s = c.read(advisorChatProvider);
      expect(s.busy, isFalse);
      expect(s.quotaLeft, 58);
      expect(s.items.whereType<AdvisorText>().single.text, contains('1235'));
      expect(s.messages, hasLength(4));
    });

    test('refer_to_engineer becomes a button for the farmer', () async {
      final backend = FakeBackend([
        _toolUse('t1', 'refer_to_engineer', {'topic': 'diagnosis', 'summary': 'ثقوب في جذع النخلة'}),
        _text('يُنصح بمهندس.'),
      ]);
      final c = _container(backend);
      await c.read(advisorChatProvider.notifier).ask('ثقوب في الجذع', locale: 'ar');
      final offer = c.read(advisorChatProvider).items.whereType<ReferralOffer>().single;
      expect(offer.topic, ConsultTopic.diagnosis);
      expect(offer.summary, 'ثقوب في جذع النخلة');
    });

    test('a failure is shown and the question is not kept for the next request', () async {
      final backend = FakeBackend([_text('أهلاً'), AdvisorFailure.notConfigured, _text('ثانية')]);
      final c = _container(backend);
      final chat = c.read(advisorChatProvider.notifier);
      await chat.ask('مرحبا', locale: 'ar');
      await chat.ask('سؤال', locale: 'ar');
      expect(c.read(advisorChatProvider).items.last, isA<FailureItem>());
      expect(c.read(advisorChatProvider).messages, hasLength(2));
      await chat.ask('سؤال مرة أخرى', locale: 'ar');
      expect(backend.sent.last.map((m) => m['role']), ['user', 'assistant', 'user']);
    });

    test('stops after the round limit and leaves a valid conversation', () async {
      final backend = FakeBackend([
        for (var i = 0; i <= AdvisorChat.maxToolRounds; i++) _toolUse('t$i', 'list_farms', {}),
      ]);
      final c = _container(backend);
      await c.read(advisorChatProvider.notifier).ask('؟؟', locale: 'ar');
      final s = c.read(advisorChatProvider);
      expect(s.items.last, isA<NoticeItem>());
      expect((s.items.last as NoticeItem).notice, AdvisorNotice.unfinished);
      expect(s.messages.last['role'], 'user');
      expect(s.busy, isFalse);
    });

    test('a refusal is explained to the farmer', () async {
      final backend = FakeBackend([const AdvisorReply(content: [], stopReason: 'refusal')]);
      final c = _container(backend);
      await c.read(advisorChatProvider.notifier).ask('...', locale: 'ar');
      expect((c.read(advisorChatProvider).items.last as NoticeItem).notice, AdvisorNotice.refused);
    });
  });

  group('screens', () {
    Future<GoRouter> pump(WidgetTester t, {required bool enabled, FakeBackend? backend}) async {
      t.view.physicalSize = const Size(600, 2000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({
        localePrefKey: 'ar',
        farmRecordsPrefKey: jsonEncode([_farm.toJson()]),
      });
      final prefs = await SharedPreferences.getInstance();
      final router = buildRouter();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            includeDraftsProvider.overrideWithValue(false),
            knowledgeProvider.overrideWith((ref) async => _snap),
            hasBackendProvider.overrideWithValue(true),
            accountProvider.overrideWith((ref) => Stream.value(const Account(id: 'u1', email: 'a@b.om'))),
            advisorEnabledProvider.overrideWithValue(enabled),
            advisorBackendProvider.overrideWithValue(backend ?? FakeBackend([])),
            advisorToolboxProvider.overrideWith((ref) async => _tools()),
          ],
          child: OmanAgriApp(router: router),
        ),
      );
      await t.pumpAndSettle();
      return router;
    }

    testWidgets('hidden until switched on', (t) async {
      final router = await pump(t, enabled: false);
      router.go('/advisor');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('adv-chat')), findsNothing);
      expect(find.byKey(const ValueKey('adv-ask')), findsOneWidget);
    });

    testWidgets('farmer asks, sees the answer and can write to an engineer', (t) async {
      final backend = FakeBackend([
        _toolUse('t1', 'refer_to_engineer', {'topic': 'diagnosis', 'summary': 'ثقوب في جذع النخلة'}),
        _text('**الخلاصة:** قد تكون سوسة النخيل الحمراء. بلّغ الوزارة.'),
      ]);
      final router = await pump(t, enabled: true, backend: backend);
      router.go('/advisor');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('adv-chat')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('adv-disclaimer')), findsOneWidget);

      await t.enterText(find.byKey(const ValueKey('adv-input')), 'في ثقوب في جذع النخلة');
      await t.tap(find.byKey(const ValueKey('adv-send')));
      await t.pumpAndSettle();
      expect(find.text('الخلاصة: قد تكون سوسة النخيل الحمراء. بلّغ الوزارة.'), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('adv-refer-go')));
      await t.pumpAndSettle();
      expect(router.state.uri.path, '/consult/new');
      expect(find.text('ثقوب في جذع النخلة'), findsOneWidget);
    });

    testWidgets('not switched on yet on the server: clear message', (t) async {
      final router = await pump(t, enabled: true, backend: FakeBackend([AdvisorFailure.notConfigured]));
      router.push('/advisor/chat');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('adv-ex-0')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('adv-fail-notConfigured')), findsOneWidget);
      expect(find.text('المرشد الذكي غير مفعّل بعد.'), findsOneWidget);
    });
  });
}

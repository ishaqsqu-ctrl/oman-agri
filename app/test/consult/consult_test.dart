import 'dart:convert';
import 'dart:typed_data';

import 'package:calc_engine/calc_engine.dart' show IrrigationMethod, LatLon;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/app.dart';
import 'package:oman_agri/core/auth.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/router.dart';
import 'package:oman_agri/features/consult/consult_repository.dart';
import 'package:oman_agri/features/consult/consult_screens.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/map/map_labels.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _farmer = 'farmer-1';
const _engineer = 'engineer-1';

/// The server rules of migration 017, in memory: who sees what, and the
/// status changes the database functions make.
class FakeConsultRepo implements ConsultRepository {
  FakeConsultRepo({this.engineer = false});
  String? me = _farmer;
  bool engineer;
  final cases = <Consultation>[];
  final msgs = <String, List<ConsultMessage>>{};
  final confirmations = <String, (DiagnosisOutcome, String?, bool)>{};
  final uploads = <String, NewConsultation>{};
  EngineerProfile? profile;
  int _n = 0;

  @override
  String? get userId => me;

  @override
  Future<List<Consultation>> mine() async => cases.where((c) => c.farmerId == me).toList();

  @override
  Future<Consultation> open(NewConsultation n) async {
    final id = 'c${++_n}';
    uploads[id] = n;
    final c = Consultation(
      id: id,
      farmerId: me!,
      topic: n.topic,
      question: n.question.trim(),
      status: ConsultStatus.open,
      createdAt: DateTime.utc(2026, 12, 14, 8),
      cropId: n.cropId,
      farmContext: n.farmContext,
      photoPaths: [for (var i = 0; i < n.photos.length; i++) '$me/$id/${i + 1}.${n.photos[i].ext}'],
      aiRoute: n.aiRoute,
      aiReasons: n.aiReasons,
      suspectedPestId: n.suspectedPestId,
      trainingConsent: n.trainingConsent,
    );
    cases.add(c);
    return c;
  }

  void _set(Consultation c) => cases[cases.indexWhere((x) => x.id == c.id)] = c;
  Consultation _get(String id) => cases.firstWhere((c) => c.id == id);

  @override
  Future<void> close(String id, {int? rating}) async {
    final c = _get(id);
    if (c.farmerId != me) throw StateError('not yours');
    _set(c.copyWith(status: ConsultStatus.closed, farmerRating: rating));
  }

  @override
  Future<Consultation?> byId(String id) async {
    final c = cases.where((c) => c.id == id).firstOrNull;
    if (c == null) return null;
    final visible = c.farmerId == me || c.engineerId == me || (engineer && c.status == ConsultStatus.open);
    return visible ? c : null;
  }

  @override
  Future<List<ConsultMessage>> messages(String id) async => [...?msgs[id]];

  @override
  Future<void> send(String id, String body) async {
    final c = _get(id);
    if (c.farmerId != me && c.engineerId != me) throw StateError('outsider');
    (msgs[id] ??= []).add(
      ConsultMessage(id: 'm${++_n}', authorId: me!, body: body, createdAt: DateTime.utc(2026, 12, 14, 9)),
    );
    _set(c.copyWith(status: me == c.engineerId ? ConsultStatus.answered : ConsultStatus.claimed));
  }

  @override
  Future<String?> photoUrl(String path) async => null;

  @override
  Future<EngineerProfile?> myEngineerProfile() async => profile;

  @override
  Future<void> applyAsEngineer(EngineerProfile p) async =>
      profile = EngineerProfile(id: me!, fullName: p.fullName, specialties: p.specialties, bio: p.bio);

  @override
  Future<bool> isEngineer() async => engineer;

  @override
  Future<List<Consultation>> queue() async => cases.where((c) => c.status == ConsultStatus.open).toList();

  @override
  Future<List<Consultation>> assigned() async =>
      cases.where((c) => c.engineerId == me && c.status != ConsultStatus.closed).toList();

  @override
  Future<void> claim(String id) async {
    final c = _get(id);
    if (!engineer || c.status != ConsultStatus.open) throw StateError('cannot claim');
    _set(c.copyWith(status: ConsultStatus.claimed, engineerId: () => me));
  }

  @override
  Future<void> release(String id) async => _set(_get(id).copyWith(status: ConsultStatus.open, engineerId: () => null));

  @override
  Future<void> confirm(
    String id,
    DiagnosisOutcome outcome, {
    String? pestId,
    String? otherName,
    bool ministryReported = false,
    String? note,
  }) async {
    if (_get(id).engineerId != me) throw StateError('not the engineer');
    confirmations[id] = (outcome, pestId, ministryReported);
  }

  /// Unread notifications per user (the triggers of migration 019 write them).
  final notes = <String, List<UnreadNote>>{};
  final readCalls = <String>[];

  @override
  Future<List<UnreadNote>> unread() async => [...?notes[me]];

  @override
  Future<void> markRead(String consultationId) async {
    readCalls.add(consultationId);
    notes[me]?.removeWhere((n) => n.consultationId == consultationId);
  }

  @override
  Future<List<EngineerProfile>> engineerApplications() async => [?profile];

  @override
  Future<void> verifyEngineer(String id, bool verified) async {}
}

KnowledgeMeta get _pub =>
    const KnowledgeMeta(status: KnowledgeStatus.published, sourceId: 's', reviewedBy: 'r', reviewedAt: '2026-12-01');

final _snap = KnowledgeSnapshot(
  generatedAt: DateTime.utc(2026, 12, 1),
  sources: const {'s': Source(id: 's', title: 'Fixture', publisher: 'P', year: 2002)},
  pests: {
    'dubas_bug': Pest(id: 'dubas_bug', nameAr: 'دوباس النخيل', nameEn: 'Dubas bug', kind: PestKind.insect, meta: _pub),
    'red_palm_weevil': Pest(
      id: 'red_palm_weevil',
      nameAr: 'سوسة النخيل الحمراء',
      nameEn: 'Red palm weevil',
      kind: PestKind.insect,
      referral: PestReferral.ministry,
      meta: _pub,
    ),
  },
  crops: [
    Crop(
      id: 'date_palm',
      nameAr: 'نخيل التمر',
      nameEn: 'Date palm',
      categories: const [CropCategory.tree],
      meta: _pub,
      pests: [
        CropPestLink(pestId: 'dubas_bug', meta: _pub),
        CropPestLink(pestId: 'red_palm_weevil', meta: _pub),
      ],
    ),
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

Future<(GoRouter, FakeConsultRepo)> _pump(
  WidgetTester t, {
  FakeConsultRepo? repo,
  bool signedIn = true,
  String start = '/',
}) async {
  t.view.physicalSize = const Size(600, 2000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({
    localePrefKey: 'ar',
    farmRecordsPrefKey: jsonEncode([_farm.toJson()]),
  });
  final prefs = await SharedPreferences.getInstance();
  final r = repo ?? FakeConsultRepo();
  final router = buildRouter();
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        includeDraftsProvider.overrideWithValue(false),
        knowledgeProvider.overrideWith((ref) async => _snap),
        hasBackendProvider.overrideWithValue(true),
        accountProvider.overrideWith(
          (ref) => Stream.value(signedIn ? Account(id: r.me ?? _farmer, email: 'a@b.om') : null),
        ),
        consultRepositoryProvider.overrideWithValue(r),
        placeNamesProvider.overrideWith(
          (ref) async => const [
            PlaceName(
              kind: 'wilayat',
              id: 'nizwa',
              nameAr: 'نزوى',
              nameEn: 'Nizwa',
              lat: 22.9333,
              lon: 57.5333,
              rank: 1,
            ),
            PlaceName(
              kind: 'wilayat',
              id: 'sohar',
              nameAr: 'صحار',
              nameEn: 'Sohar',
              lat: 24.3474,
              lon: 56.7094,
              rank: 1,
            ),
          ],
        ),
        photoPickerProvider.overrideWithValue((camera) async => ConsultPhoto(Uint8List.fromList([1, 2, 3]))),
      ],
      child: OmanAgriApp(router: router),
    ),
  );
  await t.pumpAndSettle();
  if (start != '/') {
    router.push(start);
    await t.pumpAndSettle();
  }
  return (router, r);
}

void main() {
  group('rules', () {
    test('every diagnosis goes to a person; a suspected quarantine pest goes to the Ministry', () {
      final rpw = _snap.pests['red_palm_weevil'];
      expect(consultRoute(ConsultTopic.diagnosis, rpw).route, 'referMinistry');
      final dubas = consultRoute(ConsultTopic.diagnosis, _snap.pests['dubas_bug']);
      expect(dubas.route, 'referEngineer');
      expect(dubas.reasons, ['validationPending']);
      expect(consultRoute(ConsultTopic.irrigation, null).reasons, isEmpty);
    });

    test('farm context copies what the farmer entered, location rounded to ~100 m', () {
      final ctx = farmContextOf(_farm);
      expect(ctx['area_m2'], 4200);
      expect(ctx['lat'], 22.935);
      expect(ctx['lon'], 57.531);
      expect(ctx['water_ec_dsm'], 2.4);
      expect(ctx['irrigation'], 'bubbler');
      expect(ctx['trees'], 60);
      expect(ctx['planted_on'], '2020-03-01');
      expect(ctx.containsKey('soil_ph'), isFalse);
    });

    test('insert row: snake_case topic, suspected pest as a farmer candidate', () {
      final row = const NewConsultation(
        topic: ConsultTopic.diagnosis,
        question: '  سؤال  ',
        suspectedPestId: 'dubas_bug',
        aiRoute: 'referEngineer',
      ).toInsert();
      expect(row['topic'], 'diagnosis');
      expect(row['question'], 'سؤال');
      expect(row['ai_candidates'], [
        {'pest_id': 'dubas_bug', 'source': 'farmer'},
      ]);
      expect(dbName(DiagnosisOutcome.waterSalinity), 'water_salinity');
    });
  });

  testWidgets('signed out: asked to sign in first', (t) async {
    await _pump(t, signedIn: false, start: '/consult/new');
    expect(find.byKey(const ValueKey('cs-signin')), findsOneWidget);
    expect(find.byKey(const ValueKey('cs-submit')), findsNothing);
  });

  testWidgets('farmer asks from the pest page: ministry note, farm details, photos, consent', (t) async {
    final (_, repo) = await _pump(t, start: '/pest/red_palm_weevil?crop=date_palm');
    await t.tap(find.byKey(const ValueKey('pd-ask')));
    await t.pumpAndSettle();
    expect(find.text('تشتبه في: سوسة النخيل الحمراء'), findsOneWidget);
    expect(find.byKey(const ValueKey('cs-ministry')), findsOneWidget);

    // Empty question is refused on the phone.
    await t.ensureVisible(find.byKey(const ValueKey('cs-submit')));
    await t.tap(find.byKey(const ValueKey('cs-submit')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('cs-error')), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('cs-farm')));
    await t.pumpAndSettle();
    await t.tap(find.text('مزرعة الوادي').last);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('cs-question')), 'ثقب في جذع النخلة يخرج منه سائل بني');
    await t.tap(find.byKey(const ValueKey('cs-camera')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('cs-gallery')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('cs-consent')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('cs-submit')));
    await t.tap(find.byKey(const ValueKey('cs-submit')));
    await t.pumpAndSettle();

    final sent = repo.uploads.values.single;
    expect(sent.topic, ConsultTopic.diagnosis);
    expect(sent.cropId, 'date_palm');
    expect(sent.suspectedPestId, 'red_palm_weevil');
    expect(sent.aiRoute, 'referMinistry');
    expect(sent.photos, hasLength(2));
    expect(sent.trainingConsent, isTrue);
    expect(sent.farmContext['water_ec_dsm'], 2.4);
    expect(sent.wilayatId, 'nizwa'); // the infestation map's only place
    // Now on the case page, waiting.
    expect(find.byKey(const ValueKey('cs-question-text')), findsOneWidget);
    expect(find.byKey(const ValueKey('cs-waiting')), findsOneWidget);
    expect(find.text('بانتظار مهندس'), findsOneWidget);
    // The farmer cannot write before an engineer takes the case.
    expect(find.byKey(const ValueKey('cs-reply')), findsNothing);
  });

  testWidgets('consent is not kept without photos', (t) async {
    final (_, repo) = await _pump(t, start: '/consult/new?topic=irrigation');
    await t.enterText(find.byKey(const ValueKey('cs-question')), 'كم أسقي النخلة في الصيف؟');
    await t.ensureVisible(find.byKey(const ValueKey('cs-submit')));
    await t.tap(find.byKey(const ValueKey('cs-submit')));
    await t.pumpAndSettle();
    final sent = repo.uploads.values.single;
    expect(sent.topic, ConsultTopic.irrigation);
    expect(sent.trainingConsent, isFalse);
    expect(sent.farmContext, isEmpty);
  });

  testWidgets('engineer: queue, claim, farm details, answer, confirm diagnosis; farmer closes with rating', (t) async {
    final repo = FakeConsultRepo();
    final asked = await repo.open(
      NewConsultation(
        topic: ConsultTopic.diagnosis,
        question: 'مادة لزجة على السعف',
        cropId: 'date_palm',
        farmContext: farmContextOf(_farm),
        suspectedPestId: 'dubas_bug',
        aiRoute: 'referEngineer',
      ),
    );
    repo
      ..me = _engineer
      ..engineer = true;
    await _pump(t, repo: repo, start: '/engineer');
    expect(find.text('بانتظار مهندس (1)'), findsOneWidget);
    await t.tap(find.byKey(ValueKey('cs-case-${asked.id}')));
    await t.pumpAndSettle();
    // The engineer sees the farm details the farmer did not have to retype.
    expect(find.byKey(const ValueKey('cs-farm-context')), findsOneWidget);
    expect(find.textContaining('2.4 dS/m'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('cs-claim')));
    await t.pumpAndSettle();
    expect(repo.cases.single.engineerId, _engineer);

    await t.enterText(find.byKey(const ValueKey('cs-reply')), 'هذه حشرة الدوباس، قلّم السعف المتزاحم.');
    await t.tap(find.byKey(const ValueKey('cs-send')));
    await t.pumpAndSettle();
    expect(repo.cases.single.status, ConsultStatus.answered);
    expect(find.text('هذه حشرة الدوباس، قلّم السعف المتزاحم.'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('cs-confirm')));
    await t.pumpAndSettle();
    // The farmer's suspicion is pre-selected; only the crop's library is offered.
    await t.tap(find.byKey(const ValueKey('cs-confirm-save')));
    await t.pumpAndSettle();
    expect(repo.confirmations[asked.id], (DiagnosisOutcome.confirmedPest, 'dubas_bug', false));

    // Back to the farmer: rate and close.
    repo
      ..me = _farmer
      ..engineer = false;
    final (router, _) = await _pump(t, repo: repo, start: '/consult/${asked.id}');
    expect(find.text('هذه حشرة الدوباس، قلّم السعف المتزاحم.'), findsOneWidget);
    expect(find.byKey(const ValueKey('cs-farm-context')), findsNothing);
    await t.tap(find.byKey(const ValueKey('cs-close')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('cs-rate-5')));
    await t.pumpAndSettle();
    expect(repo.cases.single.status, ConsultStatus.closed);
    expect(repo.cases.single.farmerRating, 5);
    expect(find.byKey(const ValueKey('cs-reply')), findsNothing);
    router.go('/');
  });

  testWidgets('not yet an engineer: apply, then wait for verification', (t) async {
    await _pump(t, start: '/engineer');
    await t.enterText(find.byKey(const ValueKey('eng-name')), 'م. سالم الهنائي');
    await t.tap(find.byKey(const ValueKey('eng-spec-date_palm')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('eng-apply')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('eng-pending')), findsOneWidget);
  });

  testWidgets('unread: badges on the entries and the case; opening the case reads it', (t) async {
    final repo = FakeConsultRepo();
    final c = await repo.open(const NewConsultation(topic: ConsultTopic.irrigation, question: 'كم أسقي النخلة؟'));
    repo.notes[_farmer] = [UnreadNote(c.id, asFarmer: true)];
    final (router, _) = await _pump(t, repo: repo, start: '/advisor');
    expect(find.descendant(of: find.byKey(const ValueKey('adv-mine')), matching: find.text('1')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('adv-mine')));
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('cs-new-${c.id}')), findsOneWidget);
    await t.tap(find.byKey(ValueKey('cs-case-${c.id}')));
    await t.pumpAndSettle();
    expect(repo.readCalls, contains(c.id));
    router.pop();
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('cs-new-${c.id}')), findsNothing);
  });

  testWidgets('engineer: new-case badge in settings', (t) async {
    final repo = FakeConsultRepo(engineer: true)..me = _engineer;
    repo.notes[_engineer] = [const UnreadNote('c9', asFarmer: false), const UnreadNote('c8', asFarmer: false)];
    await _pump(t, repo: repo, start: '/settings');
    expect(
      find.descendant(of: find.byKey(const ValueKey('settings-engineer-badge')), matching: find.text('2')),
      findsOneWidget,
    );
  });

  testWidgets('entry points: advisor tab and diagnose tab', (t) async {
    final (router, _) = await _pump(t);
    router.go('/advisor');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('adv-mine')));
    await t.pumpAndSettle();
    expect(find.text('لا توجد استشارات بعد. اسأل مهندساً عن أي مشكلة في مزرعتك.'), findsOneWidget);
    router.go('/diagnose');
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('diag-ask-btn')));
    await t.tap(find.byKey(const ValueKey('diag-ask-btn')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('cs-topic-diagnosis')), findsOneWidget);
    expect(t.widget<ChoiceChip>(find.byKey(const ValueKey('cs-topic-diagnosis'))).selected, isTrue);
  });
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/auth.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// PLAN 3.4: a farmer asks an engineer; the engineer answers and, for
/// diagnosis cases, records what it really was (the Omani photo set of 3.2).

enum ConsultTopic { diagnosis, irrigation, fertilizer, spray, other }

enum ConsultStatus { open, claimed, answered, closed }

enum DiagnosisOutcome { confirmedPest, unlistedPest, nutrient, waterSalinity, otherCause, unsure }

String _snake(String camel) => camel.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
T _parse<T extends Enum>(List<T> values, Object? v) =>
    values.firstWhere((e) => _snake(e.name) == v, orElse: () => values.first);
String dbName(Enum e) => _snake(e.name);

@immutable
class Consultation {
  const Consultation({
    required this.id,
    required this.farmerId,
    required this.topic,
    required this.question,
    required this.status,
    required this.createdAt,
    this.cropId,
    this.wilayatId,
    this.farmContext = const {},
    this.photoPaths = const [],
    this.aiRoute,
    this.aiReasons = const [],
    this.suspectedPestId,
    this.trainingConsent = false,
    this.engineerId,
    this.farmerRating,
    this.answeredAt,
  });
  final String id, farmerId, question;
  final ConsultTopic topic;
  final ConsultStatus status;
  final DateTime createdAt;
  final String? cropId, wilayatId, aiRoute, suspectedPestId, engineerId;
  final Map<String, Object?> farmContext;
  final List<String> photoPaths, aiReasons;
  final bool trainingConsent;
  final int? farmerRating;
  final DateTime? answeredAt;

  bool get isMinistry => aiRoute == 'referMinistry';

  factory Consultation.fromJson(Map<String, dynamic> j) {
    final cands = (j['ai_candidates'] as List?) ?? const [];
    return Consultation(
      id: j['id'] as String,
      farmerId: j['farmer_id'] as String,
      topic: _parse(ConsultTopic.values, j['topic']),
      question: j['question'] as String,
      status: _parse(ConsultStatus.values, j['status']),
      createdAt: DateTime.parse(j['created_at'] as String),
      cropId: j['crop_id'] as String?,
      wilayatId: j['wilayat_id'] as String?,
      farmContext: Map<String, Object?>.from((j['farm_context'] as Map?) ?? const {}),
      photoPaths: [...?(j['photo_paths'] as List?)?.cast<String>()],
      aiRoute: j['ai_route'] as String?,
      aiReasons: [...?(j['ai_reasons'] as List?)?.cast<String>()],
      suspectedPestId: cands.isEmpty ? null : (cands.first as Map)['pest_id'] as String?,
      trainingConsent: j['training_consent'] as bool? ?? false,
      engineerId: j['engineer_id'] as String?,
      farmerRating: (j['farmer_rating'] as num?)?.toInt(),
      answeredAt: j['answered_at'] == null ? null : DateTime.parse(j['answered_at'] as String),
    );
  }

  Consultation copyWith({
    ConsultStatus? status,
    String? Function()? engineerId,
    int? farmerRating,
    List<String>? photoPaths,
  }) => Consultation(
    id: id,
    farmerId: farmerId,
    topic: topic,
    question: question,
    status: status ?? this.status,
    createdAt: createdAt,
    cropId: cropId,
    wilayatId: wilayatId,
    farmContext: farmContext,
    photoPaths: photoPaths ?? this.photoPaths,
    aiRoute: aiRoute,
    aiReasons: aiReasons,
    suspectedPestId: suspectedPestId,
    trainingConsent: trainingConsent,
    engineerId: engineerId != null ? engineerId() : this.engineerId,
    farmerRating: farmerRating ?? this.farmerRating,
    answeredAt: answeredAt,
  );
}

@immutable
class ConsultMessage {
  const ConsultMessage({required this.id, required this.authorId, required this.body, required this.createdAt});
  final String id, authorId, body;
  final DateTime createdAt;

  factory ConsultMessage.fromJson(Map<String, dynamic> j) => ConsultMessage(
    id: j['id'] as String,
    authorId: j['author_id'] as String,
    body: j['body'] as String,
    createdAt: DateTime.parse(j['created_at'] as String),
  );
}

@immutable
class EngineerProfile {
  const EngineerProfile({
    required this.id,
    required this.fullName,
    this.specialties = const [],
    this.governorateId,
    this.bio,
    this.verified = false,
  });
  final String id, fullName;
  final List<String> specialties;
  final String? governorateId, bio;
  final bool verified;

  factory EngineerProfile.fromJson(Map<String, dynamic> j) => EngineerProfile(
    id: j['id'] as String,
    fullName: j['full_name'] as String,
    specialties: [...?(j['specialties'] as List?)?.cast<String>()],
    governorateId: j['governorate_id'] as String?,
    bio: j['bio'] as String?,
    verified: j['verified'] as bool? ?? false,
  );
}

@immutable
class ConsultPhoto {
  const ConsultPhoto(this.bytes, {this.mime = 'image/jpeg'});
  final Uint8List bytes;
  final String mime;
  String get ext => switch (mime) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    _ => 'jpg',
  };
}

@immutable
class NewConsultation {
  const NewConsultation({
    required this.topic,
    required this.question,
    this.cropId,
    this.wilayatId,
    this.farmContext = const {},
    this.photos = const [],
    this.suspectedPestId,
    this.aiRoute,
    this.aiReasons = const [],
    this.trainingConsent = false,
  });
  final ConsultTopic topic;
  final String question;
  final String? cropId, suspectedPestId, aiRoute;

  /// The farm's wilayat: the only place a confirmed case shows on the
  /// infestation map (4.2).
  final String? wilayatId;
  final Map<String, Object?> farmContext;
  final List<ConsultPhoto> photos;
  final List<String> aiReasons;
  final bool trainingConsent;

  Map<String, Object?> toInsert() => {
    'topic': dbName(topic),
    'question': question.trim(),
    'crop_id': cropId,
    'wilayat_id': ?wilayatId,
    'farm_context': farmContext,
    'ai_route': aiRoute,
    'ai_reasons': aiReasons,
    'ai_candidates': [
      if (suspectedPestId != null) {'pest_id': suspectedPestId, 'source': 'farmer'},
    ],
    'training_consent': trainingConsent,
  };
}

/// Where a new case goes (rule 6). Automatic photo answers stay closed until
/// the 3.2 accuracy gate, so every diagnosis goes to a person; a suspected
/// quarantine pest goes to the Ministry as well.
({String route, List<String> reasons}) consultRoute(ConsultTopic topic, Pest? suspected) {
  if (topic != ConsultTopic.diagnosis) return (route: 'referEngineer', reasons: const []);
  if (suspected?.referral == PestReferral.ministry) {
    return (route: 'referMinistry', reasons: const ['quarantineSuspected']);
  }
  return (
    route: 'referEngineer',
    reasons: ['validationPending', if (suspected?.referral == PestReferral.engineer) 'needsConfirmation'],
  );
}

/// The farm details the engineer needs, so they do not have to ask again.
/// Numbers are copied as the farmer entered them; nothing is computed here.
Map<String, Object?> farmContextOf(FarmRecord f) => {
  'name': f.name,
  'area_m2': f.areaM2.round(),
  'lat': double.parse(f.location.lat.toStringAsFixed(3)),
  'lon': double.parse(f.location.lon.toStringAsFixed(3)),
  'crop_id': f.cropId,
  if (f.plantedOn != null) 'planted_on': f.plantedOn!.toIso8601String().substring(0, 10),
  'irrigation': f.irrigation.name,
  if (f.waterSource != null) 'water_source': f.waterSource!.name,
  if (f.waterEc != null) 'water_ec_dsm': f.waterEc,
  'soil_level': f.soil.level.name,
  if (f.soil.texture != null) 'soil_texture': f.soil.texture!.name,
  if (f.soil.hand != null) 'soil_hand': f.soil.hand!.name,
  if (f.soil.ecDsm != null) 'soil_ec_dsm': f.soil.ecDsm,
  if (f.soil.ph != null) 'soil_ph': f.soil.ph,
  if (f.trees != null) 'trees': f.trees,
  if (f.treeAgeYears != null) 'tree_age_years': f.treeAgeYears,
};

/// One unread notification: which case, and whether it is for the person as
/// the farmer who asked or as an engineer.
class UnreadNote {
  const UnreadNote(this.consultationId, {required this.asFarmer});
  final String consultationId;
  final bool asFarmer;
}

abstract class ConsultRepository {
  String? get userId;

  // Farmer
  Future<List<Consultation>> mine();
  Future<Consultation> open(NewConsultation c);
  Future<void> close(String id, {int? rating});

  // Both sides of a case
  Future<Consultation?> byId(String id);
  Future<List<ConsultMessage>> messages(String id);
  Future<void> send(String id, String body);
  Future<String?> photoUrl(String path);

  // Engineer
  Future<EngineerProfile?> myEngineerProfile();
  Future<void> applyAsEngineer(EngineerProfile p);
  Future<bool> isEngineer();
  Future<List<Consultation>> queue();
  Future<List<Consultation>> assigned();
  Future<void> claim(String id);
  Future<void> release(String id);
  Future<void> confirm(
    String id,
    DiagnosisOutcome outcome, {
    String? pestId,
    String? otherName,
    bool ministryReported = false,
    String? note,
  });

  // Notifications (migration 019): unread items, and marking a case read.
  Future<List<UnreadNote>> unread();
  Future<void> markRead(String consultationId);

  // Admin
  Future<List<EngineerProfile>> engineerApplications();
  Future<void> verifyEngineer(String id, bool verified);
}

class SupabaseConsultRepository implements ConsultRepository {
  SupabaseClient get _c => Supabase.instance.client;
  static const bucket = 'consultation-photos';

  @override
  String? get userId => _c.auth.currentUser?.id;

  List<Consultation> _list(List rows) => [for (final r in rows) Consultation.fromJson(r as Map<String, dynamic>)];

  @override
  Future<List<Consultation>> mine() async =>
      _list(await _c.from('consultations').select().eq('farmer_id', userId!).order('created_at', ascending: false));

  @override
  Future<Consultation> open(NewConsultation c) async {
    final row = await _c.from('consultations').insert(c.toInsert()).select().single();
    var created = Consultation.fromJson(row);
    if (c.photos.isNotEmpty) {
      final paths = <String>[];
      for (var i = 0; i < c.photos.length; i++) {
        final p = c.photos[i];
        final path = '$userId/${created.id}/${i + 1}.${p.ext}';
        await _c.storage.from(bucket).uploadBinary(path, p.bytes, fileOptions: FileOptions(contentType: p.mime));
        paths.add(path);
      }
      await _c.rpc('set_consultation_photos', params: {'p_id': created.id, 'p_paths': paths});
      created = created.copyWith(photoPaths: paths);
    }
    return created;
  }

  @override
  Future<void> close(String id, {int? rating}) =>
      _c.rpc('close_consultation', params: {'p_id': id, 'p_rating': rating});

  @override
  Future<Consultation?> byId(String id) async {
    final row = await _c.from('consultations').select().eq('id', id).maybeSingle();
    return row == null ? null : Consultation.fromJson(row);
  }

  @override
  Future<List<ConsultMessage>> messages(String id) async => [
    for (final r in await _c.from('consultation_messages').select().eq('consultation_id', id).order('created_at'))
      ConsultMessage.fromJson(r),
  ];

  @override
  Future<void> send(String id, String body) =>
      _c.from('consultation_messages').insert({'consultation_id': id, 'body': body.trim()});

  @override
  Future<String?> photoUrl(String path) async {
    try {
      return await _c.storage.from(bucket).createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<EngineerProfile?> myEngineerProfile() async {
    final row = await _c.from('engineer_profiles').select().eq('id', userId!).maybeSingle();
    return row == null ? null : EngineerProfile.fromJson(row);
  }

  @override
  Future<void> applyAsEngineer(EngineerProfile p) => _c.from('engineer_profiles').upsert({
    'id': userId,
    'full_name': p.fullName.trim(),
    'specialties': p.specialties,
    'governorate_id': p.governorateId,
    'bio': p.bio,
  });

  @override
  Future<bool> isEngineer() async => (await _c.rpc('is_engineer')) == true;

  @override
  Future<List<Consultation>> queue() async =>
      _list(await _c.from('consultations').select().eq('status', 'open').order('created_at'));

  @override
  Future<List<Consultation>> assigned() async => _list(
    await _c.from('consultations').select().eq('engineer_id', userId!).neq('status', 'closed').order('created_at'),
  );

  @override
  Future<void> claim(String id) => _c.rpc('claim_consultation', params: {'p_id': id});

  @override
  Future<void> release(String id) => _c.rpc('release_consultation', params: {'p_id': id});

  @override
  Future<void> confirm(
    String id,
    DiagnosisOutcome outcome, {
    String? pestId,
    String? otherName,
    bool ministryReported = false,
    String? note,
  }) => _c.rpc(
    'confirm_diagnosis',
    params: {
      'p_id': id,
      'p_outcome': dbName(outcome),
      'p_pest_id': pestId,
      'p_other_name': otherName,
      'p_ministry_reported': ministryReported,
      'p_note': note,
    },
  );

  @override
  Future<List<UnreadNote>> unread() async => [
    for (final r
        in await _c
            .from('user_notifications')
            .select('consultation_id, as_farmer')
            .eq('user_id', userId!)
            .isFilter('read_at', null)
            .not('consultation_id', 'is', null))
      UnreadNote(r['consultation_id'] as String, asFarmer: r['as_farmer'] == true),
  ];

  @override
  Future<void> markRead(String consultationId) =>
      _c.rpc('mark_notifications_read', params: {'p_consultation': consultationId});

  @override
  Future<List<EngineerProfile>> engineerApplications() async => [
    for (final r in await _c.from('engineer_profiles').select().order('created_at')) EngineerProfile.fromJson(r),
  ];

  @override
  Future<void> verifyEngineer(String id, bool verified) =>
      _c.rpc('verify_engineer', params: {'p_id': id, 'p_verified': verified});
}

final consultRepositoryProvider = Provider<ConsultRepository>((ref) => SupabaseConsultRepository());

/// Bumped after every change so lists refresh.
final consultRefreshProvider = NotifierProvider<_Tick, int>(_Tick.new);

class _Tick extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final myConsultationsProvider = FutureProvider<List<Consultation>>((ref) {
  ref.watch(consultRefreshProvider);
  return ref.watch(consultRepositoryProvider).mine();
});

final consultationProvider = FutureProvider.family<Consultation?, String>((ref, id) {
  ref.watch(consultRefreshProvider);
  return ref.watch(consultRepositoryProvider).byId(id);
});

final consultMessagesProvider = FutureProvider.family<List<ConsultMessage>, String>((ref, id) {
  ref.watch(consultRefreshProvider);
  return ref.watch(consultRepositoryProvider).messages(id);
});

final isEngineerProvider = FutureProvider<bool>((ref) {
  ref.watch(consultRefreshProvider);
  return ref.watch(consultRepositoryProvider).isEngineer();
});

final myEngineerProfileProvider = FutureProvider<EngineerProfile?>((ref) {
  ref.watch(consultRefreshProvider);
  return ref.watch(consultRepositoryProvider).myEngineerProfile();
});

final engineerQueueProvider = FutureProvider<List<Consultation>>((ref) {
  ref.watch(consultRefreshProvider);
  return ref.watch(consultRepositoryProvider).queue();
});

final engineerAssignedProvider = FutureProvider<List<Consultation>>((ref) {
  ref.watch(consultRefreshProvider);
  return ref.watch(consultRepositoryProvider).assigned();
});

/// Unread consultation notifications, refreshed with the consultation lists
/// and every two minutes while something watches it. Empty when signed out.
final unreadNotesProvider = FutureProvider<List<UnreadNote>>((ref) async {
  ref.watch(consultRefreshProvider);
  if (!ref.watch(hasBackendProvider) || ref.watch(accountProvider).asData?.value == null) return const [];
  final timer = Timer(const Duration(minutes: 2), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  try {
    return await ref.watch(consultRepositoryProvider).unread();
  } catch (_) {
    return const [];
  }
});

/// Unread counts: as the farmer (استشاراتي) and as an engineer (لوحة المهندس),
/// and the set of cases with something new.
({int farmer, int engineer, Set<String> cases}) unreadSummary(List<UnreadNote> notes) => (
  farmer: {
    for (final n in notes)
      if (n.asFarmer) n.consultationId,
  }.length,
  engineer: {
    for (final n in notes)
      if (!n.asFarmer) n.consultationId,
  }.length,
  cases: {for (final n in notes) n.consultationId},
);

import 'package:flutter/widgets.dart';

enum KnowledgeStatus {
  draft,
  reviewed,
  published;

  /// Unknown values map to [draft] so they stay hidden.
  static KnowledgeStatus parse(Object? v) => KnowledgeStatus.values
      .firstWhere((e) => e.name == v, orElse: () => KnowledgeStatus.draft);
}

enum CropCategory {
  vegetable('vegetable'),
  fruit('fruit'),
  legume('legume'),
  cereal('cereal'),
  forage('forage'),
  ornamental('ornamental'),
  medicinalAromatic('medicinal_aromatic'),
  tree('tree');

  const CropCategory(this.wire);
  final String wire;

  static CropCategory? tryParse(Object? v) {
    for (final c in values) {
      if (c.wire == v) return c;
    }
    return null;
  }
}

double? _d(Object? v) => (v as num?)?.toDouble();
int? _i(Object? v) => (v as num?)?.toInt();
List<String> _strs(Object? v) =>
    ((v as List?) ?? const []).map((e) => e.toString()).toList();

@immutable
class KnowledgeMeta {
  const KnowledgeMeta({
    required this.status,
    required this.sourceId,
    this.sourcePage,
    this.reviewedBy,
    this.reviewedAt,
  });

  final KnowledgeStatus status;
  final String sourceId;
  final String? sourcePage;
  final String? reviewedBy;
  final String? reviewedAt;

  factory KnowledgeMeta.fromJson(Map<String, dynamic> j) => KnowledgeMeta(
        status: KnowledgeStatus.parse(j['status']),
        sourceId: j['source_id'] as String? ?? '',
        sourcePage: j['source_page'] as String?,
        reviewedBy: j['reviewed_by'] as String?,
        reviewedAt: j['reviewed_at']?.toString(),
      );

  bool get isPublished => status == KnowledgeStatus.published;
}

@immutable
class Source {
  const Source({
    required this.id,
    required this.title,
    required this.publisher,
    this.year,
    this.url,
    this.type,
    this.reliability,
  });

  final String id;
  final String title;
  final String publisher;
  final int? year;
  final String? url;
  final String? type;
  final int? reliability;

  factory Source.fromJson(Map<String, dynamic> j) => Source(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        publisher: j['publisher'] as String? ?? '',
        year: _i(j['year']),
        url: j['url'] as String?,
        type: j['type'] as String?,
        reliability: _i(j['reliability']),
      );
}

/// Governorate or wilayat (parent is null for governorates).
@immutable
class Region {
  const Region({
    required this.id,
    this.parentId,
    required this.nameAr,
    required this.nameEn,
    required this.meta,
  });

  final String id;
  final String? parentId;
  final String nameAr;
  final String nameEn;
  final KnowledgeMeta meta;

  factory Region.fromJson(Map<String, dynamic> j) => Region(
        id: j['id'] as String,
        parentId: j['governorate_id'] as String?,
        nameAr: j['name_ar'] as String? ?? '',
        nameEn: j['name_en'] as String? ?? '',
        meta: KnowledgeMeta.fromJson(j),
      );
}

@immutable
class CropRequirements {
  const CropRequirements({
    this.tMin,
    this.tOptLow,
    this.tOptHigh,
    this.tMax,
    this.chillHoursMin,
    this.eceThreshold,
    this.eceSlope,
    this.phMin,
    this.phMax,
    this.textures = const [],
    this.altMin,
    this.altMax,
    this.seasonDaysMin,
    this.seasonDaysMax,
    required this.meta,
  });

  final double? tMin, tOptLow, tOptHigh, tMax;
  final int? chillHoursMin;
  final double? eceThreshold, eceSlope, phMin, phMax;
  final List<String> textures;
  final int? altMin, altMax, seasonDaysMin, seasonDaysMax;
  final KnowledgeMeta meta;

  factory CropRequirements.fromJson(Map<String, dynamic> j) => CropRequirements(
        tMin: _d(j['t_min']),
        tOptLow: _d(j['t_opt_low']),
        tOptHigh: _d(j['t_opt_high']),
        tMax: _d(j['t_max']),
        chillHoursMin: _i(j['chill_hours_min']),
        eceThreshold: _d(j['ece_threshold']),
        eceSlope: _d(j['ece_slope']),
        phMin: _d(j['ph_min']),
        phMax: _d(j['ph_max']),
        textures: _strs(j['textures']),
        altMin: _i(j['alt_min']),
        altMax: _i(j['alt_max']),
        seasonDaysMin: _i(j['season_days_min']),
        seasonDaysMax: _i(j['season_days_max']),
        meta: KnowledgeMeta.fromJson(j),
      );
}

@immutable
class CropStage {
  const CropStage({
    required this.seq,
    required this.stage,
    required this.durationDays,
    required this.kc,
    required this.meta,
  });

  final int seq;
  final String stage;
  final int durationDays;
  final double kc;
  final KnowledgeMeta meta;

  factory CropStage.fromJson(Map<String, dynamic> j) => CropStage(
        seq: _i(j['seq']) ?? 0,
        stage: j['stage'] as String? ?? '',
        durationDays: _i(j['duration_days']) ?? 0,
        kc: _d(j['kc']) ?? 0,
        meta: KnowledgeMeta.fromJson(j),
      );
}

/// Crop coefficient for one calendar month (perennials; see crop_kc_monthly).
@immutable
class CropKcMonth {
  const CropKcMonth({required this.month, required this.kc, required this.meta});

  /// 1 = January … 12 = December.
  final int month;
  final double kc;
  final KnowledgeMeta meta;

  factory CropKcMonth.fromJson(Map<String, dynamic> j) => CropKcMonth(
        month: _i(j['month']) ?? 0,
        kc: _d(j['kc']) ?? 0,
        meta: KnowledgeMeta.fromJson(j),
      );
}

/// Root depth and depletion fraction p (FAO-56 Table 22; data/crop_water_params.csv).
@immutable
class CropWater {
  const CropWater({
    this.rootDepthMinM,
    this.rootDepthMaxM,
    this.depletionP,
    this.cropHeightMinM,
    this.cropHeightMaxM,
    required this.meta,
  });
  final double? rootDepthMinM, rootDepthMaxM, depletionP;

  /// Mean maximum crop height h (FAO-56 Table 12), for the Kc climate correction.
  final double? cropHeightMinM, cropHeightMaxM;
  final KnowledgeMeta meta;

  factory CropWater.fromJson(Map<String, dynamic> j) => CropWater(
        rootDepthMinM: _d(j['root_depth_min_m']),
        rootDepthMaxM: _d(j['root_depth_max_m']),
        depletionP: _d(j['depletion_p']),
        cropHeightMinM: _d(j['crop_height_min_m']),
        cropHeightMaxM: _d(j['crop_height_max_m']),
        meta: KnowledgeMeta.fromJson(j),
      );
}

/// N, P2O5, K2O taken up per unit of harvest (FAO B16 Tables 28-29).
@immutable
class CropNutrientUptake {
  const CropNutrientUptake({required this.n, required this.p2o5, required this.k2o, required this.unit, required this.basis, required this.meta});
  final double n, p2o5, k2o;

  /// 'kg/t', 'kg/t hay', 'kg/t dry matter' or 'kg/1000 nuts'.
  final String unit;
  final String basis;
  final KnowledgeMeta meta;

  /// Per tonne of fresh harvest: the only unit the target yield (t/ha) matches.
  bool get perFreshTonne => unit == 'kg/t';

  factory CropNutrientUptake.fromJson(Map<String, dynamic> j) => CropNutrientUptake(
        n: _d(j['n_per_unit']) ?? 0,
        p2o5: _d(j['p2o5_per_unit']) ?? 0,
        k2o: _d(j['k2o_per_unit']) ?? 0,
        unit: j['unit'] as String? ?? '',
        basis: j['basis'] as String? ?? '',
        meta: KnowledgeMeta.fromJson(j),
      );
}

/// Grams per tree per year by age (FAO Date palm cultivation, Tables 44-45).
@immutable
class TreeNutrientRate {
  const TreeNutrientRate({required this.ageFrom, this.ageTo, this.n, this.p, this.k, required this.meta});
  final int ageFrom;
  final int? ageTo;
  final double? n, p, k;
  final KnowledgeMeta meta;

  bool covers(int age) => age >= ageFrom && (ageTo == null || age <= ageTo!);

  factory TreeNutrientRate.fromJson(Map<String, dynamic> j) => TreeNutrientRate(
        ageFrom: _i(j['age_from_years']) ?? 0,
        ageTo: _i(j['age_to_years']),
        n: _d(j['n_g_per_tree_year']),
        p: _d(j['p_g_per_tree_year']),
        k: _d(j['k_g_per_tree_year']),
        meta: KnowledgeMeta.fromJson(j),
      );
}

/// One year of Omani area and production (NCSI yearbook Table 5-2).
@immutable
class OmaniProduction {
  const OmaniProduction({required this.year, required this.areaFeddan, required this.productionT});
  final int year;
  final double areaFeddan, productionT;

  factory OmaniProduction.fromJson(Map<String, dynamic> j) => OmaniProduction(
        year: _i(j['year']) ?? 0,
        areaFeddan: _d(j['area_feddan']) ?? 0,
        productionT: _d(j['production_t']) ?? 0,
      );
}

/// A fertilizer grade (FAO B16 Tables 16-18; Ca, S, Mg and Fe from pp. 104, 112).
@immutable
class FertilizerProductInfo {
  const FertilizerProductInfo({required this.id, required this.nameAr, required this.nameEn, required this.n, required this.p2o5, required this.k2o, this.ca = 0, this.s = 0, this.mg = 0, this.fe = 0});
  final String id, nameAr, nameEn;
  final double n, p2o5, k2o, ca, s, mg, fe;

  String localizedName(Locale l) => l.languageCode == 'ar' ? nameAr : nameEn;

  factory FertilizerProductInfo.fromJson(Map<String, dynamic> j) => FertilizerProductInfo(
        id: j['id'] as String,
        nameAr: j['name_ar'] as String? ?? '',
        nameEn: j['name_en'] as String? ?? '',
        n: _d(j['n_pct']) ?? 0,
        p2o5: _d(j['p2o5_pct']) ?? 0,
        k2o: _d(j['k2o_pct']) ?? 0,
        ca: _d(j['ca_pct']) ?? 0,
        s: _d(j['s_pct']) ?? 0,
        mg: _d(j['mg_pct']) ?? 0,
        fe: _d(j['fe_pct']) ?? 0,
      );
}

/// Winter chill a fruit tree needs to break dormancy: hours between 0 and
/// 7.2 °C (data/crop_chill.csv). Kept with its own source, apart from the
/// other requirements.
@immutable
class CropChill {
  const CropChill({required this.hoursMin, this.noteAr, this.noteEn, required this.meta});
  final int hoursMin;
  final String? noteAr, noteEn;
  final KnowledgeMeta meta;

  factory CropChill.fromJson(Map<String, dynamic> j) => CropChill(
        hoursMin: _i(j['chill_hours_min']) ?? 0,
        noteAr: j['note_ar'] as String?,
        noteEn: j['note_en'] as String?,
        meta: KnowledgeMeta.fromJson(j),
      );
}

/// A planting window from an Omani trial or official source (research merge
/// step 2; data/crop_planting_windows.csv). region is a governorate id or
/// 'oman' for the whole country. A window may run over the new year.
@immutable
class CropPlantingWindow {
  const CropPlantingWindow({
    required this.region,
    required this.startMonth,
    required this.startDay,
    required this.endMonth,
    required this.endDay,
    this.noteAr,
    this.noteEn,
    required this.meta,
  });

  final String region;
  final int startMonth, startDay, endMonth, endDay;
  final String? noteAr, noteEn;
  final KnowledgeMeta meta;

  bool get isNational => region == 'oman';

  String? localizedNote(Locale l) => l.languageCode == 'ar' ? noteAr : noteEn;

  factory CropPlantingWindow.fromJson(Map<String, dynamic> j) => CropPlantingWindow(
        region: j['region'] as String? ?? 'oman',
        startMonth: _i(j['start_month']) ?? 1,
        startDay: _i(j['start_day']) ?? 1,
        endMonth: _i(j['end_month']) ?? 1,
        endDay: _i(j['end_day']) ?? 1,
        noteAr: j['note_ar'] as String?,
        noteEn: j['note_en'] as String?,
        meta: KnowledgeMeta.fromJson(j),
      );
}

@immutable
class Crop {
  const Crop({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.scientificName,
    this.categories = const [],
    this.lifecycle,
    this.notesAr,
    this.notesEn,
    this.requirements,
    this.stages = const [],
    this.kcMonthly = const [],
    this.water,
    this.nutrientUptake,
    this.treeRates = const [],
    this.omaniProduction = const [],
    this.pests = const [],
    this.plantingWindows = const [],
    this.chill,
    this.fieldTrialNoteAr,
    this.fieldTrialNoteEn,
    this.needsFieldTrial = false,
    required this.meta,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String? scientificName;
  final List<CropCategory> categories;
  final String? lifecycle;
  final String? notesAr;
  final String? notesEn;
  final CropRequirements? requirements;
  final List<CropStage> stages;

  /// Sorted by month; may cover only some months.
  final List<CropKcMonth> kcMonthly;

  /// Root depth and p; null until FAO-56 values exist for the crop.
  final CropWater? water;

  /// Fertilizer knowledge (PLAN 2.1).
  final CropNutrientUptake? nutrientUptake;
  final List<TreeNutrientRate> treeRates;
  final List<OmaniProduction> omaniProduction;

  /// Pests and diseases of this crop from the closed library (PLAN 3.1).
  final List<CropPestLink> pests;

  /// Sorted by region, then start date (as data/export_snapshot.py does).
  final List<CropPlantingWindow> plantingWindows;

  /// Winter chill need; null when none is recorded.
  final CropChill? chill;

  /// Chill hours the crop needs (0-7.2 °C), from [chill] or, failing that,
  /// the requirements row; null when unknown.
  int? get chillHoursMin => chill?.hoursMin ?? requirements?.chillHoursMin;

  /// Unfamiliar in Oman: shown with «يحتاج تجربة ميدانية» until Omani field
  /// trials are published (SPEC §4; data/crop_field_trials.csv).
  final bool needsFieldTrial;
  final String? fieldTrialNoteAr, fieldTrialNoteEn;
  final KnowledgeMeta meta;

  String localizedName(Locale l) => l.languageCode == 'ar' ? nameAr : nameEn;

  factory Crop.fromJson(Map<String, dynamic> j) {
    final req = j['requirements'];
    final trial = j['field_trial'];
    final water = j['water'];
    final uptake = j['nutrient_uptake'];
    final chill = j['chill'];
    return Crop(
      id: j['id'] as String,
      nameAr: j['name_ar'] as String? ?? '',
      nameEn: j['name_en'] as String? ?? '',
      scientificName: j['scientific_name'] as String?,
      categories: [
        for (final c in (j['categories'] as List? ?? const []))
          ?CropCategory.tryParse(c)
      ],
      lifecycle: j['lifecycle'] as String?,
      notesAr: j['notes_ar'] as String?,
      notesEn: j['notes_en'] as String?,
      requirements: req is Map<String, dynamic> ? CropRequirements.fromJson(req) : null,
      stages: [
        for (final s in (j['stages'] as List? ?? const []))
          CropStage.fromJson(s as Map<String, dynamic>)
      ]..sort((a, b) => a.seq.compareTo(b.seq)),
      kcMonthly: [
        for (final m in (j['kc_monthly'] as List? ?? const []))
          CropKcMonth.fromJson(m as Map<String, dynamic>)
      ]..sort((a, b) => a.month.compareTo(b.month)),
      water: water is Map<String, dynamic> ? CropWater.fromJson(water) : null,
      nutrientUptake: uptake is Map<String, dynamic> ? CropNutrientUptake.fromJson(uptake) : null,
      treeRates: [for (final r in (j['tree_rates'] as List? ?? const [])) TreeNutrientRate.fromJson(r as Map<String, dynamic>)],
      omaniProduction: [
        for (final r in (j['omani_production'] as List? ?? const [])) OmaniProduction.fromJson(r as Map<String, dynamic>)
      ],
      pests: [for (final r in (j['pests'] as List? ?? const [])) CropPestLink.fromJson(r as Map<String, dynamic>)],
      plantingWindows: [
        for (final r in (j['planting_windows'] as List? ?? const []))
          CropPlantingWindow.fromJson(r as Map<String, dynamic>)
      ]..sort((a, b) {
          final c = a.region.compareTo(b.region);
          if (c != 0) return c;
          return (a.startMonth * 100 + a.startDay).compareTo(b.startMonth * 100 + b.startDay);
        }),
      chill: chill is Map<String, dynamic> ? CropChill.fromJson(chill) : null,
      needsFieldTrial: trial is Map,
      fieldTrialNoteAr: trial is Map ? trial['note_ar'] as String? : null,
      fieldTrialNoteEn: trial is Map ? trial['note_en'] as String? : null,
      meta: KnowledgeMeta.fromJson(j),
    );
  }

  Crop copyWith(
          {CropRequirements? Function()? requirements,
          List<CropStage>? stages,
          List<CropKcMonth>? kcMonthly,
          List<CropPestLink>? pests,
          List<CropPlantingWindow>? plantingWindows,
          CropChill? Function()? chill}) =>
      Crop(
        id: id,
        nameAr: nameAr,
        nameEn: nameEn,
        scientificName: scientificName,
        categories: categories,
        lifecycle: lifecycle,
        notesAr: notesAr,
        notesEn: notesEn,
        requirements: requirements != null ? requirements() : this.requirements,
        stages: stages ?? this.stages,
        kcMonthly: kcMonthly ?? this.kcMonthly,
        water: water,
        nutrientUptake: nutrientUptake,
        treeRates: treeRates,
        omaniProduction: omaniProduction,
        pests: pests ?? this.pests,
        plantingWindows: plantingWindows ?? this.plantingWindows,
        chill: chill != null ? chill() : this.chill,
        needsFieldTrial: needsFieldTrial,
        fieldTrialNoteAr: fieldTrialNoteAr,
        fieldTrialNoteEn: fieldTrialNoteEn,
        meta: meta,
      );
}

@immutable
class KnowledgeSnapshot {
  const KnowledgeSnapshot({
    required this.generatedAt,
    required this.sources,
    required this.crops,
    this.governorates = const [],
    this.wilayats = const [],
    this.bannedPesticides = const [],
    this.fertilizerProducts = const [],
    this.pests = const {},
    this.researchLibrary = const [],
    this.practices = const [],
    this.raw,
  });

  final DateTime generatedAt;
  final Map<String, Source> sources;
  final List<Crop> crops;
  final List<Region> governorates;
  final List<Region> wilayats;

  /// Prohibited in Oman (Ministerial Decision 160/2023, List A): never
  /// recommended, whatever the source (owner decision, 11 Dec 2026).
  final List<BannedPesticide> bannedPesticides;

  /// Fertilizer grades (FAO B16 Tables 16-18).
  final List<FertilizerProductInfo> fertilizerProducts;

  /// The closed pest and disease library, by id (PLAN 3.1). Diagnosis may only
  /// name a pest from here.
  final Map<String, Pest> pests;

  /// Further reading the advisor may point to (research merge step 6). A
  /// reference, never a recommendation.
  final List<ResearchPaper> researchLibrary;

  /// Innovative practices (intercropping, rotation, soilless culture...):
  /// qualitative guidance with its source, no quantities.
  final List<InnovativePractice> practices;

  /// The banned entry matching an active ingredient's name or CAS number.
  BannedPesticide? bannedMatch(String activeIngredient) {
    final q = BannedPesticide.norm(activeIngredient);
    if (q.isEmpty) return null;
    return bannedPesticides.where((b) => b.matches(q, activeIngredient.trim())).firstOrNull;
  }

  /// The JSON this snapshot was parsed from (used by the cache to persist it).
  /// Null on filtered copies.
  final Map<String, dynamic>? raw;

  factory KnowledgeSnapshot.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String k, T Function(Map<String, dynamic>) f) =>
        [for (final e in (j[k] as List? ?? const [])) f(e as Map<String, dynamic>)];
    return KnowledgeSnapshot(
      generatedAt: DateTime.tryParse(j['generated_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      sources: {for (final s in list('sources', Source.fromJson)) s.id: s},
      crops: list('crops', Crop.fromJson),
      governorates: list('governorates', Region.fromJson),
      wilayats: list('wilayats', Region.fromJson),
      bannedPesticides: list('banned_pesticides', BannedPesticide.fromJson),
      fertilizerProducts: list('fertilizer_products', FertilizerProductInfo.fromJson),
      pests: {for (final p in list('pests', Pest.fromJson)) p.id: p},
      researchLibrary: list('research_library', ResearchPaper.fromJson),
      practices: list('innovative_practices', InnovativePractice.fromJson),
      raw: j,
    );
  }

  KnowledgeSnapshot withContent({
    required List<Crop> crops,
    required List<Region> governorates,
    required List<Region> wilayats,
    Map<String, Pest>? pests,
    List<ResearchPaper>? researchLibrary,
    List<InnovativePractice>? practices,
  }) =>
      KnowledgeSnapshot(
        generatedAt: generatedAt,
        sources: sources,
        crops: crops,
        governorates: governorates,
        wilayats: wilayats,
        bannedPesticides: bannedPesticides,
        fertilizerProducts: fertilizerProducts,
        pests: pests ?? this.pests,
        researchLibrary: researchLibrary ?? this.researchLibrary,
        practices: practices ?? this.practices,
      );
}

/// A farming practice from data/innovative_practices.csv: what it is, why it
/// helps and what to watch for, in the farmer's language.
@immutable
class InnovativePractice {
  const InnovativePractice({
    required this.id,
    required this.kind,
    required this.titleAr,
    required this.titleEn,
    required this.summaryAr,
    required this.summaryEn,
    required this.meta,
    this.benefitsAr,
    this.benefitsEn,
    this.cautionsAr,
    this.cautionsEn,
    this.cropIds = const [],
  });

  final String id, kind, titleAr, titleEn, summaryAr, summaryEn;
  final String? benefitsAr, benefitsEn, cautionsAr, cautionsEn;

  /// Crops it mentions; empty when it is general.
  final List<String> cropIds;
  final KnowledgeMeta meta;

  String title(String lang) => lang == 'ar' ? titleAr : titleEn;
  String summary(String lang) => lang == 'ar' ? summaryAr : summaryEn;
  String? benefits(String lang) => lang == 'ar' ? benefitsAr : benefitsEn;
  String? cautions(String lang) => lang == 'ar' ? cautionsAr : cautionsEn;

  factory InnovativePractice.fromJson(Map<String, dynamic> j) {
    String? t(String k) {
      final v = j[k]?.toString().trim();
      return v == null || v.isEmpty ? null : v;
    }

    return InnovativePractice(
      id: j['id'] as String,
      kind: t('kind') ?? '',
      titleAr: t('title_ar') ?? '',
      titleEn: t('title_en') ?? '',
      summaryAr: t('summary_ar') ?? '',
      summaryEn: t('summary_en') ?? '',
      benefitsAr: t('benefits_ar'),
      benefitsEn: t('benefits_en'),
      cautionsAr: t('cautions_ar'),
      cautionsEn: t('cautions_en'),
      cropIds: [for (final c in (t('crop_ids') ?? '').split(';')) if (c.trim().isNotEmpty) c.trim()],
      meta: KnowledgeMeta.fromJson(j),
    );
  }
}

/// A paper or dataset in the research library (data/research_library.csv).
@immutable
class ResearchPaper {
  const ResearchPaper({
    required this.id,
    required this.title,
    required this.meta,
    this.authors,
    this.year,
    this.journal,
    this.doi,
    this.url,
    this.topicAr,
    this.cropIds = const [],
    this.countryAr,
    this.openAccess,
    this.noteAr,
  });

  final String id, title;
  final String? authors, journal, doi, url, topicAr, countryAr, openAccess, noteAr;
  final int? year;

  /// Crops the paper is about; empty when it is general.
  final List<String> cropIds;
  final KnowledgeMeta meta;

  /// Where to read it: the DOI resolver when there is a DOI, else the URL.
  String? get link => doi != null ? 'https://doi.org/$doi' : url;

  factory ResearchPaper.fromJson(Map<String, dynamic> j) {
    String? t(String k) {
      final v = j[k]?.toString().trim();
      return v == null || v.isEmpty ? null : v;
    }

    return ResearchPaper(
      id: j['id'] as String,
      title: j['title'] as String? ?? '',
      authors: t('authors'),
      year: (j['year'] as num?)?.toInt(),
      journal: t('journal'),
      doi: t('doi'),
      url: t('url'),
      topicAr: t('topic_ar'),
      cropIds: [for (final c in (t('crop_ids') ?? '').split(';')) if (c.trim().isNotEmpty) c.trim()],
      countryAr: t('country_ar'),
      openAccess: t('open_access'),
      noteAr: t('note_ar'),
      meta: KnowledgeMeta.fromJson(j),
    );
  }
}

class BannedPesticide {
  BannedPesticide({required this.commonName, this.useAr, this.useCodes, this.tradeExamples, this.casRn});
  final String commonName;
  final String? useAr, useCodes, tradeExamples, casRn;

  /// Lower-case letters and digits only, so "Endosulfan" and "endo-sulfan" meet.
  static String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  /// Every name the decision gives (the main one and those in brackets), and
  /// every CAS number.
  late final Set<String> _names = {
    for (final part in commonName.split(RegExp(r'[\[\]()]'))) if (norm(part).length >= 3) norm(part),
  };
  late final Set<String> _cas = {...RegExp(r'\d{2,7}-\d{2}-\d').allMatches(casRn ?? '').map((m) => m[0]!)};

  bool matches(String normalized, String raw) => _names.contains(normalized) || _cas.contains(raw);

  factory BannedPesticide.fromJson(Map<String, dynamic> j) => BannedPesticide(
        commonName: j['common_name'] as String? ?? '',
        useAr: j['use_ar'] as String?,
        useCodes: j['use_codes'] as String?,
        tradeExamples: j['trade_examples'] as String?,
        casRn: j['cas_rn'] as String?,
      );
}

enum PestKind { insect, mite, fungus, oomycete, bacterium, phytoplasma, virus, nematode }

/// Who must see the case before any pesticide is suggested (CLAUDE.md rule 6).
enum PestReferral {
  /// An engineer or a lab must confirm.
  engineer,

  /// Report to the Ministry (quarantine pest or national programme).
  ministry,
}

@immutable
class Pest {
  const Pest({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.scientificName,
    required this.kind,
    this.referral,
    this.referralReasonAr,
    this.referralReasonEn,
    this.symptomsAr,
    this.symptomsEn,
    this.preventionAr,
    this.preventionEn,
    required this.meta,
  });

  final String id, nameAr, nameEn;
  final String? scientificName;
  final PestKind kind;
  final PestReferral? referral;
  final String? referralReasonAr, referralReasonEn, symptomsAr, symptomsEn, preventionAr, preventionEn;
  final KnowledgeMeta meta;

  bool _ar(Locale l) => l.languageCode == 'ar';
  String name(Locale l) => _ar(l) ? nameAr : nameEn;
  String? symptoms(Locale l) => _ar(l) ? symptomsAr : symptomsEn;
  String? prevention(Locale l) => _ar(l) ? preventionAr : preventionEn;
  String? referralReason(Locale l) => _ar(l) ? referralReasonAr : referralReasonEn;

  factory Pest.fromJson(Map<String, dynamic> j) => Pest(
        id: j['id'] as String,
        nameAr: j['name_ar'] as String? ?? '',
        nameEn: j['name_en'] as String? ?? '',
        scientificName: j['scientific_name'] as String?,
        kind: PestKind.values.firstWhere((k) => k.name == j['kind'], orElse: () => PestKind.insect),
        referral: PestReferral.values.where((r) => r.name == j['referral']).firstOrNull,
        referralReasonAr: j['referral_reason_ar'] as String?,
        referralReasonEn: j['referral_reason_en'] as String?,
        symptomsAr: j['symptoms_ar'] as String?,
        symptomsEn: j['symptoms_en'] as String?,
        preventionAr: j['prevention_ar'] as String?,
        preventionEn: j['prevention_en'] as String?,
        meta: KnowledgeMeta.fromJson(j),
      );
}

/// A pest of one crop: the part it attacks and, when a source gives it for
/// Oman, the months it is active (the seasonal calendar).
@immutable
class CropPestLink {
  const CropPestLink({
    required this.pestId,
    this.partsAr,
    this.partsEn,
    this.activeMonths = const [],
    this.monthsNoteAr,
    this.monthsNoteEn,
    required this.meta,
  });

  final String pestId;
  final String? partsAr, partsEn, monthsNoteAr, monthsNoteEn;

  /// 1..12; empty when no Omani source gives the season.
  final List<int> activeMonths;
  final KnowledgeMeta meta;

  bool activeIn(int month) => activeMonths.contains(month);
  String? parts(Locale l) => l.languageCode == 'ar' ? partsAr : partsEn;
  String? monthsNote(Locale l) => l.languageCode == 'ar' ? monthsNoteAr : monthsNoteEn;

  factory CropPestLink.fromJson(Map<String, dynamic> j) => CropPestLink(
        pestId: j['pest_id'] as String,
        partsAr: j['parts_ar'] as String?,
        partsEn: j['parts_en'] as String?,
        activeMonths: [for (final m in (j['active_months'] as List? ?? const [])) (m as num).toInt()],
        monthsNoteAr: j['months_note_ar'] as String?,
        monthsNoteEn: j['months_note_en'] as String?,
        meta: KnowledgeMeta.fromJson(j),
      );
}

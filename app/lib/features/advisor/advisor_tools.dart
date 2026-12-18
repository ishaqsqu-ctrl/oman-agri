import 'package:calc_engine/calc_engine.dart' show PlannedIrrigation;
import 'package:oman_agri/core/arabic_normalize.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/fertilizer/fertilizer_plan.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/journey/irrigation_schedule.dart';

/// The fertilizer provider's result, as the advisor needs it.
typedef FertilizerResult = ({FertilizerPlan? plan, NoPlanReason? reason});

/// Runs the advisor's tools on the phone (PLAN 3.3). The model only asks;
/// every number comes from the tested calculation engine through the same
/// providers the farm screens use (CLAUDE.md rule 1), and every library
/// entry carries its source and whether a specialist has reviewed it.
class AdvisorToolbox {
  AdvisorToolbox({required this.snapshot, required this.farms, required this.irrigation, required this.fertilizer});

  final KnowledgeSnapshot snapshot;
  final List<FarmRecord> farms;
  final Future<FarmSchedule> Function(String farmId) irrigation;
  final Future<FertilizerResult> Function(String farmId) fertilizer;

  static const maxIrrigations = 7;
  static const maxDoses = 6;
  static const maxHits = 8;
  static const maxPapers = 3;

  /// Runs [name] with [input]. Unknown tools and bad input come back as an
  /// `error` field, never as an exception, so the model can recover.
  Future<Map<String, Object?>> run(String name, Map<String, Object?> input) async {
    try {
      return switch (name) {
        'search_library' => _search(input['query'] as String? ?? '', input['crop_id'] as String?),
        'crop_info' => _crop(input['crop_id'] as String? ?? ''),
        'pest_info' => _pest(input['pest_id'] as String? ?? ''),
        'list_farms' => _farms(),
        'irrigation_plan' => await _irrigation(input['farm_id'] as String? ?? ''),
        'fertilizer_plan' => await _fertilizer(input['farm_id'] as String? ?? ''),
        'check_pesticide' => _pesticide(input['name'] as String? ?? ''),
        'refer_to_engineer' => {'shown_to_farmer': true},
        _ => {'error': 'unknown_tool'},
      };
    } catch (_) {
      return {'error': 'tool_failed'};
    }
  }

  Map<String, Object?> _source(KnowledgeMeta m) {
    final s = snapshot.sources[m.sourceId];
    return {
      'title': s?.title ?? m.sourceId,
      'publisher': ?s?.publisher,
      'year': ?s?.year,
      'page_or_table': ?m.sourcePage,
    };
  }

  bool _draft(KnowledgeMeta m) => !m.isPublished;

  Crop? _cropById(String id) => snapshot.crops.where((c) => c.id == id).firstOrNull;

  Map<String, Object?> _search(String query, String? cropId) {
    final words = normalizeArabic(query).split(' ').where((w) => w.length >= 2).toList();
    if (words.isEmpty) return {'results': <Object>[], 'note': 'empty_query'};
    int score(List<String?> fields) {
      final text = normalizeArabic(fields.whereType<String>().join(' '));
      return words.where(text.contains).length;
    }

    final hits = <({int score, Map<String, Object?> item})>[];
    final crop = cropId == null ? null : _cropById(cropId);
    if (crop == null) {
      for (final c in snapshot.crops) {
        final sc = score([c.nameAr, c.nameEn, c.scientificName, c.notesAr, c.notesEn]);
        if (sc > 0) {
          hits.add((
            score: sc,
            item: {
              'type': 'crop',
              'id': c.id,
              'name_ar': c.nameAr,
              'name_en': c.nameEn,
              'needs_review': _draft(c.meta),
              'source': _source(c.meta),
            },
          ));
        }
      }
    }
    final pestIds = crop == null ? snapshot.pests.keys : crop.pests.map((l) => l.pestId);
    for (final id in pestIds) {
      final p = snapshot.pests[id];
      if (p == null) continue;
      final sc = score([p.nameAr, p.nameEn, p.scientificName, p.symptomsAr, p.symptomsEn, p.kind.name]);
      if (sc > 0) {
        hits.add((
          score: sc,
          item: {
            'type': 'pest',
            'id': p.id,
            'name_ar': p.nameAr,
            'name_en': p.nameEn,
            'kind': p.kind.name,
            'referral': ?p.referral?.name,
            'needs_review': _draft(p.meta),
            'source': _source(p.meta),
          },
        ));
      }
    }
    for (final f in snapshot.fertilizerProducts) {
      final sc = score([f.nameAr, f.nameEn]);
      if (sc > 0) {
        hits.add((
          score: sc,
          item: {
            'type': 'fertilizer_product',
            'id': f.id,
            'name_ar': f.nameAr,
            'name_en': f.nameEn,
            'n_pct': f.n,
            'p2o5_pct': f.p2o5,
            'k2o_pct': f.k2o,
            if (f.ca > 0) 'ca_pct': f.ca,
            if (f.s > 0) 's_pct': f.s,
            if (f.mg > 0) 'mg_pct': f.mg,
            if (f.fe > 0) 'fe_pct': f.fe,
          },
        ));
      }
    }
    // Research papers come last: further reading for the farmer, not an
    // answer (research merge step 6). At most [maxPapers].
    final papers = <({int score, Map<String, Object?> item})>[];
    for (final r in snapshot.researchLibrary) {
      if (crop != null && r.cropIds.isNotEmpty && !r.cropIds.contains(crop.id)) continue;
      final cropNames = [
        for (final c in r.cropIds.map(_cropById).nonNulls) ...[c.nameAr, c.nameEn],
      ];
      final sc = score([r.title, r.authors, r.journal, r.topicAr, r.noteAr, r.countryAr, ...cropNames]);
      if (sc > 0) {
        papers.add((
          score: sc,
          item: {
            'type': 'research_paper',
            'use': 'further_reading_not_a_recommendation',
            'id': r.id,
            'title': r.title,
            'authors': ?r.authors,
            'year': ?r.year,
            'journal': ?r.journal,
            'link': ?r.link,
            'open_access': ?r.openAccess,
            'note_ar': ?r.noteAr,
            'needs_review': _draft(r.meta),
          },
        ));
      }
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    papers.sort((a, b) => b.score.compareTo(a.score));
    return {
      'results': [
        for (final h in hits.take(maxHits)) h.item,
        for (final h in papers.take(maxPapers)) h.item,
      ],
    };
  }

  Map<String, Object?> _crop(String id) {
    final c = _cropById(id);
    if (c == null) return {'error': 'not_found'};
    final r = c.requirements;
    return {
      'id': c.id,
      'name_ar': c.nameAr,
      'name_en': c.nameEn,
      'scientific_name': ?c.scientificName,
      'notes_ar': ?c.notesAr,
      'needs_review': _draft(c.meta),
      'source': _source(c.meta),
      if (r != null)
        'requirements': {
          'temperature_c': {'min': r.tMin, 'optimum_low': r.tOptLow, 'optimum_high': r.tOptHigh, 'max': r.tMax},
          'soil_salinity_no_yield_loss_up_to_ds_m': r.eceThreshold,
          'yield_loss_pct_per_ds_m_above': r.eceSlope,
          'ph': {'min': r.phMin, 'max': r.phMax},
          'soils': r.textures,
          'season_days': {'min': r.seasonDaysMin, 'max': r.seasonDaysMax},
          'needs_review': _draft(r.meta),
          'source': _source(r.meta),
        },
      'growth_stages': [
        for (final s in c.stages) {'stage': s.stage, 'days': s.durationDays},
      ],
      'needs_field_trial_in_oman': c.needsFieldTrial,
      'pests': [
        for (final l in c.pests)
          if (snapshot.pests[l.pestId] case final p?)
            {
              'pest_id': p.id,
              'name_ar': p.nameAr,
              'name_en': p.nameEn,
              'active_months': l.activeMonths,
              'parts_ar': ?l.partsAr,
            },
      ],
    };
  }

  Map<String, Object?> _pest(String id) {
    final p = snapshot.pests[id];
    if (p == null) return {'error': 'not_found'};
    return {
      'id': p.id,
      'name_ar': p.nameAr,
      'name_en': p.nameEn,
      'scientific_name': ?p.scientificName,
      'kind': p.kind.name,
      'referral': ?p.referral?.name,
      'referral_reason_ar': ?p.referralReasonAr,
      'signs_ar': ?p.symptomsAr,
      'signs_en': ?p.symptomsEn,
      'non_chemical_prevention_ar': ?p.preventionAr,
      'non_chemical_prevention_en': ?p.preventionEn,
      'crops': [
        for (final c in snapshot.crops)
          for (final l in c.pests)
            if (l.pestId == p.id) {'crop_id': c.id, 'name_ar': c.nameAr, 'active_months': l.activeMonths},
      ],
      'needs_review': _draft(p.meta),
      'source': _source(p.meta),
    };
  }

  /// What the farmer entered, without the farm's exact position or outline.
  Map<String, Object?> _farms() => {
    'farms': [
      for (final f in farms)
        {
          'id': f.id,
          'name': f.name,
          'crop_id': ?f.cropId,
          'crop_name_ar': ?(f.cropId == null ? null : _cropById(f.cropId!)?.nameAr),
          'area_m2': f.areaM2.round(),
          'planted_on': ?f.plantedOn?.toIso8601String().substring(0, 10),
          'irrigation': f.irrigation.name,
          'water_source': ?f.waterSource?.name,
          'water_salinity_ds_m': ?f.waterEc,
          'system_flow_l_per_h': ?f.systemFlowLph,
          'trees': ?f.trees,
          'tree_age_years': ?f.treeAgeYears,
          'soil': f.soil.toJson(),
        },
    ],
  };

  FarmRecord? _farm(String id) => farms.where((f) => f.id == id).firstOrNull;

  Future<Map<String, Object?>> _irrigation(String farmId) async {
    if (_farm(farmId) == null) return {'error': 'farm_not_found'};
    return switch (await irrigation(farmId)) {
      NoCrop() => {'error': 'missing_data', 'missing': 'crop'},
      NoWaterData() => {'error': 'missing_data', 'missing': 'location_or_weather'},
      Planned(:final items) => {
        'unit_note': 'litres are for the whole plot; minutes are pump time at the farmer-entered flow',
        'irrigations': [for (final p in items.take(maxIrrigations)) _irr(p)],
      },
    };
  }

  Map<String, Object?> _irr(PlannedIrrigation p) => {
    'date': p.date.toIso8601String().substring(0, 10),
    'litres': p.litres.round(),
    'pump_minutes': ?p.minutes?.round(),
    if (p.minutes == null) 'pump_minutes_missing': 'system flow not entered',
    'covers_days': p.coversDays,
    'split_in_two': p.splitInTwo,
    'confidence': p.confidence.name,
  };

  Future<Map<String, Object?>> _fertilizer(String farmId) async {
    if (_farm(farmId) == null) return {'error': 'farm_not_found'};
    final r = await fertilizer(farmId);
    final plan = r.plan;
    if (plan == null) return {'error': 'missing_data', 'missing': (r.reason ?? NoPlanReason.noCrop).name};
    String productName(String id) => snapshot.fertilizerProducts.where((p) => p.id == id).firstOrNull?.nameAr ?? id;
    return {
      'method': plan.method.name,
      'unit_note': 'kilograms of product for the whole plot',
      'yield_is_omani_average': plan.yieldIsOmaniAverage,
      'doses': [
        for (final d in plan.doses.take(maxDoses))
          {
            'date': d.date.toIso8601String().substring(0, 10),
            'products': [
              for (final p in d.products) {'product': productName(p.product.id), 'kg': (p.kg * 10).round() / 10},
            ],
            if (d.tankWarnings.isNotEmpty) 'tank_warnings': d.tankWarnings,
          },
      ],
    };
  }

  Map<String, Object?> _pesticide(String name) {
    final b = snapshot.bannedMatch(name);
    if (b == null) {
      return {
        'banned': false,
        'note': 'not on list A of Ministerial Decision 160/2023; dose and pre-harvest interval from the label only',
      };
    }
    return {
      'banned': true,
      'common_name': b.commonName,
      'use_ar': ?b.useAr,
      'decision': 'Ministerial Decision 160/2023, list A',
    };
  }
}

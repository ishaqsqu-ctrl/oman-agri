import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/farm/farm_location.dart';
import 'package:oman_agri/features/farm/farm_location_ui.dart';

/// The Omani durur farming count (Al-Muwaiti 2012, «الحساب المأثور في مواسم الدرور»):
/// the year in four "hundreds" of ten-day darrs, with the farm work of each.
/// Built by data/durur/build.py.
enum DururRegion { batinah, interior }

@immutable
class Darr {
  const Darr({
    required this.region,
    required this.hundredId,
    required this.hundredAr,
    required this.darr,
    required this.darrAr,
    required this.month,
    required this.day,
    required this.text,
  });
  final DururRegion region;
  final String hundredId, hundredAr, darrAr, text;
  final int darr, month, day;

  /// «الثلاثين من مائة الزراعة».
  String get nameAr => '$darrAr من $hundredAr';

  factory Darr.fromJson(Map<String, dynamic> j) => Darr(
        region: j['region'] == 'interior' ? DururRegion.interior : DururRegion.batinah,
        hundredId: j['hundred'] as String,
        hundredAr: j['hundred_ar'] as String,
        darr: (j['darr'] as num).toInt(),
        darrAr: j['darr_ar'] as String,
        month: (j['start_month'] as num).toInt(),
        day: (j['start_day'] as num).toInt(),
        text: j['text_ar'] as String,
      );
}

final dururProvider = FutureProvider<List<Darr>>((ref) async {
  try {
    final j = jsonDecode(await rootBundle.loadString('assets/seed/durur.json')) as Map<String, dynamic>;
    return [for (final p in j['periods'] as List) Darr.fromJson(p as Map<String, dynamic>)];
  } catch (_) {
    return const [];
  }
});

/// The darr a date falls in for [region], with the date it started and the next one.
({Darr current, DateTime start, Darr next, DateTime nextStart})? darrOn(
    List<Darr> all, DururRegion region, DateTime date) {
  final list = [for (final d in all) if (d.region == region) d];
  if (list.isEmpty) return null;
  final day = DateTime(date.year, date.month, date.day);
  DateTime startIn(Darr d, int year) => DateTime(year, d.month, d.day);
  // Candidates this year and last year; the latest start on or before the date wins.
  (Darr, DateTime)? best;
  for (final y in [date.year - 1, date.year]) {
    for (final d in list) {
      final s = startIn(d, y);
      if (!s.isAfter(day) && (best == null || s.isAfter(best.$2))) best = (d, s);
    }
  }
  final (cur, start) = best!;
  (Darr, DateTime)? next;
  for (final y in [date.year, date.year + 1]) {
    for (final d in list) {
      final s = startIn(d, y);
      if (s.isAfter(day) && (next == null || s.isBefore(next.$2))) next = (d, s);
    }
  }
  return (current: cur, start: start, next: next!.$1, nextStart: next.$2);
}

/// Wilayats the book counts with the interior (Dakhiliyah, Dhahirah, and these Batinah wilayats).
const _interiorWilayats = {'ar_rustaq', 'al_awabi', 'nakhal', 'wadi_al_maawil'};
const _interiorGovs = {'dakhiliyah', 'dhahirah'};
const _batinahGovs = {'muscat', 'batinah_north', 'batinah_south'};

/// The farm's count, or null when the book does not cover its governorate.
DururRegion? dururRegionFor(String? wilayatId, String? governorateId) {
  if (wilayatId != null && _interiorWilayats.contains(wilayatId)) return DururRegion.interior;
  if (governorateId == null) return null;
  if (_interiorGovs.contains(governorateId)) return DururRegion.interior;
  if (_batinahGovs.contains(governorateId)) return DururRegion.batinah;
  return null;
}

/// The farm's region as the book defines it: null if no location or an area the book does not cover.
final farmDururRegionProvider = Provider<DururRegion?>((ref) {
  final place = ref.watch(farmPlaceProvider);
  if (ref.watch(farmLocationProvider) == null || place == null) return null;
  final gov = (ref.watch(knowledgeProvider).asData?.value.wilayats ?? const [])
      .where((w) => w.id == place.id)
      .firstOrNull
      ?.parentId;
  return dururRegionFor(place.id, gov);
});

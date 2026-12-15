import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/auth.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/features/farm/farm_location.dart' show nearestWilayat;
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/map/map_labels.dart' show placeNamesProvider;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Confirmed cases of one pest in one wilayat (4.2). Counted on the server
/// from engineer-confirmed diagnoses; nothing personal comes with it.
@immutable
class PestCount {
  const PestCount({
    required this.wilayatId,
    required this.pestId,
    this.nameAr,
    this.nameEn,
    required this.cases,
    required this.lastSeen,
  });
  final String wilayatId, pestId;
  final String? nameAr, nameEn;
  final int cases;
  final DateTime lastSeen;

  String name(Locale l) => (l.languageCode == 'ar' ? nameAr : nameEn) ?? nameAr ?? nameEn ?? pestId;

  Map<String, dynamic> toJson() => {
    'wilayat_id': wilayatId,
    'pest_id': pestId,
    'pest_name_ar': nameAr,
    'pest_name_en': nameEn,
    'cases': cases,
    'last_seen': lastSeen.toIso8601String().substring(0, 10),
  };

  static PestCount? tryParse(Object? j) {
    if (j is! Map) return null;
    final w = j['wilayat_id'], p = j['pest_id'], n = j['cases'], d = DateTime.tryParse('${j['last_seen']}');
    if (w is! String || p is! String || n is! num || d == null) return null;
    return PestCount(
      wilayatId: w,
      pestId: p,
      nameAr: j['pest_name_ar'] as String?,
      nameEn: j['pest_name_en'] as String?,
      cases: n.toInt(),
      lastSeen: d,
    );
  }
}

/// The map for a period, and whether it is the copy kept on the phone.
@immutable
class PestMapData {
  const PestMapData(this.rows, {required this.fetchedAt, this.offline = false});
  final List<PestCount> rows;
  final DateTime fetchedAt;
  final bool offline;

  /// Wilayats with cases, most cases first.
  List<(String wilayatId, List<PestCount> pests)> byWilayat() {
    final m = <String, List<PestCount>>{};
    for (final r in rows) {
      (m[r.wilayatId] ??= []).add(r);
    }
    int total(List<PestCount> l) => l.fold(0, (a, r) => a + r.cases);
    final out = [for (final e in m.entries) (e.key, e.value..sort((a, b) => b.cases.compareTo(a.cases)))];
    out.sort((a, b) {
      final c = total(b.$2).compareTo(total(a.$2));
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    return out;
  }
}

abstract class PestMapRepository {
  Future<List<PestCount>> fetch(int days);

  /// Alerts the server sent this user about their wilayat (signed in only).
  Future<int> unreadAlerts();
  Future<void> markAlertsRead();
}

class SupabasePestMapRepository implements PestMapRepository {
  SupabaseClient get _c => Supabase.instance.client;

  @override
  Future<List<PestCount>> fetch(int days) async {
    final rows = await _c.rpc('pest_map', params: {'p_days': days}) as List;
    return [for (final r in rows) ?PestCount.tryParse(r)];
  }

  @override
  Future<int> unreadAlerts() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) return 0;
    final rows = await _c
        .from('user_notifications')
        .select('id')
        .eq('user_id', uid)
        .eq('kind', 'pest_nearby')
        .isFilter('read_at', null);
    return rows.length;
  }

  @override
  Future<void> markAlertsRead() async {
    if (_c.auth.currentUser == null) return;
    await _c.rpc('mark_pest_alerts_read');
  }
}

final pestMapRepositoryProvider = Provider<PestMapRepository?>(
  (ref) => hasBackend ? SupabasePestMapRepository() : null,
);

/// Periods the farmer can choose, in days.
const pestMapPeriods = [7, 30, 90];

String pestMapPrefKey(int days) => 'pest_map.v1.$days';

/// The map for the last [days] days: from the server, else the last copy
/// kept on the phone (offline), else empty.
final pestMapProvider = FutureProvider.family<PestMapData, int>((ref, days) async {
  final prefs = ref.read(sharedPreferencesProvider);
  final repo = ref.watch(pestMapRepositoryProvider);
  if (repo != null) {
    try {
      final rows = await repo.fetch(days);
      final now = DateTime.now();
      await prefs.setString(
        pestMapPrefKey(days),
        jsonEncode({
          'at': now.toIso8601String(),
          'rows': [for (final r in rows) r.toJson()],
        }),
      );
      return PestMapData(rows, fetchedAt: now);
    } catch (_) {}
  }
  try {
    final j = jsonDecode(prefs.getString(pestMapPrefKey(days)) ?? '') as Map;
    return PestMapData(
      [for (final r in j['rows'] as List) ?PestCount.tryParse(r)],
      fetchedAt: DateTime.parse(j['at'] as String),
      offline: true,
    );
  } catch (_) {
    return PestMapData(const [], fetchedAt: DateTime.now(), offline: true);
  }
});

/// The wilayats of the farmer's farms (nearest wilayat centre to each farm).
final myWilayatsProvider = FutureProvider<Set<String>>((ref) async {
  final farms = ref.watch(farmRecordsProvider);
  if (farms.isEmpty) return const {};
  final places = await ref.watch(placeNamesProvider.future);
  return {for (final f in farms) ?nearestWilayat(places, f.location.lat, f.location.lon)?.id};
});

/// Confirmed cases in the farmer's wilayats this week: the home alert.
final nearbyThisWeekProvider = FutureProvider<List<PestCount>>((ref) async {
  final mine = await ref.watch(myWilayatsProvider.future);
  if (mine.isEmpty) return const [];
  final week = await ref.watch(pestMapProvider(7).future);
  return [
    for (final r in week.rows)
      if (mine.contains(r.wilayatId)) r,
  ];
});

/// Unread "in your wilayat" alerts, for a dot on the entry.
final pestAlertsUnreadProvider = FutureProvider<int>((ref) async {
  ref.watch(accountProvider);
  final repo = ref.watch(pestMapRepositoryProvider);
  if (repo == null) return 0;
  try {
    return await repo.unreadAlerts();
  } catch (_) {
    return 0;
  }
});

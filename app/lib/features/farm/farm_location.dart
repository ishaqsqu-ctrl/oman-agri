import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/map/map_data.dart';
import 'package:oman_agri/features/map/map_labels.dart';
import 'package:oman_agri/features/map/suitability.dart';

/// Where the farm is: every local answer in the app (what to plant, when,
/// soil, salinity) starts here. Kept on the device.
@immutable
class FarmLocation {
  const FarmLocation({required this.lat, required this.lon, this.placeId});
  final double lat, lon;

  /// The nearest named wilayat (place_names.json), for display.
  final String? placeId;

  Map<String, dynamic> toJson() => {'lat': lat, 'lon': lon, 'place': ?placeId};

  static FarmLocation? tryParse(Object? j) {
    if (j is! Map || j['lat'] is! num || j['lon'] is! num) return null;
    return FarmLocation(
        lat: (j['lat'] as num).toDouble(), lon: (j['lon'] as num).toDouble(), placeId: j['place'] as String?);
  }
}

const farmLocationPrefKey = 'farm.location.v1';

final farmLocationProvider = NotifierProvider<FarmLocationController, FarmLocation?>(FarmLocationController.new);

class FarmLocationController extends Notifier<FarmLocation?> {
  @override
  FarmLocation? build() {
    final raw = ref.read(sharedPreferencesProvider).getString(farmLocationPrefKey);
    if (raw == null) return null;
    try {
      return FarmLocation.tryParse(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> set(FarmLocation l) async {
    state = l;
    await ref.read(sharedPreferencesProvider).setString(farmLocationPrefKey, jsonEncode(l.toJson()));
  }
}

/// The nearest wilayat to a point (planar distance is fine at Oman's scale).
PlaceName? nearestWilayat(List<PlaceName> names, double lat, double lon) {
  PlaceName? best;
  var bd = double.infinity;
  final k = math.cos(lat * math.pi / 180);
  for (final p in names) {
    if (!p.isWilayat) continue;
    final d = math.pow((p.lat - lat), 2) + math.pow((p.lon - lon) * k, 2);
    if (d < bd) (best, bd) = (p, d.toDouble());
  }
  return best;
}

/// The environment cell under the farm, once the map data has loaded.
final farmCellProvider = Provider<EnvCell?>((ref) {
  final loc = ref.watch(farmLocationProvider);
  final data = ref.watch(mapDataProvider).asData?.value;
  if (loc == null || data == null) return null;
  return data.cellAt(loc.lat, loc.lon);
});

@immutable
class CropFit {
  const CropFit(this.crop, this.klass);
  final Crop crop;
  final SuitClass klass;
}

/// Crops ranked by the temperature model for planting in [month] at the farm.
final plantNowProvider = Provider.family<List<CropFit>, int>((ref, month) {
  final cell = ref.watch(farmCellProvider);
  final crops = ref.watch(knowledgeProvider).asData?.value.crops ?? const <Crop>[];
  if (cell == null) return const [];
  final out = <CropFit>[];
  for (final c in crops) {
    final r = c.requirements;
    if (r == null) continue;
    final s = suitabilityOf(r, cell, plantMonth: month);
    if (s != null && s.isGood) out.add(CropFit(c, s.klass));
  }
  out.sort((a, b) => a.klass.index.compareTo(b.klass.index));
  return out;
});

/// A crop's class for each planting month (1..12) at the farm; null without a location.
final cropYearProvider = Provider.family<List<SuitClass>?, String>((ref, cropId) {
  final cell = ref.watch(farmCellProvider);
  final crop = (ref.watch(knowledgeProvider).asData?.value.crops ?? const <Crop>[])
      .where((c) => c.id == cropId)
      .firstOrNull;
  final r = crop?.requirements;
  if (cell == null || r == null || r.tMin == null) return null;
  return [for (var m = 1; m <= 12; m++) suitabilityOf(r, cell, plantMonth: m)?.klass ?? SuitClass.n];
});

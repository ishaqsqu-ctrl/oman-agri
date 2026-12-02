import 'package:calc_engine/calc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/season.dart';
import 'package:oman_agri/features/map/suitability.dart' show EnvCell;

/// The first figure the farmer sees at the end of the journey: today's water
/// for the whole plot, from the calc engine. Until the weather layer (PLAN
/// 1.6) arrives, ET0 comes from the place's monthly mean temperatures by
/// Hargreaves (FAO-56 eq. 52), so the confidence is at most "estimate".
@immutable
class FirstIrrigation {
  const FirstIrrigation({required this.result, required this.litresPerDay, required this.litresPerIrrigation});
  final IrrigationResult result;

  /// Gross water for the whole plot (litres): 1 mm on 1 m² is 1 litre.
  final double litresPerDay, litresPerIrrigation;
}

/// Crop coefficient today: the FAO-56 stage curve for seasonal crops, the
/// monthly value for trees; null when the crop has neither.
double? kcToday(Crop crop, DateTime? plantedOn, DateTime today) {
  if (crop.stages.isNotEmpty) {
    final day = plantedOn == null ? 1 : dayOfSeason(plantedOn, today).clamp(1, 100000);
    final pos = SeasonPosition.of(crop.stages, day: day);
    if (pos.status == SeasonStatus.growing && pos.kc != null) return pos.kc;
  }
  return crop.kcMonthly.where((m) => m.month == today.month).firstOrNull?.kc;
}

SoilTexture? engineTexture(SoilInfo s) => switch (s.hand) {
  HandTexture.sandy => SoilTexture.sand,
  HandTexture.loamy => SoilTexture.loam,
  HandTexture.clayey => SoilTexture.clay,
  null => null,
};

/// Null when the crop has no water data yet (no Kc): the app then says so
/// rather than guessing.
FirstIrrigation? firstIrrigation({
  required FarmRecord farm,
  required Crop crop,
  required EnvCell cell,
  required DateTime today,
}) {
  final kc = kcToday(crop, farm.plantedOn, today);
  if (kc == null) return null;
  final i = today.month - 1;
  final et0 = et0Hargreaves(date: today, latitudeDeg: farm.location.lat, tmax: cell.tmax[i], tmin: cell.tmin[i]);
  final w = crop.water;
  final r = irrigate(
    IrrigationRequest(
      et0: et0,
      kc: kc,
      method: farm.irrigation,
      ecWater: farm.waterEc,
      eceThreshold: crop.requirements?.eceThreshold,
      soilTexture: engineTexture(farm.soil),
      rootDepthM: w?.rootDepthMaxM,
      pTable: w?.depletionP,
      soilConfidence: farm.soil.confidence,
      waterConfidence: farm.waterEc == null ? Confidence.estimate : Confidence.medium,
    ),
  );
  final perDay = r.grossMm * farm.areaM2;
  return FirstIrrigation(result: r, litresPerDay: perDay, litresPerIrrigation: perDay * r.intervalDays);
}

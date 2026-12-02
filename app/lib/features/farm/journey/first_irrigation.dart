import 'package:calc_engine/calc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/season.dart';
import 'package:oman_agri/features/map/suitability.dart' show EnvCell;
import 'package:oman_agri/features/weather/weather.dart';

/// The first figure the farmer sees at the end of the journey: today's water
/// for the whole plot, from the calc engine.
@immutable
class FirstIrrigation {
  const FirstIrrigation({required this.result, required this.litresPerDay, required this.litresPerIrrigation});
  final IrrigationResult result;

  /// Gross water for the whole plot (litres): 1 mm on 1 m² is 1 litre.
  final double litresPerDay, litresPerIrrigation;
}

/// Crop coefficient on [day]: the FAO-56 stage curve for seasonal crops, the
/// monthly value for trees; null when the crop has neither or its season is over.
double? kcToday(Crop crop, DateTime? plantedOn, DateTime day) {
  if (crop.stages.isNotEmpty) {
    final d = plantedOn == null ? 1 : dayOfSeason(plantedOn, day).clamp(1, 100000);
    final pos = SeasonPosition.of(crop.stages, day: d);
    if (pos.status == SeasonStatus.growing && pos.kc != null) return pos.kc;
    if (crop.kcMonthly.isEmpty) return null;
  }
  return crop.kcMonthly.where((m) => m.month == day.month).firstOrNull?.kc;
}

SoilTexture? engineTexture(SoilInfo s) => switch (s.hand) {
  HandTexture.sandy => SoilTexture.sand,
  HandTexture.loamy => SoilTexture.loam,
  HandTexture.clayey => SoilTexture.clay,
  null => null,
};

/// The engine's result for one day at the farm. ET0 comes from the forecast
/// (Penman-Monteith, FAO-56 eq. 6) when the day is in it, otherwise from the
/// place's monthly mean temperatures (Hargreaves, FAO-56 eq. 52, an estimate).
/// Null when the crop has no water data for that day: nothing is guessed.
IrrigationResult? needOn({
  required FarmRecord farm,
  required Crop crop,
  required EnvCell cell,
  required DateTime day,
  WeatherReport? weather,
}) {
  final kc = kcToday(crop, farm.plantedOn, day);
  if (kc == null) return null;
  final forecast = weather?.on(day);
  final Traced et0;
  if (forecast != null) {
    et0 = et0PenmanMonteith(forecast.toEngine(latitudeDeg: farm.location.lat, elevationM: weather!.elevationM));
  } else {
    final i = day.month - 1;
    et0 = et0Hargreaves(date: day, latitudeDeg: farm.location.lat, tmax: cell.tmax[i], tmin: cell.tmin[i]);
  }
  final w = crop.water;
  return irrigate(
    IrrigationRequest(
      et0: et0,
      kc: kc,
      method: farm.irrigation,
      rainMm: forecast?.rainMm ?? 0,
      ecWater: farm.waterEc,
      eceThreshold: crop.requirements?.eceThreshold,
      soilTexture: engineTexture(farm.soil),
      rootDepthM: w?.rootDepthMaxM,
      pTable: w?.depletionP,
      soilConfidence: farm.soil.confidence,
      waterConfidence: farm.waterEc == null ? Confidence.estimate : Confidence.medium,
    ),
  );
}

FirstIrrigation? firstIrrigation({
  required FarmRecord farm,
  required Crop crop,
  required EnvCell cell,
  required DateTime today,
  WeatherReport? weather,
}) {
  final r = needOn(farm: farm, crop: crop, cell: cell, day: today, weather: weather);
  if (r == null) return null;
  final perDay = r.grossMm * farm.areaM2;
  return FirstIrrigation(result: r, litresPerDay: perDay, litresPerIrrigation: perDay * r.intervalDays);
}

/// The farm's irrigations from [today]: to the end of the season for seasonal
/// crops (at most [maxDays]), the next 30 days for trees and perennials.
List<PlannedIrrigation> farmPlan({
  required FarmRecord farm,
  required Crop crop,
  required EnvCell cell,
  required DateTime today,
  WeatherReport? weather,
  int maxDays = 180,
}) {
  final start = DateTime(today.year, today.month, today.day);
  final horizon = crop.stages.isEmpty ? 30 : maxDays;
  final days = <DailyNeed>[];
  for (var i = 0; i < horizon; i++) {
    final d = DateTime(start.year, start.month, start.day + i);
    final r = needOn(farm: farm, crop: crop, cell: cell, day: d, weather: weather);
    if (r == null) break;
    days.add(DailyNeed(d, r));
  }
  return planIrrigations(days, areaM2: farm.areaM2, systemFlowLph: farm.systemFlowLph);
}

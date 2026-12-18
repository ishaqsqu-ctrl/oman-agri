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

/// Crop coefficient on [day], with the steps that produced it: the FAO-56
/// stage curve for seasonal crops, the monthly value for trees; null when the
/// crop has neither or its season is over.
///
/// The stage values come from FAO-56 Table 12, which is for a sub-humid
/// climate. When the day's forecast gives wind and minimum humidity and the
/// crop's height is known, Kc mid and Kc end are corrected for the local
/// climate by the calc engine (FAO-56 eq. 62 and 65). Monthly values are
/// measured locally and are used as they are.
({double kc, List<CalcStep> steps})? kcOn(Crop crop, DateTime? plantedOn, DateTime day, {DayWeather? weather}) {
  if (crop.stages.isNotEmpty) {
    final d = plantedOn == null ? 1 : dayOfSeason(plantedOn, day).clamp(1, 100000);
    final adjusted = <int, Traced>{};
    var stages = crop.stages;
    final w = crop.water;
    final wind = weather?.wind, rhMin = weather?.rhMin;
    if (w?.cropHeightMinM != null && wind != null && rhMin != null) {
      final u2 = windAt2m(wind, weather!.windHeightM);
      CropStage corrected(int i, CropStage s) {
        final t = kcForClimate(
          kcTable: s.kc,
          u2: u2,
          rhMin: rhMin,
          heightM: w!.cropHeightMinM!,
          heightMaxM: w.cropHeightMaxM,
          isKcEnd: s.stage == 'late',
        );
        adjusted[i] = w.meta.isPublished ? t : _needsReview(t, 'crop height needs review');
        return CropStage(seq: s.seq, stage: s.stage, durationDays: s.durationDays, kc: t.value, meta: s.meta);
      }

      stages = [
        for (final (i, s) in crop.stages.indexed)
          s.meta.sourceId == 'fao56' && _climateStages.contains(s.stage) ? corrected(i, s) : s,
      ];
    }
    final pos = SeasonPosition.of(stages, day: d);
    if (pos.status == SeasonStatus.growing && pos.kc != null) {
      final i = pos.stageIndex!;
      // Development runs up to Kc mid and mid-season holds it: list it once.
      final steps = <String, CalcStep>{
        for (final st in [...?adjusted[i - 1]?.steps, ...?adjusted[i]?.steps]) st.formula: st,
      };
      return (kc: pos.kc!, steps: steps.values.toList());
    }
    if (crop.kcMonthly.isEmpty) return null;
  }
  final m = crop.kcMonthly.where((m) => m.month == day.month).firstOrNull;
  return m == null ? null : (kc: m.kc, steps: const <CalcStep>[]);
}

/// FAO-56 Table 12 stage values that take the climate correction (the
/// development stage ends at Kc mid).
const _climateStages = {'development', 'mid', 'late'};

Traced _needsReview(Traced t, String why) => Traced(t.value, [
  for (final st in t.steps)
    CalcStep(id: st.id, formula: st.formula, value: st.value, unit: st.unit, source: '${st.source}; $why'),
], t.confidence);

/// Today's crop coefficient (see [kcOn]).
double? kcToday(Crop crop, DateTime? plantedOn, DateTime day, {DayWeather? weather}) =>
    kcOn(crop, plantedOn, day, weather: weather)?.kc;

SoilTexture? engineTexture(SoilInfo s) => s.waterTexture;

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
  final forecast = weather?.on(day);
  final kc = kcOn(crop, farm.plantedOn, day, weather: forecast);
  if (kc == null) return null;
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
      kc: kc.kc,
      kcSteps: kc.steps,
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

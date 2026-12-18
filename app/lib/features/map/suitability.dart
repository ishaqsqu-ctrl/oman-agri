import 'package:calc_engine/calc_engine.dart'
    show CropProfile, FactorRating, SiteData, SuitClass, assessPlantingMonth;
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/map/soil.dart';

export 'package:calc_engine/calc_engine.dart' show Direction, FactorRating, SuitClass, SuitFactor;

/// One map cell's environment: elevation and monthly mean temperatures (°C).
class EnvCell {
  const EnvCell({
    required this.col,
    required this.row,
    required this.elev,
    required this.tavg,
    required this.tmin,
    required this.tmax,
    this.sand,
    this.silt,
    this.clay,
    this.ph,
    this.ec,
  });
  final int col, row, elev;
  final List<double> tavg, tmin, tmax; // index 0 = January

  /// Top 30 cm (SoilGrids): sand, silt, clay in percent and pH; null if unknown.
  final double? sand, silt, clay, ph;

  /// Top 30 cm (HWSD v2.0): electrical conductivity of the saturation extract,
  /// dS/m; null if unknown.
  final double? ec;
}

/// The crop's requirements as the calc engine reads them.
CropProfile profileOf(CropRequirements? r, {bool needsFieldTrial = false, int? chillHoursMin}) => CropProfile(
      tMin: r?.tMin,
      tOptLow: r?.tOptLow,
      tOptHigh: r?.tOptHigh,
      tMax: r?.tMax,
      seasonDays: r?.seasonDaysMin,
      eceThreshold: r?.eceThreshold,
      eceSlope: r?.eceSlope,
      phMin: r?.phMin,
      phMax: r?.phMax,
      textures: {...?r?.textures},
      altMax: r?.altMax?.toDouble(),
      chillHoursMin: chillHoursMin ?? r?.chillHoursMin,
      needsFieldTrial: needsFieldTrial,
    );

/// A map cell as the calc engine reads it. Chill hours are not mapped yet, so
/// chill-needing crops come back with chill listed as unknown.
SiteData siteData(EnvCell cell, {double? waterEc}) => SiteData(
      elevationM: cell.elev.toDouble(),
      tavg: cell.tavg,
      tmin: cell.tmin,
      tmax: cell.tmax,
      soilEce: cell.ec,
      waterEc: waterEc,
      ph: cell.ph,
      texture: textureClass(cell.sand, cell.clay),
    );

/// FAO class for planting in one month at one place (calc engine).
class Suitability {
  const Suitability(this.klass, this.limiting);
  final SuitClass klass;

  /// The factor that sets [klass]; null when nothing limits (S1).
  final FactorRating? limiting;

  /// Highly suitable or suitable (S1, S2).
  bool get isGood => klass == SuitClass.s1 || klass == SuitClass.s2;
}

/// The class of planting [r]'s crop in [plantMonth] at [c]: every factor is
/// rated and the weakest decides (calc_engine/lib/src/suitability.dart).
/// Null when the crop's temperature requirements are not known.
Suitability? suitabilityOf(CropRequirements r, EnvCell c, {required int plantMonth}) {
  final m = assessPlantingMonth(profileOf(r), siteData(c), plantMonth);
  return m == null ? null : Suitability(m.klass, m.limiting);
}

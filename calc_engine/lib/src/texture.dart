/// Soil texture class from particle sizes: the USDA soil texture triangle
/// (Soil Science Division Staff, Soil Survey Manual, USDA Handbook 18, 2017,
/// ch. 3, Fig. 3-7), written as the NRCS boundary rules.
library;

import 'units.dart';
import 'water.dart' show SoilTexture;

enum UsdaTexture {
  sand,
  loamySand,
  sandyLoam,
  loam,
  siltLoam,
  silt,
  sandyClayLoam,
  clayLoam,
  siltyClayLoam,
  sandyClay,
  siltyClay,
  clay,
}

/// The class for [sand], [silt] and [clay] percent (they must add up to
/// about 100; within ±2 is accepted, as lab reports round).
UsdaTexture usdaTexture(double sand, double silt, double clay) {
  for (final (n, v) in [('sand', sand), ('silt', silt), ('clay', clay)]) {
    if (v.isNaN || v < 0 || v > 100) throw CalcInputError(n, '$n $v % must be between 0 and 100');
  }
  if ((sand + silt + clay - 100).abs() > 2) {
    throw CalcInputError('texture', 'sand + silt + clay = ${sand + silt + clay} %, not about 100');
  }
  if (silt + 1.5 * clay < 15) return UsdaTexture.sand;
  if (silt + 2 * clay < 30) return UsdaTexture.loamySand;
  if ((clay >= 7 && clay < 20 && sand > 52) || (clay < 7 && silt < 50)) return UsdaTexture.sandyLoam;
  if (clay >= 7 && clay < 27 && silt >= 28 && silt < 50 && sand <= 52) return UsdaTexture.loam;
  if (silt >= 80 && clay < 12) return UsdaTexture.silt;
  if ((silt >= 50 && clay >= 12 && clay < 27) || (silt >= 50 && silt < 80 && clay < 12)) return UsdaTexture.siltLoam;
  if (clay >= 20 && clay < 35 && silt < 28 && sand > 45) return UsdaTexture.sandyClayLoam;
  if (clay >= 27 && clay < 40 && sand > 20 && sand <= 45) return UsdaTexture.clayLoam;
  if (clay >= 27 && clay < 40 && sand <= 20) return UsdaTexture.siltyClayLoam;
  if (clay >= 35 && sand > 45) return UsdaTexture.sandyClay;
  if (clay >= 40 && silt >= 40) return UsdaTexture.siltyClay;
  return UsdaTexture.clay;
}

/// The FAO-56 Table 19 group the irrigation engine uses for soil water.
/// Table 19 has no sandy clay loam, clay loam or sandy clay row; those are
/// put with the nearest group. NEEDS OWNER REVIEW for those three.
SoilTexture waterGroup(UsdaTexture t) => switch (t) {
      UsdaTexture.sand => SoilTexture.sand,
      UsdaTexture.loamySand => SoilTexture.loamySand,
      UsdaTexture.sandyLoam => SoilTexture.sandyLoam,
      UsdaTexture.loam => SoilTexture.loam,
      UsdaTexture.siltLoam || UsdaTexture.silt => SoilTexture.siltLoam,
      UsdaTexture.sandyClayLoam => SoilTexture.sandyLoam,
      UsdaTexture.clayLoam || UsdaTexture.siltyClayLoam => SoilTexture.siltyClayLoam,
      UsdaTexture.sandyClay || UsdaTexture.siltyClay || UsdaTexture.clay => SoilTexture.clay,
    };

/// Light soils leach: more splits of N (and K) in the fertilizer plan.
bool isSandy(UsdaTexture t) => t == UsdaTexture.sand || t == UsdaTexture.loamySand || t == UsdaTexture.sandyLoam;

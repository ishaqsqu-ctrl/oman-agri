// Reading a soil laboratory report (PLAN 4.1).
//
// Bands from New Mexico State University Circular 676, "Interpreting Soil
// Tests: Unlock the Secrets of Your Soil" (R. Flynn, October 2015), written
// for arid, calcareous, irrigated soils like Oman's. Phosphorus and potassium
// keep the FAO Bulletin 16 Table 13 classes the fertilizer engine already
// uses (fertilizer.dart), so the report and the fertilizer plan never
// disagree. All values are drafts for the owner's review (needs_review).

import 'dart:math' as math;

import 'texture.dart';

/// CR-676 Table 1.
enum PhClass {
  stronglyAcid,
  moderatelyAcid,
  slightlyAcid,
  neutral,
  slightlyAlkaline,
  moderatelyAlkaline,
  stronglyAlkaline,
}

PhClass phClass(double ph) {
  if (ph.isNaN || ph < 0 || ph > 14) throw ArgumentError.value(ph, 'ph');
  if (ph < 5.6) return PhClass.stronglyAcid;
  if (ph < 6.2) return PhClass.moderatelyAcid;
  if (ph < 6.7) return PhClass.slightlyAcid;
  if (ph <= 7.3) return PhClass.neutral;
  if (ph <= 7.9) return PhClass.slightlyAlkaline;
  if (ph <= 8.5) return PhClass.moderatelyAlkaline;
  return PhClass.stronglyAlkaline;
}

/// CR-676 p. "pH": crops prone to iron and zinc deficiency may suffer above 7.5.
const ironZincRiskPh = 7.5;

/// Where the pH sits against the crop's documented range (crop_requirements).
enum CropFit { below, within, above }

CropFit? phFit(double ph, {double? min, double? max}) {
  if (min == null && max == null) return null;
  if (min != null && ph < min) return CropFit.below;
  if (max != null && ph > max) return CropFit.above;
  return CropFit.within;
}

/// CR-676 "Soil lime": low < 1 %, medium 1–2 %, high > 2 % CaCO3.
enum LimeLevel { low, medium, high }

LimeLevel limeLevel(double caco3Pct) {
  if (caco3Pct.isNaN || caco3Pct < 0 || caco3Pct > 100) throw ArgumentError.value(caco3Pct, 'caco3Pct');
  return caco3Pct < 1 ? LimeLevel.low : (caco3Pct <= 2 ? LimeLevel.medium : LimeLevel.high);
}

/// CR-676 Table 2 (after Maas 1996), saturated-paste ECe in dS/m: which
/// plants the soil suits.
enum SalinityClass { veryLow, low, moderate, high, veryHigh }

SalinityClass soilSalinityClass(double ece) {
  if (ece.isNaN || ece < 0 || ece > 200) throw ArgumentError.value(ece, 'ece');
  if (ece < 1.5) return SalinityClass.veryLow;
  if (ece < 3) return SalinityClass.low;
  if (ece < 4) return SalinityClass.moderate;
  if (ece <= 8) return SalinityClass.high;
  return SalinityClass.veryHigh;
}

/// Maas–Hoffman (FAO 29 Table 4): expected yield, percent, at soil salinity
/// [ece] for a crop with salinity [threshold] and [slope] (% per dS/m).
/// 100 at or below the threshold; null when the slope is undocumented and
/// the soil is above the threshold.
double? salinityYieldPct({required double ece, required double threshold, double? slope}) {
  if (ece <= threshold) return 100;
  if (slope == null) return null;
  return (100 - slope * math.max(0, ece - threshold)).clamp(0.0, 100.0).toDouble();
}

/// The extract the lab measured EC in. Only the saturated paste (ECe) can be
/// compared with crop tolerance tables; CR-676 Table 2 note: ask for it.
enum EcBasis { saturatedPaste, ratio1to1, ratio1to5, unknown }

/// CR-676 Table 5 (after Murphy et al. 2012): organic matter by texture.
enum OmClass { veryLow, low, medium, high, veryHigh }

/// Null for textures the table does not cover (sandy clay loam).
OmClass? organicMatterClass(double omPct, UsdaTexture texture) {
  if (omPct.isNaN || omPct < 0 || omPct > 100) throw ArgumentError.value(omPct, 'omPct');
  // Upper bounds of each class, very low → high; above the last: the top class.
  const v = OmClass.values;
  OmClass band(List<double> uppers, List<OmClass> classes) {
    for (var i = 0; i < uppers.length; i++) {
      if (omPct < uppers[i]) return classes[i];
    }
    return classes.last;
  }

  return switch (texture) {
    // Rows <0.5, 0.5–1, 1–1.5, 1.5–2, 2–2.5, 2.5–3, 3–4, 4–5, >5.
    UsdaTexture.loamySand => band([0.5, 1, 1.5, 2], [v[0], v[1], v[2], v[3], v[4]]),
    UsdaTexture.sandyLoam => band([1, 1.5, 2, 2.5], [v[0], v[1], v[2], v[3], v[4]]),
    UsdaTexture.loam => band([1.5, 2, 3, 4], [v[0], v[1], v[2], v[3], v[4]]),
    UsdaTexture.siltLoam => band([2, 2.5, 4, 5], [v[0], v[1], v[2], v[3], v[4]]),
    // Rows <0.4, 0.4–0.8, 0.8–1.3, 1.3–1.8, 1.8–2.3, 2.3–2.8, 2.8–3.3, >3.3.
    UsdaTexture.clay || UsdaTexture.clayLoam => band([1.3, 2.3, 3.3], [v[0], v[1], v[2], v[3]]),
    UsdaTexture.sandyClay ||
    UsdaTexture.siltyClay ||
    UsdaTexture.siltyClayLoam => band([1.3, 2.3, 3.3], [v[0], v[1], v[2], v[3]]),
    UsdaTexture.sand => band([0.8, 1.8, 2.8], [v[1], v[2], v[3], v[4]]),
    UsdaTexture.silt => band([0.8, 1.3, 2.3], [v[0], v[1], v[2], v[3]]),
    UsdaTexture.sandyClayLoam => null,
  };
}

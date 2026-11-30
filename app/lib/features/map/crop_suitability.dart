import 'package:calc_engine/calc_engine.dart'
    show CropProfile, Direction, FactorRating, SiteData, SuitClass, SuitFactor, SuitabilityResult, assessSuitability, monthRuns;
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/map/soil.dart';
import 'package:oman_agri/features/map/suitability.dart' show EnvCell;
import 'package:oman_agri/l10n/app_localizations.dart';

/// The crop's requirements as the calc engine reads them.
CropProfile cropProfile(Crop c) {
  final r = c.requirements;
  return CropProfile(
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
    chillHoursMin: r?.chillHoursMin,
    needsFieldTrial: c.needsFieldTrial,
  );
}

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

/// FAO land-suitability class of [crop] at [cell] over all planting months;
/// null when the crop's temperature needs are not known.
SuitabilityResult? assessCrop(Crop crop, EnvCell cell, {double? waterEc}) =>
    assessSuitability(cropProfile(crop), siteData(cell, waterEc: waterEc));

String classLabel(AppLocalizations l, SuitClass k) => switch (k) {
      SuitClass.s1 => l.landS1Label,
      SuitClass.s2 => l.landS2Label,
      SuitClass.s3 => l.landS3Label,
      SuitClass.n => l.landNLabel,
    };

String _month(int m, String lang) => latinDigits(DateFormat.MMMM(lang).format(DateTime(2026, m)));

/// "from November to March", "in May", joined for several seasons.
String periodText(AppLocalizations l, List<int> months, String lang) => months.length == 12
    ? l.suitPeriodAllYear
    : [
      for (final (a, b) in monthRuns(months))
        a == b ? l.suitPeriodSingle(_month(a, lang)) : l.suitPeriodRange(_month(a, lang), _month(b, lang))
    ].join(l.suitPeriodJoin);

/// Why one factor holds the crop back, in plain words with the numbers.
String reasonText(AppLocalizations l, FactorRating f, String lang) {
  final v = fmtNum(f.value), lim = fmtNum(f.limit);
  return switch (f.factor) {
    SuitFactor.temperature => f.direction == Direction.tooLow
        ? l.reasonCold(_month(f.month ?? 1, lang), v, lim)
        : l.reasonHeat(_month(f.month ?? 1, lang), v, lim),
    SuitFactor.altitude => l.reasonAltitude(v, lim),
    SuitFactor.salinity => l.reasonSalinity('\u2066${f.value?.toStringAsFixed(1)} dS/m\u2069', '\u2066$lim dS/m\u2069'),
    SuitFactor.ph => f.direction == Direction.tooLow
        ? l.reasonPhLow(f.value!.toStringAsFixed(1), lim)
        : l.reasonPhHigh(f.value!.toStringAsFixed(1), lim),
    SuitFactor.texture => l.reasonTexture,
    SuitFactor.chill => l.reasonChill(v, lim),
  };
}

/// One sentence: when the crop can be planted here and what limits it
/// (SPEC §4.5), e.g. «زراعة الفراولة ملائمة من نوفمبر إلى مارس فقط، لأن …».
String explainSuitability(AppLocalizations l, SuitabilityResult r, String crop, String lang) {
  final byMonth = r.byPlantingMonth;
  if (r.klass == SuitClass.n) return l.suitWhyNever(crop, reasonText(l, r.limiting!, lang));
  if (r.klass == SuitClass.s3) {
    final months = [for (final e in byMonth.entries) if (e.value.klass == SuitClass.s3) e.key]..sort();
    final why = byMonth[months.first]!.limiting!;
    return l.suitWhyConditional(crop, periodText(l, months, lang), reasonText(l, why, lang));
  }
  final good = r.goodPlantingMonths;
  if (good.length == 12) {
    final lim = r.limiting;
    return lim == null || r.klass == SuitClass.s1
        ? l.suitWhyAllYear(crop)
        : l.suitWhyAllYearBut(crop, reasonText(l, lim, lang));
  }
  // The first planting month after the last good season shows why it ends.
  final runs = monthRuns(good);
  final firstBad = runs.last.$2 % 12 + 1;
  final why = byMonth[firstBad]!.limiting!;
  return l.suitWhyMonths(crop, periodText(l, good, lang), reasonText(l, why, lang));
}

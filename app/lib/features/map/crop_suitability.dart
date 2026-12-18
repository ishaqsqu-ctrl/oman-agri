import 'package:calc_engine/calc_engine.dart' show SuitabilityResult, assessSuitability, monthRuns;
import 'package:flutter/material.dart' show Color, Colors;
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/map/suitability.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// FAO land-suitability class of [crop] at [cell] over all planting months;
/// null when the crop's temperature needs are not known.
SuitabilityResult? assessCrop(Crop crop, EnvCell cell, {double? waterEc}) =>
    assessSuitability(profileOf(crop.requirements, needsFieldTrial: crop.needsFieldTrial, chillHoursMin: crop.chillHoursMin), siteData(cell, waterEc: waterEc));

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

/// Map and badge colour of a class: deep green to grey.
Color classColor(SuitClass k, {required bool dark}) => switch (k) {
      SuitClass.s1 => dark ? const Color(0xFF6FCF8F) : const Color(0xFF1E7B45),
      SuitClass.s2 => dark ? const Color(0xFF9BD8A9) : const Color(0xFF6DB37E),
      SuitClass.s3 => dark ? const Color(0xFFE0C27A) : const Color(0xFFE6C36A),
      SuitClass.n => dark ? const Color(0xFF39433D) : const Color(0xFFE2E5E0),
    };

/// Readable text on [classColor].
Color onClassColor(SuitClass k, {required bool dark, required Color fallback}) =>
    !dark && (k == SuitClass.s1 || k == SuitClass.s2) ? Colors.white : fallback;

/// Why planting in one month is not S1, or that nothing limits it.
String monthReason(AppLocalizations l, Suitability s, String lang) =>
    s.limiting == null ? l.suitMonthNoLimit : reasonText(l, s.limiting!, lang);

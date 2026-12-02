import 'package:flutter/foundation.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/map/land_class.dart';
import 'package:oman_agri/features/map/soil.dart';
import 'package:oman_agri/features/map/suitability.dart';

/// What a place offers and what it demands, from the layers the app has:
/// the 1990 atlas land class, HWSD salinity, SoilGrids texture and pH,
/// WorldClim temperature and elevation, and each crop's temperature needs.
enum SiteNote {
  // Land (atlas 1990)
  landS1,
  landS2,
  landN,
  landNoSheet,
  // Soil
  nonSaline,
  salineSlight,
  salineModerate,
  salineStrong,
  loam,
  sandy,
  clayey,
  alkaline,
  // Terrain
  mountainous,
  rolling,
  highland,
  // Climate
  summerHeat,
  winterCold,
  mildWinter,
  // Crops
  cropsNow,
}

@immutable
class SiteFinding {
  const SiteFinding(this.note, {this.value, this.month, this.crops = const []});
  final SiteNote note;

  /// The measured value behind the note (dS/m, pH, m, degrees C).
  final double? value;

  /// The month (1-12) behind a climate note.
  final int? month;

  /// Crop ids, best first, for [SiteNote.cropsNow].
  final List<String> crops;

  @override
  bool operator ==(Object other) =>
      other is SiteFinding &&
      other.note == note &&
      other.value == value &&
      other.month == month &&
      listEquals(other.crops, crops);
  @override
  int get hashCode => Object.hash(note, value, month, Object.hashAll(crops));
}

@immutable
class SiteAssessment {
  const SiteAssessment({required this.potential, required this.challenges});
  final List<SiteFinding> potential;
  final List<SiteFinding> challenges;
}

/// [relief] is the elevation range (m) of the place and its neighbours;
/// [crops] are candidates whose temperature fit is scored for [month].
SiteAssessment assessSite({
  required EnvCell cell,
  LandClass? land,
  int? relief,
  List<Crop> crops = const [],
  int? month,
}) {
  final good = <SiteFinding>[], hard = <SiteFinding>[];

  switch (land) {
    case LandClass.s1:
      good.add(const SiteFinding(SiteNote.landS1));
    case LandClass.s2:
      good.add(const SiteFinding(SiteNote.landS2));
    case LandClass.n:
      hard.add(const SiteFinding(SiteNote.landN));
    case LandClass.noSheet:
      hard.add(const SiteFinding(SiteNote.landNoSheet));
    case null:
  }

  // FAO salinity classes of ECe.
  final ec = cell.ec;
  if (ec != null) {
    switch (salinityClass(ec)) {
      case 0:
        good.add(SiteFinding(SiteNote.nonSaline, value: ec));
      case 1:
        hard.add(SiteFinding(SiteNote.salineSlight, value: ec));
      case 2:
        hard.add(SiteFinding(SiteNote.salineModerate, value: ec));
      default:
        hard.add(SiteFinding(SiteNote.salineStrong, value: ec));
    }
  }

  switch (textureClass(cell.sand, cell.clay)) {
    case 'loam':
      good.add(const SiteFinding(SiteNote.loam));
    case 'sand':
      hard.add(const SiteFinding(SiteNote.sandy));
    case 'clay':
      hard.add(const SiteFinding(SiteNote.clayey));
  }
  final ph = cell.ph;
  if (ph != null && ph > 8.2) hard.add(SiteFinding(SiteNote.alkaline, value: ph));

  if (relief != null) {
    if (relief >= 400) {
      hard.add(SiteFinding(SiteNote.mountainous, value: relief.toDouble()));
    } else if (relief >= 150) {
      hard.add(SiteFinding(SiteNote.rolling, value: relief.toDouble()));
    }
  }
  if (cell.elev >= 1500) good.add(SiteFinding(SiteNote.highland, value: cell.elev.toDouble()));

  // Hottest and coldest months of the mean daily extremes.
  var hot = 0, cold = 0;
  for (var m = 1; m < 12; m++) {
    if (cell.tmax[m] > cell.tmax[hot]) hot = m;
    if (cell.tmin[m] < cell.tmin[cold]) cold = m;
  }
  if (cell.tmax[hot] >= 42) hard.add(SiteFinding(SiteNote.summerHeat, value: cell.tmax[hot], month: hot + 1));
  if (cell.tmin[cold] <= 5) {
    hard.add(SiteFinding(SiteNote.winterCold, value: cell.tmin[cold], month: cold + 1));
  } else if (cell.tmin[cold] >= 12 && cell.tmax[cold] <= 30) {
    good.add(SiteFinding(SiteNote.mildWinter, value: cell.tmin[cold], month: cold + 1));
  }

  if (month != null) {
    final scored = <(String, int)>[];
    for (final c in crops) {
      final r = c.requirements;
      if (r == null) continue;
      final s = suitabilityOf(r, cell, plantMonth: month);
      if (s != null && s.klass == SuitClass.s1) scored.add((c.id, 0));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    if (scored.isNotEmpty) {
      good.add(SiteFinding(SiteNote.cropsNow, month: month, crops: [for (final s in scored.take(4)) s.$1]));
    }
  }
  return SiteAssessment(potential: good, challenges: hard);
}

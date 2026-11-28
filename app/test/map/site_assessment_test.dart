import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/map/land_class.dart';
import 'package:oman_agri/features/map/site_assessment.dart';
import 'package:oman_agri/features/map/suitability.dart';

const _m = KnowledgeMeta(status: KnowledgeStatus.published, sourceId: 's');

EnvCell cell({int elev = 50, double tmin = 14, double tmax = 32, double? ec, double? sand, double? clay, double? ph,
        List<double>? tmaxM, List<double>? tminM}) =>
    EnvCell(
        col: 0, row: 0, elev: elev,
        tavg: List.filled(12, (tmin + tmax) / 2), tmin: tminM ?? List.filled(12, tmin), tmax: tmaxM ?? List.filled(12, tmax),
        ec: ec, sand: sand, clay: clay, ph: ph);

Set<SiteNote> notes(List<SiteFinding> f) => {for (final x in f) x.note};

void main() {
  test('atlas class: S1 and S2 are potential, N a challenge', () {
    expect(notes(assessSite(cell: cell(), land: LandClass.s1).potential), contains(SiteNote.landS1));
    expect(notes(assessSite(cell: cell(), land: LandClass.s2).potential), contains(SiteNote.landS2));
    expect(notes(assessSite(cell: cell(), land: LandClass.n).challenges), contains(SiteNote.landN));
  });

  test('soil: FAO salinity classes, texture and alkalinity', () {
    final a = assessSite(cell: cell(ec: 1.2, sand: 50, clay: 20, ph: 7.8));
    expect(notes(a.potential), containsAll([SiteNote.nonSaline, SiteNote.loam]));
    final b = assessSite(cell: cell(ec: 9, sand: 80, clay: 10, ph: 8.6));
    expect(notes(b.challenges), containsAll([SiteNote.salineStrong, SiteNote.sandy, SiteNote.alkaline]));
    expect(notes(assessSite(cell: cell(ec: 5)).challenges), contains(SiteNote.salineModerate));
  });

  test('terrain and climate with the month that drives them', () {
    final hot = List<double>.filled(12, 35)..[6] = 46;
    final cold = List<double>.filled(12, 10)..[0] = 3;
    final a = assessSite(cell: cell(elev: 2000, tmaxM: hot, tminM: cold), relief: 600);
    expect(notes(a.challenges), containsAll([SiteNote.mountainous, SiteNote.summerHeat, SiteNote.winterCold]));
    expect(notes(a.potential), contains(SiteNote.highland));
    expect(a.challenges.firstWhere((f) => f.note == SiteNote.summerHeat).month, 7);
    expect(a.challenges.firstWhere((f) => f.note == SiteNote.winterCold).month, 1);
    expect(notes(assessSite(cell: cell(tmin: 15, tmax: 28)).potential), contains(SiteNote.mildWinter));
  });

  test('crops that suit planting now, best first', () {
    const good = Crop(id: 'a', nameAr: 'أ', nameEn: 'A', meta: _m,
        requirements: CropRequirements(tMin: 5, tOptLow: 15, tOptHigh: 30, tMax: 40, meta: _m));
    const bad = Crop(id: 'b', nameAr: 'ب', nameEn: 'B', meta: _m,
        requirements: CropRequirements(tMin: 30, tOptLow: 35, tOptHigh: 38, tMax: 42, meta: _m));
    final f = assessSite(cell: cell(), crops: [good, bad], month: 11).potential.firstWhere((f) => f.note == SiteNote.cropsNow);
    expect(f.crops, ['a']);
    expect(f.month, 11);
  });

  test('land raster lookup', () {
    final r = LandRaster.fromRgba(
        // two pixels: S1 (180) and N (60)
        Uint8ListHelper.rgba([180, 60]), 2, 1);
    expect(LandRaster(width: 2, height: 1, values: r.values, originLon: 56, originLat: 24, deg: 1).at(56.5, 23.5),
        LandClass.s1);
    expect(LandRaster(width: 2, height: 1, values: r.values, originLon: 56, originLat: 24, deg: 1).at(57.5, 23.5),
        LandClass.n);
    expect(LandRaster(width: 2, height: 1, values: r.values, originLon: 56, originLat: 24, deg: 1).at(59, 23.5), isNull);
  });
}

extension Uint8ListHelper on Never {
  static Uint8List rgba(List<int> gray) => Uint8List.fromList([for (final g in gray) ...[g, g, g, 255]]);
}

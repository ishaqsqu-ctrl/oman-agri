import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/theme.dart';

/// A named place on the map: a wilayat seat (GeoNames / Natural Earth) or a
/// landform (Natural Earth). Built by pipeline/place_names.py.
@immutable
class PlaceName {
  const PlaceName({
    required this.kind,
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.lat,
    required this.lon,
    required this.rank,
    this.elevation,
  });
  final String kind, id, nameAr, nameEn;
  final double lat, lon;

  /// 1 shows first when space is short.
  final int rank;
  final int? elevation;

  bool get isWilayat => kind == 'wilayat';

  String localizedName(Locale l) => l.languageCode == 'ar' ? nameAr : nameEn;

  factory PlaceName.fromJson(Map<String, dynamic> j) => PlaceName(
        kind: j['kind'] as String,
        id: j['id'] as String,
        nameAr: j['name_ar'] as String,
        nameEn: j['name_en'] as String,
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        rank: (j['rank'] as num?)?.toInt() ?? 2,
        elevation: j['elevation'] is num ? (j['elevation'] as num).toInt() : int.tryParse('${j['elevation']}'),
      );
}

final placeNamesProvider = FutureProvider<List<PlaceName>>((ref) async {
  try {
    final list = jsonDecode(await rootBundle.loadString('assets/map/place_names.json')) as List;
    return [for (final e in list) PlaceName.fromJson(e as Map<String, dynamic>)];
  } catch (_) {
    return const []; // the map works without names
  }
});

/// Hypsometric tints: coastal green, plateau sand, mountain brown, pale summits.
Color terrainColor(int? elev, {required bool dark}) {
  if (elev == null) return dark ? const Color(0xFF39433D) : const Color(0xFFE2E5E0);
  const stops = [0, 150, 400, 800, 1400, 2200, 3000];
  const light = [
    Color(0xFFC9E2BE), Color(0xFFE7E6BE), Color(0xFFE9D3A2), Color(0xFFD6AF7B),
    Color(0xFFB98A5E), Color(0xFF9C7556), Color(0xFFF0ECE6),
  ];
  var i = 0;
  while (i < stops.length - 2 && elev > stops[i + 1]) {
    i++;
  }
  final t = ((elev - stops[i]) / (stops[i + 1] - stops[i])).clamp(0.0, 1.0);
  final c = Color.lerp(light[i], light[i + 1], t)!;
  return dark ? Color.lerp(c, Palette.darkBg, 0.45)! : c;
}

/// Names drawn over the map. Sizes are divided by the current zoom so the
/// text stays the same size on screen; labels that would overlap a more
/// important one are left out, and appear as you zoom in.
class LabelPainter extends CustomPainter {
  LabelPainter({
    required this.names,
    required this.originLon,
    required this.originLat,
    required this.cellDeg,
    required this.cols,
    required this.rows,
    required this.zoom,
    required this.arabic,
    required this.dark,
    required this.showLandforms,
  }) : super(repaint: zoom);

  final List<PlaceName> names;
  final double originLon, originLat, cellDeg;
  final int cols, rows;
  final ValueNotifier<double> zoom;
  final bool arabic, dark, showLandforms;

  @override
  void paint(Canvas canvas, Size size) {
    final s = zoom.value.clamp(1.0, 20.0);
    final cw = size.width / cols, ch = size.height / rows;
    Offset px(PlaceName p) => Offset((p.lon - originLon) / cellDeg * cw, (originLat - p.lat) / cellDeg * ch);
    final ink = dark ? const Color(0xFFE8EFEA) : Palette.ink;
    final halo = dark ? const Color(0xE6101A16) : const Color(0xE6FFFFFF);
    final placed = <Rect>[];
    final order = [
      for (final p in names)
        if (p.isWilayat || showLandforms) p
    ]..sort((a, b) {
        // Landforms first on the terrain layer, then governorate seats.
        final ka = (a.isWilayat ? 1 : 0) * 10 + a.rank, kb = (b.isWilayat ? 1 : 0) * 10 + b.rank;
        return ka.compareTo(kb);
      });
    for (final p in order) {
      final land = !p.isWilayat;
      final base = land ? 11.5 : (p.rank == 1 ? 11.0 : 10.0);
      final name = arabic ? p.nameAr : p.nameEn;
      final label = p.elevation != null && p.kind == 'mountain' ? '$name (${p.elevation} ${arabic ? 'م' : 'm'})' : name;
      final style = TextStyle(
        fontFamily: land ? headingFont : bodyFont,
        fontSize: base / s,
        height: 1.1,
        fontWeight: land ? FontWeight.w700 : FontWeight.w600,
        color: land ? (dark ? const Color(0xFFE2C79A) : const Color(0xFF6E4A22)) : ink,
      );
      final tp = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final at = px(p);
      final dot = 2.6 / s, gap = 4 / s;
      Rect rect(bool right) => right
          ? Rect.fromLTWH(at.dx + dot + gap, at.dy - tp.height / 2, tp.width, tp.height)
          : Rect.fromLTWH(at.dx - dot - gap - tp.width, at.dy - tp.height / 2, tp.width, tp.height);
      final options = land
          ? [Rect.fromCenter(center: at, width: tp.width, height: tp.height)]
          : [rect(!arabic), rect(arabic)];
      Rect? r;
      for (final o in options) {
        final pad = o.inflate(2 / s);
        if (pad.left < 0 || pad.right > size.width || pad.top < 0 || pad.bottom > size.height) continue;
        if (placed.any((q) => q.overlaps(pad))) continue;
        r = o;
        break;
      }
      if (r == null) continue;
      placed.add(r.inflate(2 / s));
      if (!land) {
        canvas.drawCircle(at, dot + 1 / s, Paint()..color = halo);
        canvas.drawCircle(at, dot, Paint()..color = ink);
      }
      final haloTp = TextPainter(
        text: TextSpan(
            text: label,
            style: style.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 3 / s
                  ..strokeJoin = StrokeJoin.round
                  ..color = halo)),
        textDirection: tp.textDirection,
        maxLines: 1,
      )..layout();
      haloTp.paint(canvas, r.topLeft);
      tp.paint(canvas, r.topLeft);
    }
  }

  @override
  bool shouldRepaint(covariant LabelPainter o) =>
      o.names != names || o.arabic != arabic || o.dark != dark || o.showLandforms != showLandforms;
}

double zoomOf(Matrix4 m) => math.sqrt(m.storage[0] * m.storage[0] + m.storage[1] * m.storage[1]);

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/features/map/suitability.dart';

/// The bundled environment grid (pipeline/build_map.py).
class MapData {
  MapData({
    required this.originLon,
    required this.originLat,
    required this.cellDeg,
    required this.cols,
    required this.rows,
    required this.cells,
    required this.outline,
  }) : _byPos = {for (final c in cells) c.row * 100000 + c.col: c};

  final double originLon, originLat, cellDeg;
  final int cols, rows;
  final List<EnvCell> cells;
  final List<List<Offset>> outline; // (lon, lat)
  final Map<int, EnvCell> _byPos;

  EnvCell? at(int col, int row) => _byPos[row * 100000 + col];

  /// The land cell at [col], [row], or the closest one within two cells
  /// (a coastal point can fall just outside the coarse coastline).
  EnvCell? nearestLand(int col, int row) {
    final c = at(col, row);
    if (c != null) return c;
    EnvCell? best;
    var bd = 1 << 30;
    for (var dr = -2; dr <= 2; dr++) {
      for (var dc = -2; dc <= 2; dc++) {
        final n = at(col + dc, row + dr);
        final d = dc * dc + dr * dr;
        if (n != null && d < bd) (best, bd) = (n, d);
      }
    }
    return best;
  }

  /// Elevation range (m) of [c] and its eight neighbours: a terrain roughness.
  int relief(EnvCell c) {
    var lo = c.elev, hi = c.elev;
    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        final n = at(c.col + dc, c.row + dr);
        if (n == null) continue;
        lo = math.min(lo, n.elev);
        hi = math.max(hi, n.elev);
      }
    }
    return hi - lo;
  }

  static MapData parse(Map<String, dynamic> header, List<dynamic> outline) {
    final cells = <EnvCell>[];
    for (final r in header['cells'] as List) {
      final v = r as List;
      List<double> month(int from) => [for (var m = 0; m < 12; m++) (v[from + m] as num) / 10];
      // Soil (optional fields): g/kg -> percent, pH x10 -> pH; -1 = no value.
      double? soil(int k, double scale) => v.length > k && (v[k] as num) >= 0 ? (v[k] as num) / scale : null;
      cells.add(EnvCell(
          col: v[0] as int, row: v[1] as int, elev: v[2] as int, tavg: month(3), tmin: month(15), tmax: month(27),
          sand: soil(39, 10), silt: soil(40, 10), clay: soil(41, 10), ph: soil(42, 10), ec: soil(43, 10)));
    }
    return MapData(
      originLon: (header['origin_lon'] as num).toDouble(),
      originLat: (header['origin_lat'] as num).toDouble(),
      cellDeg: (header['cell_deg'] as num).toDouble(),
      cols: header['cols'] as int,
      rows: header['rows'] as int,
      cells: cells,
      outline: [
        for (final ring in outline)
          [for (final p in ring as List) Offset((p[0] as num).toDouble(), (p[1] as num).toDouble())]
      ],
    );
  }
}

final mapDataProvider = FutureProvider<MapData>((ref) async {
  final header = jsonDecode(await rootBundle.loadString('assets/map/oman_env.json')) as Map<String, dynamic>;
  final outline = jsonDecode(await rootBundle.loadString('assets/map/oman_outline.json')) as List<dynamic>;
  return MapData.parse(header, outline);
});


extension MapDataLookup on MapData {
  /// The land cell nearest to a point, or null off the map.
  EnvCell? cellAt(double lat, double lon) =>
      nearestLand(((lon - originLon) / cellDeg).floor(), ((originLat - lat) / cellDeg).floor());

  double lonOf(EnvCell c) => originLon + (c.col + 0.5) * cellDeg;
  double latOf(EnvCell c) => originLat - (c.row + 0.5) * cellDeg;
}

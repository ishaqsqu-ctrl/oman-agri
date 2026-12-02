/// Plot geometry: the area of a boundary drawn on the map.
library;

import 'dart:math' as math;

import 'trace.dart';
import 'units.dart';

/// A point on the map, WGS84 degrees.
class LatLon {
  const LatLon(this.lat, this.lon);
  final double lat, lon;
}

/// Radius of the sphere with the WGS84 ellipsoid's surface area (authalic
/// radius, m): Moritz (1980), Geodetic Reference System 1980, R2 = 6 371 007.2 m.
const authalicRadiusM = 6371007.2;

/// Area (m²) enclosed by [ring] on the authalic sphere, by the spherical
/// polygon formula of Chamberlain & Duquette (2007), "Some algorithms for
/// polygons on a sphere", JPL Publication 07-03, eq. (3):
/// A = |Σ (λ₂ − λ₁)(2 + sin φ₁ + sin φ₂)| · R² / 2.
/// The ring may be open or closed. Rejects fewer than three corners, points
/// outside the valid ranges, plots that self-cross, and implausible sizes.
Traced polygonAreaM2(List<LatLon> ring) {
  final pts = [...ring];
  if (pts.length > 1 && pts.first.lat == pts.last.lat && pts.first.lon == pts.last.lon) pts.removeLast();
  if (pts.length < 3) throw CalcInputError('boundary', 'a plot needs at least three corners');
  for (final p in pts) {
    if (p.lat.abs() > 90 || p.lon.abs() > 180) throw CalcInputError('boundary', 'corner ${p.lat},${p.lon} is not on the map');
  }
  if (_selfCrosses(pts)) throw CalcInputError('boundary', 'the boundary crosses itself');
  const d = math.pi / 180;
  var sum = 0.0;
  for (var i = 0; i < pts.length; i++) {
    final a = pts[i], b = pts[(i + 1) % pts.length];
    sum += (b.lon - a.lon) * d * (2 + math.sin(a.lat * d) + math.sin(b.lat * d));
  }
  final area = (sum * authalicRadiusM * authalicRadiusM / 2).abs();
  if (area < 1) throw CalcInputError('boundary', 'the plot is smaller than 1 m²');
  if (area > 50e6) throw CalcInputError('boundary', 'the plot is larger than 5000 ha; draw one plot at a time');
  return Traced(area, [
    CalcStep(
      id: 'plot_area',
      formula: 'A = |Σ (λ2 − λ1)(2 + sin φ1 + sin φ2)| · R² / 2,  R = $authalicRadiusM m',
      value: area,
      unit: 'm²',
      source: 'Chamberlain & Duquette 2007, JPL Publication 07-03, eq. 3',
    ),
  ], Confidence.precise);
}

/// True when two non-adjacent edges of the closed ring intersect (planar test
/// in degrees, adequate at plot scale).
bool _selfCrosses(List<LatLon> p) {
  final n = p.length;
  double cross(LatLon o, LatLon a, LatLon b) => (a.lon - o.lon) * (b.lat - o.lat) - (a.lat - o.lat) * (b.lon - o.lon);
  bool hit(LatLon a, LatLon b, LatLon c, LatLon e) {
    final d1 = cross(c, e, a), d2 = cross(c, e, b), d3 = cross(a, b, c), d4 = cross(a, b, e);
    return ((d1 > 0) != (d2 > 0)) && ((d3 > 0) != (d4 > 0)) && d1 != 0 && d2 != 0 && d3 != 0 && d4 != 0;
  }
  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      if (j == i + 1 || (i == 0 && j == n - 1)) continue;
      if (hit(p[i], p[(i + 1) % n], p[j], p[(j + 1) % n])) return true;
    }
  }
  return false;
}

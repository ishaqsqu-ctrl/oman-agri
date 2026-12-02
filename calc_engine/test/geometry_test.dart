import 'package:calc_engine/calc_engine.dart';
import 'package:test/test.dart';

// Reference areas: PostGIS st_area(geography) on the WGS84 ellipsoid.
List<LatLon> ring(List<(double, double)> lonLat) => [for (final (lon, lat) in lonLat) LatLon(lat, lon)];

void main() {
  test('a 100 m square in Nizwa: within 0.5 % of PostGIS (10 006.9 m²)', () {
    final a = polygonAreaM2(ring([(57.53, 22.93), (57.5309748, 22.93), (57.5309748, 22.9309037), (57.53, 22.9309037)]));
    expect(a.value, closeTo(10006.857, 10006.857 * 0.005));
    expect(a.steps.single.id, 'plot_area');
    expect(a.confidence, Confidence.precise);
  });

  test('an irregular Sohar plot, closed ring, clockwise: 270 814 m² within 0.5 %', () {
    final pts = ring([(56.70, 24.35), (56.7042, 24.3503), (56.7051, 24.3541), (56.7010, 24.3560), (56.6995, 24.3530), (56.70, 24.35)]);
    expect(polygonAreaM2(pts).value, closeTo(270814.378, 270814.378 * 0.005));
    expect(polygonAreaM2(pts.reversed.toList()).value, closeTo(270814.378, 270814.378 * 0.005));
  });

  test('a small palm basin in Salalah: 471.3 m² within 0.5 %', () {
    final a = polygonAreaM2(ring([(54.09, 17.02), (54.0902, 17.02), (54.0902, 17.0202), (54.09, 17.0202)]));
    expect(a.value, closeTo(471.339, 471.339 * 0.005));
  });

  test('refuses what is not a plot', () {
    expect(() => polygonAreaM2(ring([(57.0, 23.0), (57.1, 23.0)])), throwsA(isA<CalcInputError>()));
    // A bow-tie: the boundary crosses itself.
    expect(() => polygonAreaM2(ring([(57.0, 23.0), (57.001, 23.001), (57.001, 23.0), (57.0, 23.001)])),
        throwsA(isA<CalcInputError>()));
    expect(() => polygonAreaM2(ring([(57.0, 23.0), (57.0, 23.0), (57.0, 23.0)])), throwsA(isA<CalcInputError>()));
    expect(() => polygonAreaM2(ring([(57.0, 23.0), (58.0, 23.0), (58.0, 24.0), (57.0, 24.0)])),
        throwsA(isA<CalcInputError>())); // ~11 000 km²
    expect(() => polygonAreaM2([const LatLon(95, 57), const LatLon(23, 57.1), const LatLon(23.1, 57.1)]),
        throwsA(isA<CalcInputError>()));
  });
}

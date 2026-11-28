import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Land suitability class for irrigated agriculture, General Soil Map of the
/// Sultanate of Oman (Ministry of Agriculture and Fisheries with FAO, 1990),
/// digitised by pipeline/atlas1990.
enum LandClass {
  /// Not suitable.
  n,

  /// Marginally suitable.
  s2,

  /// Highly to moderately suitable.
  s1,

  /// Oman land whose atlas sheet is not available yet.
  noSheet,
}

/// The atlas classes on a 0.01 degree grid (about 1.1 km).
class LandRaster {
  LandRaster({
    required this.width,
    required this.height,
    required this.values,
    this.originLon = 51.75,
    this.originLat = 26.5,
    this.deg = 0.01,
  }) : assert(values.length == width * height);

  final int width, height;

  /// Row-major, north row first: 0 none, 1 N, 2 S2, 3 S1, 4 no sheet.
  final Uint8List values;
  final double originLon, originLat, deg;

  static LandClass? decode(int v) => switch (v) {
        1 => LandClass.n,
        2 => LandClass.s2,
        3 => LandClass.s1,
        4 => LandClass.noSheet,
        _ => null,
      };

  LandClass? at(double lon, double lat) {
    final c = ((lon - originLon) / deg).floor(), r = ((originLat - lat) / deg).floor();
    if (c < 0 || r < 0 || c >= width || r >= height) return null;
    return decode(values[r * width + c]);
  }

  /// From the RGBA bytes of land_class_1990.png (gray = class x 60).
  factory LandRaster.fromRgba(Uint8List rgba, int width, int height) {
    final v = Uint8List(width * height);
    for (var i = 0; i < v.length; i++) {
      v[i] = (rgba[i * 4] / 60).round();
    }
    return LandRaster(width: width, height: height, values: v);
  }
}

final landRasterProvider = FutureProvider<LandRaster?>((ref) async {
  try {
    final bytes = await rootBundle.load('assets/map/land_class_1990.png');
    final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final r = LandRaster.fromRgba(data!.buffer.asUint8List(), image.width, image.height);
    image.dispose();
    return r;
  } catch (_) {
    return null; // the map works without the atlas layer
  }
});

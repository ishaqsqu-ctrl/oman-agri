import 'package:calc_engine/calc_engine.dart' show LatLon;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' as gl;
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import 'package:oman_agri/core/config.dart';

/// Base map for the farm journey: MapTiler satellite with place names when a
/// key is configured (owner decision, 2 Dec 2026), else OpenFreeMap streets.
String basemapStyle({String key = mapTilerKey}) => key.isEmpty
    ? 'https://tiles.openfreemap.org/styles/liberty'
    : 'https://api.maptiler.com/maps/hybrid/style.json?key=$key';

bool get hasSatellite => mapTilerKey.isNotEmpty;

/// What the journey asks of a map: show the farm point and the plot corners,
/// and report taps. Swapped for a plain widget in tests (no WebGL there).
typedef FarmMapBuilder = Widget Function({
  required LatLon center,
  required double zoom,
  required LatLon? point,
  required List<LatLon> corners,
  required ValueChanged<LatLon> onTap,
});

final farmMapBuilderProvider = Provider<FarmMapBuilder>((ref) => _maplibre);

Widget _maplibre({
  required LatLon center,
  required double zoom,
  required LatLon? point,
  required List<LatLon> corners,
  required ValueChanged<LatLon> onTap,
}) => MapLibreFarmMap(center: center, zoom: zoom, point: point, corners: corners, onTap: onTap);

class MapLibreFarmMap extends StatefulWidget {
  const MapLibreFarmMap({
    super.key,
    required this.center,
    required this.zoom,
    required this.point,
    required this.corners,
    required this.onTap,
  });
  final LatLon center;
  final double zoom;
  final LatLon? point;
  final List<LatLon> corners;
  final ValueChanged<LatLon> onTap;

  @override
  State<MapLibreFarmMap> createState() => _MapLibreFarmMapState();
}

class _MapLibreFarmMapState extends State<MapLibreFarmMap> {
  ml.MapLibreMapController? _c;
  bool _ready = false;

  static const _src = 'farm';

  /// Sand on dark satellite imagery, palm green on the light street map.
  static String get _edge => hasSatellite ? '#F5EFE3' : '#1F5E3B';

  Map<String, dynamic> _geojson() {
    final cs = widget.corners;
    final feats = <Map<String, dynamic>>[
      if (cs.length >= 3)
        {
          'type': 'Feature',
          'properties': {'kind': 'plot'},
          'geometry': {
            'type': 'Polygon',
            'coordinates': [
              [
                for (final p in [...cs, cs.first]) [p.lon, p.lat],
              ],
            ],
          },
        },
      if (cs.length == 2)
        {
          'type': 'Feature',
          'properties': {'kind': 'edge'},
          'geometry': {
            'type': 'LineString',
            'coordinates': [
              for (final p in cs) [p.lon, p.lat],
            ],
          },
        },
      for (final p in cs)
        {
          'type': 'Feature',
          'properties': {'kind': 'corner'},
          'geometry': {
            'type': 'Point',
            'coordinates': [p.lon, p.lat],
          },
        },
      if (widget.point != null && cs.isEmpty)
        {
          'type': 'Feature',
          'properties': {'kind': 'farm'},
          'geometry': {
            'type': 'Point',
            'coordinates': [widget.point!.lon, widget.point!.lat],
          },
        },
    ];
    return {'type': 'FeatureCollection', 'features': feats};
  }

  Future<void> _onStyle() async {
    final c = _c;
    if (c == null) return;
    await c.addGeoJsonSource(_src, _geojson());
    await c.addFillLayer(
      _src,
      'farm-fill',
      ml.FillLayerProperties(fillColor: _edge, fillOpacity: 0.25),
      filter: [
        '==',
        ['get', 'kind'],
        'plot',
      ],
    );
    await c.addLineLayer(
      _src,
      'farm-line',
      ml.LineLayerProperties(lineColor: _edge, lineWidth: 3),
      filter: [
        'any',
        [
          '==',
          ['get', 'kind'],
          'plot',
        ],
        [
          '==',
          ['get', 'kind'],
          'edge',
        ],
      ],
    );
    await c.addCircleLayer(
      _src,
      'farm-points',
      const ml.CircleLayerProperties(
        circleRadius: 7,
        circleColor: '#1F5E3B',
        circleStrokeColor: '#FFFFFF',
        circleStrokeWidth: 2,
      ),
      filter: [
        'any',
        [
          '==',
          ['get', 'kind'],
          'corner',
        ],
        [
          '==',
          ['get', 'kind'],
          'farm',
        ],
      ],
    );
    _ready = true;
  }

  @override
  void didUpdateWidget(MapLibreFarmMap old) {
    super.didUpdateWidget(old);
    if (_ready) _c?.setGeoJsonSource(_src, _geojson());
    if (old.center.lat != widget.center.lat || old.center.lon != widget.center.lon || old.zoom != widget.zoom) {
      _c?.animateCamera(ml.CameraUpdate.newLatLngZoom(ml.LatLng(widget.center.lat, widget.center.lon), widget.zoom));
    }
  }

  @override
  Widget build(BuildContext context) => ml.MapLibreMap(
    styleString: basemapStyle(),
    initialCameraPosition: ml.CameraPosition(
      target: ml.LatLng(widget.center.lat, widget.center.lon),
      zoom: widget.zoom,
    ),
    onMapCreated: (c) => _c = c,
    onStyleLoadedCallback: _onStyle,
    onMapClick: (_, ll) => widget.onTap(LatLon(ll.latitude, ll.longitude)),
    compassEnabled: false,
    rotateGesturesEnabled: false,
    tiltGesturesEnabled: false,
  );
}

/// The device's position, or null when location is off or refused.
/// Injectable for tests.
typedef Locate = Future<LatLon?> Function();

final locateProvider = Provider<Locate>((ref) => _locate);

Future<LatLon?> _locate() async {
  try {
    if (!await gl.Geolocator.isLocationServiceEnabled()) return null;
    var p = await gl.Geolocator.checkPermission();
    if (p == gl.LocationPermission.denied) p = await gl.Geolocator.requestPermission();
    if (p == gl.LocationPermission.denied || p == gl.LocationPermission.deniedForever) return null;
    final pos = await gl.Geolocator.getCurrentPosition(
      locationSettings: const gl.LocationSettings(accuracy: gl.LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
    );
    return LatLon(pos.latitude, pos.longitude);
  } catch (_) {
    return null;
  }
}

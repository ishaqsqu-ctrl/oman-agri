import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:oman_agri/core/motion.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/map/map_data.dart';
import 'package:oman_agri/features/map/map_labels.dart';
import 'package:oman_agri/features/map/suitability.dart';

/// Oman as a sculpted relief model: the elevation grid raised into a surface,
/// painted with the current layer, lit from the north-west, standing on a
/// slab over the sea. Drag to turn it, drag up/down to tilt, pinch or scroll
/// to zoom, tap a place to read it.
///
/// The model rises out of the flat map once when it first appears (it shows
/// that the colours sit on real mountains); afterwards it only moves when the
/// user moves it.
class Terrain3DView extends StatefulWidget {
  const Terrain3DView({
    super.key,
    required this.data,
    required this.colorOf,
    required this.colorKey,
    required this.onPick,
    this.picked,
    this.farm,
    this.names = const [],
    this.hint,
    this.resetLabel = '',
  });

  final String resetLabel;

  /// Overlay shown in a corner until the user moves the model.
  final Widget? hint;

  final MapData data;

  /// Surface colour of one cell for the current layer.
  final Color Function(EnvCell c) colorOf;

  /// Changes whenever [colorOf] would give different colours (layer, crop, month).
  final Object colorKey;
  final void Function(EnvCell? cell, double lon, double lat) onPick;
  final EnvCell? picked, farm;
  final List<PlaceName> names;

  @override
  State<Terrain3DView> createState() => _Terrain3DViewState();
}

class _Terrain3DViewState extends State<Terrain3DView> with TickerProviderStateMixin {
  static const _yaw0 = -0.32, _pitch0 = 0.92, _zoom0 = 1.0;
  double _yaw = _yaw0, _pitch = _pitch0, _zoom = _zoom0;

  /// 0 = flat top-down map, 1 = the full relief at the resting angle.
  late final AnimationController _rise = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  late final AnimationController _spin = AnimationController.unbounded(vsync: this)..addListener(_onSpin);
  late final AnimationController _home = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  (double, double, double)? _homeFrom;
  double _spinLast = 0, _zoomStart = 1;
  final _geo = _Geometry();
  final _hits = _HitTable();

  @override
  void initState() {
    super.initState();
    _home.addListener(() {
      final f = _homeFrom;
      if (f == null) return;
      final t = Motion.easeOut.transform(_home.value);
      setState(() {
        _yaw = ui.lerpDouble(f.$1, _yaw0, t)!;
        _pitch = ui.lerpDouble(f.$2, _pitch0, t)!;
        _zoom = ui.lerpDouble(f.$3, _zoom0, t)!;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_rise.value == 0 && !_rise.isAnimating) {
      if (Motion.reduced(context)) {
        _rise.value = 1;
      } else {
        _rise.forward();
      }
    }
  }

  @override
  void dispose() {
    _rise.dispose();
    _spin.dispose();
    _home.dispose();
    super.dispose();
  }

  void _onSpin() {
    final v = _spin.value;
    setState(() => _yaw += v - _spinLast);
    _spinLast = v;
  }

  void _resetView() {
    _spin.stop();
    _homeFrom = (_wrap(_yaw), _pitch, _zoom);
    _home.forward(from: 0);
  }

  static double _wrap(double a) => (a + math.pi) % (2 * math.pi) - math.pi;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: theme.colorScheme.outlineVariant),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark ? const [Color(0xFF16262B), Color(0xFF0F1B1F)] : const [Color(0xFFEAF2F1), Color(0xFFD5E5E8)],
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: AspectRatio(
          aspectRatio: 0.92,
          child: LayoutBuilder(
            builder: (context, box) {
              final size = box.biggest;
              final view = Listener(
                onPointerSignal: (e) {
                  if (e is PointerScrollEvent) {
                    setState(() => _zoom = (_zoom * math.exp(-e.scrollDelta.dy / 600)).clamp(0.7, 3.2));
                  }
                },
                child: GestureDetector(
                  key: const ValueKey('map-3d'),
                  onScaleStart: (_) {
                    _spin.stop();
                    _home.stop();
                    _zoomStart = _zoom;
                  },
                  onScaleUpdate: (d) => setState(() {
                    if (d.pointerCount > 1) {
                      _zoom = (_zoomStart * d.scale).clamp(0.7, 3.2);
                    } else {
                      _yaw += d.focalPointDelta.dx * 0.009;
                      _pitch = (_pitch - d.focalPointDelta.dy * 0.006).clamp(0.30, math.pi / 2 - 0.02);
                    }
                  }),
                  onScaleEnd: (d) {
                    // Let a flick keep turning the model and slow to rest.
                    final vx = d.velocity.pixelsPerSecond.dx * 0.009;
                    if (vx.abs() < 0.4 || Motion.reduced(context)) return;
                    _spinLast = 0;
                    _spin.value = 0;
                    _spin.animateWith(FrictionSimulation(0.12, 0, vx));
                  },
                  onTapUp: (e) {
                    final c = _hits.pick(e.localPosition, widget.data);
                    final d = widget.data;
                    widget.onPick(c, c == null ? 0 : d.lonOf(c), c == null ? 0 : d.latOf(c));
                  },
                  child: AnimatedBuilder(
                    animation: _rise,
                    builder: (context, _) {
                      final r = Motion.easeOut.transform(_rise.value);
                      return CustomPaint(
                        size: size,
                        painter: _TerrainPainter(
                          data: widget.data,
                          geo: _geo,
                          hits: _hits,
                          colorOf: widget.colorOf,
                          colorKey: (widget.colorKey, dark),
                          yaw: ui.lerpDouble(0, _yaw, r)!,
                          pitch: ui.lerpDouble(math.pi / 2 - 0.02, _pitch, r)!,
                          zoom: _zoom,
                          relief: r,
                          dark: dark,
                          picked: widget.picked,
                          farm: widget.farm,
                          names: widget.names,
                          arabic: arabic,
                          pinColor: DataColors.of(context).water,
                        ),
                      );
                    },
                  ),
                ),
              );
              return Stack(
                children: [
                  Positioned.fill(child: view),
                  if (widget.hint != null) Positioned(right: 10, bottom: 10, child: IgnorePointer(child: widget.hint!)),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: IconButton.filledTonal(
                      key: const ValueKey('map-3d-reset'),
                      tooltip: widget.resetLabel,
                      onPressed: _resetView,
                      icon: const Icon(Icons.threed_rotation_rounded),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Per-data geometry that never changes with the view: positions, normals,
/// colours, and which quads and coast walls exist.
class _Geometry {
  Object? dataKey, colorKey;
  late int cols, rows;
  late Float32List x, z, y; // model space per grid node
  late Float32List light; // 0..1 per node
  late Int32List color; // ARGB per node, lit
  late Uint8List land; // 1 where a cell exists
  late Int32List quads; // node index of each quad's top-left
  late List<_Ring> coast; // coastline in model space
  double maxY = 0.1;

  static const slab = 0.035; // thickness of the model's base below sea level

  void ensure(MapData d, Object colorKey, Color Function(EnvCell) colorOf, bool dark) {
    if (!identical(dataKey, d)) {
      dataKey = d;
      this.colorKey = null;
      cols = d.cols;
      rows = d.rows;
      final n = cols * rows;
      x = Float32List(n);
      z = Float32List(n);
      y = Float32List(n);
      land = Uint8List(n);
      final u = 1 / math.max(cols, rows);
      // Real proportions: a degree of longitude is shorter than one of latitude here.
      final kx = math.cos(21 * math.pi / 180);
      var top = 1;
      for (final c in d.cells) {
        top = math.max(top, c.elev);
      }
      // Relief exaggerated so the Hajar and Dhofar read as mountains, not lint.
      final vs = 0.11 / top;
      maxY = 0.11;
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          final i = r * cols + c;
          x[i] = (c - cols / 2) * u * kx;
          z[i] = (r - rows / 2) * u;
        }
      }
      for (final c in d.cells) {
        final i = c.row * cols + c.col;
        land[i] = 1;
        y[i] = math.max(0, c.elev) * vs;
      }
      // Light from the north-west, 40° up: per-node Lambert from neighbours.
      light = Float32List(n);
      final lx = -0.55, ly = 0.64, lz = -0.55;
      final ln = math.sqrt(lx * lx + ly * ly + lz * lz);
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          final i = r * cols + c;
          if (land[i] == 0) continue;
          double h(int rr, int cc) {
            final j = rr.clamp(0, rows - 1) * cols + cc.clamp(0, cols - 1);
            return land[j] == 1 ? y[j] : y[i];
          }

          final dx = (h(r, c + 1) - h(r, c - 1)) / (2 * u * kx);
          final dz = (h(r + 1, c) - h(r - 1, c)) / (2 * u);
          // Normal of y = f(x, z) is (-dx, 1, -dz).
          final nl = math.sqrt(dx * dx + 1 + dz * dz);
          final dot = (-dx * lx + ly - dz * lz) / (nl * ln);
          light[i] = (0.55 + 0.6 * dot).clamp(0.35, 1.15);
        }
      }
      final q = <int>[];
      bool cell(int r, int c) => r >= 0 && c >= 0 && r < rows && c < cols && land[r * cols + c] == 1;
      bool quad(int r, int c) => cell(r, c) && cell(r, c + 1) && cell(r + 1, c) && cell(r + 1, c + 1);
      for (var r = 0; r + 1 < rows; r++) {
        for (var c = 0; c + 1 < cols; c++) {
          if (!quad(r, c)) continue;
          final i = r * cols + c;
          q.add(i);
        }
      }
      quads = Int32List.fromList(q);
      coast = [
        for (final ring in d.outline)
          if (ring.length > 2)
            _Ring.of([
              for (final p in ring)
                Offset(
                  ((p.dx - d.originLon) / d.cellDeg - 0.5 - cols / 2) * u * kx,
                  ((d.originLat - p.dy) / d.cellDeg - 0.5 - rows / 2) * u,
                ),
            ]),
      ];
    }
    if (this.colorKey != colorKey) {
      this.colorKey = colorKey;
      color = Int32List(cols * rows);
      for (final c in d.cells) {
        final i = c.row * cols + c.col;
        final base = colorOf(c);
        final l = light[i];
        int ch(double v) => (v * l).round().clamp(0, 255);
        color[i] = (0xFF << 24) | (ch(base.r * 255) << 16) | (ch(base.g * 255) << 8) | ch(base.b * 255);
      }
    }
  }
}

class _Ring {
  _Ring(this.x, this.z, this.ccw);
  final Float32List x, z;

  /// Winding in the (x, z) plane, which decides which side is outward.
  final bool ccw;

  factory _Ring.of(List<Offset> p) {
    var a = 0.0;
    for (var i = 0; i < p.length; i++) {
      final j = (i + 1) % p.length;
      a += p[i].dx * p[j].dy - p[j].dx * p[i].dy;
    }
    return _Ring(
      Float32List.fromList([for (final o in p) o.dx]),
      Float32List.fromList([for (final o in p) o.dy]),
      a > 0,
    );
  }
}

/// Screen positions of cell centres from the last frame, for tapping.
class _HitTable {
  Float32List? sx, sy, depth;

  EnvCell? pick(Offset p, MapData d) {
    final xs = sx, ys = sy, ds = depth;
    if (xs == null || ys == null || ds == null) return null;
    var best = -1;
    var bestDepth = double.infinity;
    var bestDist = double.infinity;
    for (var i = 0; i < xs.length; i++) {
      if (ds[i] <= 0) continue;
      final dx = xs[i] - p.dx, dy = ys[i] - p.dy;
      final dist = dx * dx + dy * dy;
      if (dist > 14 * 14) continue;
      // Among the cells under the finger, the nearest to the eye wins.
      if (ds[i] < bestDepth - 0.01 || (ds[i] - bestDepth).abs() <= 0.01 && dist < bestDist) {
        best = i;
        bestDepth = ds[i];
        bestDist = dist;
      }
    }
    if (best < 0) return null;
    return d.at(best % d.cols, best ~/ d.cols);
  }
}

class _TerrainPainter extends CustomPainter {
  _TerrainPainter({
    required this.data,
    required this.geo,
    required this.hits,
    required this.colorOf,
    required this.colorKey,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.relief,
    required this.dark,
    required this.picked,
    required this.farm,
    required this.names,
    required this.arabic,
    required this.pinColor,
  });

  final MapData data;
  final _Geometry geo;
  final _HitTable hits;
  final Color Function(EnvCell) colorOf;
  final Object colorKey;
  final double yaw, pitch, zoom, relief;
  final bool dark, arabic;
  final EnvCell? picked, farm;
  final List<PlaceName> names;
  final Color pinColor;

  static const _eye = 2.6; // camera distance, in model widths

  @override
  void paint(Canvas canvas, Size size) {
    geo.ensure(data, colorKey, colorOf, dark);
    final n = geo.cols * geo.rows;
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final cp = math.cos(pitch), sp = math.sin(pitch);
    final scale = size.width * 0.86 * zoom;
    final ox = size.width / 2, oy = size.height * 0.53;

    // Project every node once.
    final px = Float32List(n), py = Float32List(n), pd = Float32List(n);
    void project(int i, double x, double yv, double z) {
      final xr = x * cy - z * sy;
      final zr = x * sy + z * cy;
      final depth = _eye - (zr * cp + yv * sp);
      final f = _eye / depth;
      px[i] = ox + xr * scale * f;
      py[i] = oy + (zr * sp - yv * cp) * scale * f;
      pd[i] = depth;
    }

    for (var i = 0; i < n; i++) {
      if (geo.land[i] == 1) project(i, geo.x[i], geo.y[i] * relief, geo.z[i]);
    }
    hits
      ..sx = px
      ..sy = py
      ..depth = Float32List.fromList([for (var i = 0; i < n; i++) geo.land[i] == 1 ? pd[i] : -1]);

    Offset at(double x, double yv, double z) {
      final xr = x * cy - z * sy;
      final zr = x * sy + z * cy;
      final depth = _eye - (zr * cp + yv * sp);
      final f = _eye / depth;
      return Offset(ox + xr * scale * f, oy + (zr * sp - yv * cp) * scale * f);
    }

    // A soft shadow on the sea under the model.
    canvas.drawOval(
      Rect.fromCenter(center: at(0.02, -_Geometry.slab, 0.04), width: scale * 0.62, height: scale * 0.62 * sp * 0.9),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.35 : 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // The base: the coastline cut as a slab of earth, its sides showing
    // where they face the eye, its top at sea level under the terrain.
    final wallTop = dark ? const Color(0xFF7A6248) : const Color(0xFFC9A77F);
    final wallLow = dark ? const Color(0xFF3B2F25) : const Color(0xFF8A6A4C);
    final baseTop = dark ? const Color(0xFF55604F) : const Color(0xFFD9D3B8);
    final sides = <(double, List<double>, List<int>)>[];
    final lo = wallLow.toARGB32();
    for (final ring in geo.coast) {
      final m = ring.x.length;
      final top = [for (var k = 0; k < m; k++) at(ring.x[k], 0, ring.z[k])];
      final bot = [for (var k = 0; k < m; k++) at(ring.x[k], -_Geometry.slab, ring.z[k])];
      for (var k = 0; k < m; k++) {
        final k2 = (k + 1) % m;
        final ex = ring.x[k2] - ring.x[k], ez = ring.z[k2] - ring.z[k];
        final nx = ring.ccw ? ez : -ez, nz = ring.ccw ? -ex : ex;
        if (nx * sy + nz * cy <= 0) continue; // faces away
        // Lit from the north-west: west- and north-facing sides are brighter.
        final len = math.sqrt(nx * nx + nz * nz);
        final lit = (0.78 + 0.22 * ((-nx - nz) / (len * 1.414))).clamp(0.6, 1.0);
        final t = Color.lerp(wallLow, wallTop, lit)!.toARGB32();
        final mx = (ring.x[k] + ring.x[k2]) / 2, mz = (ring.z[k] + ring.z[k2]) / 2;
        final depth = _eye - ((mx * sy + mz * cy) * cp);
        sides.add((
          depth,
          [
            top[k].dx,
            top[k].dy,
            top[k2].dx,
            top[k2].dy,
            bot[k].dx,
            bot[k].dy,
            top[k2].dx,
            top[k2].dy,
            bot[k2].dx,
            bot[k2].dy,
            bot[k].dx,
            bot[k].dy,
          ],
          [t, t, lo, t, lo, lo],
        ));
      }
    }
    sides.sort((a, b) => b.$1.compareTo(a.$1));
    final verts = <double>[];
    final cols = <int>[];
    for (final s in sides) {
      verts.addAll(s.$2);
      cols.addAll(s.$3);
    }
    if (verts.isNotEmpty) {
      final v = ui.Vertices.raw(ui.VertexMode.triangles, Float32List.fromList(verts), colors: Int32List.fromList(cols));
      canvas.drawVertices(v, BlendMode.dst, Paint());
      v.dispose();
      verts.clear();
      cols.clear();
    }
    final basePath = Path();
    for (final ring in geo.coast) {
      basePath.addPolygon([for (var k = 0; k < ring.x.length; k++) at(ring.x[k], 0, ring.z[k])], true);
    }
    canvas.drawPath(basePath, Paint()..color = baseTop);
    canvas.drawPath(
      basePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: dark ? 0.12 : 0.6),
    );

    // Terrain quads, far to near.
    final q = geo.quads;
    final keys = Float64List(q.length);
    final order = List<int>.generate(q.length, (i) => i);
    for (var k = 0; k < q.length; k++) {
      final i = q[k];
      keys[k] = (pd[i] + pd[i + 1] + pd[i + geo.cols] + pd[i + geo.cols + 1]) / 4;
    }
    order.sort((a, b) => keys[b].compareTo(keys[a]));
    for (final f in order) {
      final i = q[f];
      final a = i, b = i + 1, c = i + geo.cols, d = i + geo.cols + 1;
      verts
        ..addAll([px[a], py[a], px[b], py[b], px[c], py[c]])
        ..addAll([px[b], py[b], px[d], py[d], px[c], py[c]]);
      cols
        ..addAll([geo.color[a], geo.color[b], geo.color[c]])
        ..addAll([geo.color[b], geo.color[d], geo.color[c]]);
    }
    if (verts.isNotEmpty) {
      final v = ui.Vertices.raw(ui.VertexMode.triangles, Float32List.fromList(verts), colors: Int32List.fromList(cols));
      canvas.drawVertices(v, BlendMode.dst, Paint());
      v.dispose();
    }

    // Markers stand on the surface: a stem up from the ground, a head on top.
    Offset ground(EnvCell c) {
      final i = c.row * geo.cols + c.col;
      return Offset(px[i], py[i]);
    }

    Offset above(EnvCell c, double h) {
      final i = c.row * geo.cols + c.col;
      return at(geo.x[i], geo.y[i] * relief + h, geo.z[i]);
    }

    // Main towns, small and quiet, so the relief stays the subject.
    final tp = TextPainter(textDirection: TextDirection.rtl);
    final taken = <Rect>[];
    for (final p in names) {
      if (p.rank != 1 || !p.isWilayat) continue;
      final c = data.cellAt(p.lat, p.lon);
      if (c == null) continue;
      final g = ground(c);
      final h = above(c, 0.03);
      canvas.drawLine(
        g,
        h,
        Paint()
          ..color = (dark ? Colors.white : const Color(0xFF263A33)).withValues(alpha: 0.55)
          ..strokeWidth = 1,
      );
      canvas.drawCircle(h, 2.6, Paint()..color = dark ? Colors.white : const Color(0xFF263A33));
      tp
        ..text = TextSpan(
          text: arabic ? p.nameAr : p.nameEn,
          style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: dark ? Colors.white : const Color(0xFF1F2E29),
            shadows: [Shadow(color: (dark ? Colors.black : Colors.white).withValues(alpha: 0.9), blurRadius: 4)],
          ),
        )
        ..layout();
      final box = (h + Offset(-tp.width / 2, -tp.height - 3)) & tp.size;
      if (taken.any((r) => r.overlaps(box.inflate(2)))) continue;
      taken.add(box);
      tp.paint(canvas, box.topLeft);
    }

    void pin(EnvCell c, Color color, double height) {
      final g = ground(c);
      final h = above(c, height);
      canvas.drawLine(
        g,
        h,
        Paint()
          ..color = color
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(g, 3, Paint()..color = color.withValues(alpha: 0.5));
      canvas.drawCircle(h, 7.5, Paint()..color = Colors.white);
      canvas.drawCircle(h, 5, Paint()..color = color);
    }

    final f = farm;
    if (f != null) pin(f, pinColor, 0.075);
    final p = picked;
    if (p != null) pin(p, dark ? Colors.white : const Color(0xFF1F2E29), 0.06);
  }

  @override
  bool shouldRepaint(covariant _TerrainPainter o) =>
      o.yaw != yaw ||
      o.pitch != pitch ||
      o.zoom != zoom ||
      o.relief != relief ||
      o.colorKey != colorKey ||
      o.picked != picked ||
      o.farm != farm ||
      o.dark != dark ||
      o.data != data;
}

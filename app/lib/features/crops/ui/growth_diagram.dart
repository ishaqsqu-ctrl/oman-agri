import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// Where each growth stage sits across the drawing, as (start, end)
/// fractions of the width. Widths follow the stage lengths in days, but no
/// stage is drawn narrower than [minShare], so a short first stage still has
/// room for its plant.
List<(double, double)> stageSpans(List<int> days, {double minShare = 0.16}) {
  if (days.isEmpty) return const [];
  final total = days.fold<int>(0, (a, b) => a + b);
  final shares = [for (final d in days) total <= 0 ? 1.0 : math.max(d / total, minShare)];
  final sum = shares.fold<double>(0, (a, b) => a + b);
  final out = <(double, double)>[];
  var x = 0.0;
  for (final s in shares) {
    final w = s / sum;
    out.add((x, x + w));
    x += w;
  }
  return out;
}

/// Where day [day] since planting falls on the drawing (0..1), inside the
/// span of the stage it belongs to. Past the end of the cycle it sits at the
/// end; before planting it is null.
double? dayPosition(List<int> days, List<(double, double)> spans, int day) {
  if (day < 0 || days.isEmpty || spans.length != days.length) return null;
  var start = 0;
  for (var i = 0; i < days.length; i++) {
    final d = days[i];
    if (day < start + d) {
      final f = d <= 0 ? 0.0 : (day - start) / d;
      return spans[i].$1 + f * (spans[i].$2 - spans[i].$1);
    }
    start += d;
  }
  return 1.0;
}

/// The parts the drawing numbers, in the order of the legend.
enum PlantPart { root, stem, leaf, flower, fruit }

String plantPartName(AppLocalizations l, PlantPart p, {required bool woody}) => switch (p) {
  PlantPart.root => l.partRoot,
  PlantPart.stem => woody ? l.partTrunk : l.partStem,
  PlantPart.leaf => woody ? l.partCanopy : l.partLeaf,
  PlantPart.flower => l.partFlower,
  PlantPart.fruit => l.partFruit,
};

/// A drawn, labelled figure of the crop growing through its stages, in the
/// manner of a textbook plate: one plant per stage on a shared ground line,
/// root below and shoot above, with numbered callouts on the parts and a
/// legend under it. The stage band carries the same numbers as the stage list
/// below, and the farmer's day is marked when the crop is planted.
///
/// Only stage lengths are used (FAO-56, already in the crop's data); the
/// plant shapes are schematic and carry no measurements.
class GrowthDiagram extends StatelessWidget {
  const GrowthDiagram({super.key, required this.days, required this.woody, required this.accent, this.age});

  /// Days per stage, in order (initial, development, mid, late).
  final List<int> days;

  /// Trees and perennials are drawn with a trunk and a crown.
  final bool woody;
  final Color accent;

  /// Days since the farmer planted this crop, if they did.
  final int? age;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final data = DataColors.of(context);
    final total = days.fold<int>(0, (a, b) => a + b);
    final spans = stageSpans(days);
    final marker = age == null ? null : dayPosition(days, spans, age!);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final colors = _PlateColors(
      leaf: dark ? Palette.darkPalm : Palette.palmGreen,
      stem: dark ? const Color(0xFF7FB394) : Palette.terraceMid,
      soil: dark ? const Color(0xFF3A2F22) : Palette.saroojSoft,
      soilLine: dark ? Palette.darkSarooj : Palette.sarooj,
      root: dark ? const Color(0xFFC9A577) : Palette.saroojText,
      flower: dark ? const Color(0xFFF2C66D) : const Color(0xFFE0A22B),
      fruit: data.alert,
      accent: accent,
      ink: theme.colorScheme.onSurface,
      muted: theme.colorScheme.outline,
      paper: theme.colorScheme.surface,
    );
    final parts = [
      PlantPart.root,
      PlantPart.stem,
      PlantPart.leaf,
      if (days.length >= 3) PlantPart.flower,
      if (days.length >= 4) PlantPart.fruit,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: l10n.growthDiagramSemantics(total),
          child: ExcludeSemantics(
            child: Container(
              key: const ValueKey('growth-diagram'),
              decoration: BoxDecoration(
                color: colors.paper,
                borderRadius: BorderRadius.circular(Radii.tile),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
              child: SizedBox(
                height: 232,
                child: CustomPaint(
                  painter: _PlatePainter(
                    days: days,
                    spans: spans,
                    woody: woody,
                    rtl: rtl,
                    colors: colors,
                    marker: marker,
                    markerLabel: age == null ? null : l10n.growthYouAreHere(age!),
                    startLabel: l10n.growthDay(0),
                    labelStyle: theme.textTheme.labelMedium!,
                    textDirection: Directionality.of(context),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            for (final p in parts)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Badge(n: p.index + 1, color: colors.accent, onColor: colors.paper),
                  const SizedBox(width: 6),
                  Text(plantPartName(l10n, p, woody: woody), style: theme.textTheme.bodyMedium),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.n, required this.color, required this.onColor});
  final int n;
  final Color color, onColor;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    alignment: Alignment.center,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    child: Text('$n', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: onColor)),
  );
}

@immutable
class _PlateColors {
  const _PlateColors({
    required this.leaf,
    required this.stem,
    required this.soil,
    required this.soilLine,
    required this.root,
    required this.flower,
    required this.fruit,
    required this.accent,
    required this.ink,
    required this.muted,
    required this.paper,
  });
  final Color leaf, stem, soil, soilLine, root, flower, fruit, accent, ink, muted, paper;

  @override
  bool operator ==(Object o) =>
      o is _PlateColors &&
      o.leaf == leaf &&
      o.stem == stem &&
      o.soil == soil &&
      o.soilLine == soilLine &&
      o.root == root &&
      o.flower == flower &&
      o.fruit == fruit &&
      o.accent == accent &&
      o.ink == ink &&
      o.muted == muted &&
      o.paper == paper;

  @override
  int get hashCode => Object.hash(leaf, stem, soil, soilLine, root, flower, fruit, accent, ink, muted, paper);
}

class _PlatePainter extends CustomPainter {
  _PlatePainter({
    required this.days,
    required this.spans,
    required this.woody,
    required this.rtl,
    required this.colors,
    required this.marker,
    required this.markerLabel,
    required this.startLabel,
    required this.labelStyle,
    required this.textDirection,
  });

  final List<int> days;
  final List<(double, double)> spans;
  final bool woody, rtl;
  final _PlateColors colors;
  final double? marker;
  final String? markerLabel;
  final String startLabel;
  final TextStyle labelStyle;
  final TextDirection textDirection;

  // Vertical layout, top to bottom.
  static const _labelTop = 0.0;
  static const _ground = 150.0;
  static const _soilBottom = 186.0;
  static const _bandTop = 194.0;
  static const _bandH = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // Time runs in the reading direction: right to left in Arabic. The far
    // end keeps a gutter for the numbered callouts.
    const gutter = 30.0;
    final plate = w - gutter;
    double x(double f) => rtl ? gutter + plate * (1 - f) : plate * f;
    final gutterX = rtl ? gutter / 2 : w - gutter / 2;

    // Soil, with a few grains, and the ground line.
    canvas.drawRect(Rect.fromLTRB(0, _ground, w, _soilBottom), Paint()..color = colors.soil);
    final grain = Paint()..color = colors.soilLine.withValues(alpha: 0.35);
    final rnd = math.Random(7);
    for (var i = 0; i < (w / 9).round(); i++) {
      canvas.drawCircle(
        Offset(rnd.nextDouble() * w, _ground + 6 + rnd.nextDouble() * (_soilBottom - _ground - 10)),
        0.9 + rnd.nextDouble(),
        grain,
      );
    }
    canvas.drawLine(
      Offset(0, _ground),
      Offset(w, _ground),
      Paint()
        ..color = colors.soilLine
        ..strokeWidth = 1.5,
    );

    // One plant per stage, larger as the season goes on.
    final n = spans.length;
    final badges = <PlantPart, Offset>{};
    // Size limits come from the narrowest column, so a later plant is never
    // drawn smaller than an earlier one.
    final colW = spans.map((s) => (s.$2 - s.$1) * plate).reduce(math.min);
    for (var i = 0; i < n; i++) {
      final (a, b) = spans[i];
      final cx = x((a + b) / 2);
      final g = (i + 1) / n;
      final found = woody ? _tree(canvas, cx, g, i, n, colW) : _herb(canvas, cx, g, i, n, colW);
      // Number each part where it is first fully shown.
      for (final e in found.entries) {
        badges[e.key] = e.value;
      }
    }

    // Stage band: same numbers as the stage list, boundaries ticked with days.
    // Day 0 and the last day are always written; a middle tick is skipped
    // when it would touch a label already written.
    const tickY = _bandTop + _bandH + 2;
    final taken = <Rect>[
      _text(canvas, startLabel, Offset(x(0), tickY), color: colors.muted, top: true, alignStart: true),
    ];
    final total = days.fold<int>(0, (a, b) => a + b);
    taken.add(_text(canvas, '$total', Offset(x(1), tickY), color: colors.muted, center: true, top: true));
    var day = 0;
    for (var i = 0; i < n; i++) {
      final (a, b) = spans[i];
      final r = Rect.fromLTRB(math.min(x(a), x(b)) + 1, _bandTop, math.max(x(a), x(b)) - 1, _bandTop + _bandH);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(6)),
        Paint()..color = colors.accent.withValues(alpha: i.isEven ? 0.85 : 0.55),
      );
      _text(canvas, '${i + 1}', r.center, color: colors.paper, center: true, bold: true);
      day += days[i];
      if (i < n - 1) {
        final tp = _tp('$day', colors.muted);
        final rect = Rect.fromLTWH(x(b) - tp.width / 2, tickY, tp.width, tp.height).inflate(3);
        if (!taken.any(rect.overlaps)) {
          taken.add(rect);
          tp.paint(canvas, rect.topLeft + const Offset(3, 3));
        }
      }
    }

    // The farmer's day.
    if (marker != null) {
      final mx = x(marker!).clamp(2.0, w - 2.0);
      final dash = Paint()
        ..color = colors.accent
        ..strokeWidth = 1.6;
      for (var y = 22.0; y < _bandTop + _bandH; y += 7) {
        canvas.drawLine(Offset(mx, y), Offset(mx, math.min(y + 4, _bandTop + _bandH)), dash);
      }
      if (markerLabel != null) _pill(canvas, markerLabel!, Offset(mx, _labelTop), w);
    }

    // Numbered callouts in the gutter, joined to their parts by thin leader
    // lines, as on a botanical plate. Kept at least 21 px apart.
    final ordered = badges.entries.toList()..sort((a, b) => a.value.dy.compareTo(b.value.dy));
    var lastY = -100.0;
    for (final e in ordered) {
      final at = e.value;
      final y = math.max(at.dy, lastY + 21).clamp(12.0, _soilBottom - 4);
      lastY = y;
      final to = Offset(gutterX, y);
      canvas.drawLine(
        at,
        to,
        Paint()
          ..color = colors.ink.withValues(alpha: 0.55)
          ..strokeWidth = 1,
      );
      canvas.drawCircle(at, 2, Paint()..color = colors.ink.withValues(alpha: 0.7));
      canvas.drawCircle(to, 9, Paint()..color = colors.accent);
      _text(canvas, '${e.key.index + 1}', to, color: colors.paper, center: true, bold: true);
    }
  }

  /// A herbaceous plant: stem, paired leaves, flower from the third stage,
  /// fruit in the last; roots spread with age. Returns where parts sit.
  Map<PlantPart, Offset> _herb(Canvas c, double cx, double g, int i, int n, double colW) {
    final out = <PlantPart, Offset>{};
    final h = 18 + 96 * g;
    final top = Offset(cx, _ground - h);
    final stem = Paint()
      ..color = colors.stem
      ..strokeWidth = 2 + 1.5 * g
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(cx, _ground)
      ..quadraticBezierTo(cx + 5 * g, _ground - h / 2, top.dx, top.dy);
    c.drawPath(path, stem);
    _roots(c, cx, g);
    if (i == n - 1) out[PlantPart.root] = Offset(cx + 6, _ground + 18 * g + 6);
    if (i == n - 1) out[PlantPart.stem] = Offset(cx + 2, _ground - h * 0.35);

    final leaf = Paint()..color = colors.leaf;
    final pairs = i == 0 ? 1 : math.min(1 + i * 2, 5);
    final maxSpread = math.min(colW * 0.42, 34.0);
    for (var k = 0; k < pairs; k++) {
      final t = pairs == 1 ? 0.9 : 0.3 + 0.6 * k / (pairs - 1);
      final y = _ground - h * t;
      final len = (i == 0 ? 9 : 10 + 10 * g) * (1.1 - 0.35 * t);
      final l = math.min(len, maxSpread);
      _leaf(c, Offset(cx, y), l, -0.5, leaf);
      _leaf(c, Offset(cx, y), l, math.pi + 0.5, leaf);
      if (i == n - 1 && k == pairs ~/ 2) out[PlantPart.leaf] = Offset(cx + l * 0.8, y - l * 0.35);
    }
    if (i >= n - 2 && n >= 3) {
      final f = Offset(top.dx, top.dy - 3);
      _flower(c, f, 4 + 2 * g);
      if (i == n - 1) out[PlantPart.flower] = f;
    }
    if (i == n - 1 && n >= 4) {
      final p = Paint()..color = colors.fruit;
      final r = 4.5 + 2 * g;
      final f1 = Offset(cx - 10, _ground - h * 0.58);
      final f2 = Offset(cx + 9, _ground - h * 0.72);
      for (final f in [f1, f2]) {
        c.drawLine(
          Offset(cx, f.dy - r - 4),
          f,
          Paint()
            ..color = colors.stem
            ..strokeWidth = 1.2,
        );
        c.drawCircle(f, r, p);
        c.drawCircle(
          f.translate(-r * 0.35, -r * 0.35),
          r * 0.25,
          Paint()..color = Colors.white.withValues(alpha: 0.45),
        );
      }
      out[PlantPart.fruit] = f2;
    }
    return out;
  }

  /// A woody plant: trunk and crown that widen with age; blossom and fruit
  /// sit on the crown.
  Map<PlantPart, Offset> _tree(Canvas c, double cx, double g, int i, int n, double colW) {
    final out = <PlantPart, Offset>{};
    final h = 14 + 64 * g;
    final r = math.min(8 + 26 * g, colW * 0.42);
    final trunk = Paint()
      ..color = colors.root
      ..strokeWidth = 2 + 4 * g
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(cx, _ground), Offset(cx, _ground - h), trunk);
    _roots(c, cx, g);
    final crown = Offset(cx, _ground - h - r * 0.6);
    final leaf = Paint()..color = colors.leaf;
    c.drawCircle(crown, r, leaf);
    c.drawCircle(crown.translate(-r * 0.55, r * 0.25), r * 0.62, leaf);
    c.drawCircle(crown.translate(r * 0.55, r * 0.25), r * 0.62, leaf);
    c.drawCircle(crown.translate(-r * 0.3, -r * 0.3), r * 0.35, Paint()..color = Colors.white.withValues(alpha: 0.10));
    if (i == n - 1) {
      out[PlantPart.root] = Offset(cx + 6, _ground + 18 * g + 6);
      out[PlantPart.stem] = Offset(cx + 2, _ground - h * 0.4);
      out[PlantPart.leaf] = crown.translate(r * 0.7, -r * 0.5);
    }
    if (i >= n - 2 && n >= 3) {
      for (final o in [const Offset(-0.5, -0.3), const Offset(0.35, -0.55), const Offset(0.1, 0.2)]) {
        _flower(c, crown + Offset(o.dx * r, o.dy * r), 2.5 + 1.5 * g);
      }
      if (i == n - 1) out[PlantPart.flower] = crown + Offset(0.35 * r, -0.55 * r);
    }
    if (i == n - 1 && n >= 4) {
      final p = Paint()..color = colors.fruit;
      for (final o in [const Offset(-0.45, 0.45), const Offset(0.5, 0.35), const Offset(0.0, 0.7)]) {
        c.drawCircle(crown + Offset(o.dx * r, o.dy * r), 3.5 + 1.5 * g, p);
      }
      out[PlantPart.fruit] = crown + Offset(0.5 * r, 0.35 * r);
    }
    return out;
  }

  void _roots(Canvas c, double cx, double g) {
    final p = Paint()
      ..color = colors.root
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final depth = 8 + 22 * g;
    c.drawLine(Offset(cx, _ground), Offset(cx, _ground + depth), p);
    final branches = (2 + 4 * g).round();
    for (var k = 1; k <= branches; k++) {
      final y = _ground + depth * k / (branches + 1);
      final len = (6 + 10 * g) * (1 - k / (branches + 2));
      c.drawLine(Offset(cx, y), Offset(cx - len, y + len * 0.6), p);
      c.drawLine(Offset(cx, y), Offset(cx + len, y + len * 0.6), p);
    }
  }

  void _leaf(Canvas c, Offset base, double len, double angle, Paint p) {
    c.save();
    c.translate(base.dx, base.dy);
    c.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(len * 0.5, -len * 0.42, len, 0)
      ..quadraticBezierTo(len * 0.5, len * 0.42, 0, 0)
      ..close();
    c.drawPath(path, p);
    c.drawLine(
      Offset.zero,
      Offset(len * 0.85, 0),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..strokeWidth = 0.8,
    );
    c.restore();
  }

  void _flower(Canvas c, Offset at, double r) {
    final petal = Paint()..color = colors.flower;
    for (var k = 0; k < 5; k++) {
      final a = k * 2 * math.pi / 5 - math.pi / 2;
      c.drawCircle(at + Offset(math.cos(a), math.sin(a)) * r * 0.8, r * 0.55, petal);
    }
    c.drawCircle(at, r * 0.4, Paint()..color = colors.root);
  }

  void _pill(Canvas c, String s, Offset anchor, double w) {
    final tp = _tp(s, colors.paper, bold: true);
    final pw = tp.width + 16;
    final double left = (anchor.dx - pw / 2).clamp(0.0, math.max(0.0, w - pw)).toDouble();
    final r = RRect.fromRectAndRadius(Rect.fromLTWH(left, anchor.dy, pw, tp.height + 6), const Radius.circular(20));
    c.drawRRect(r, Paint()..color = colors.accent);
    tp.paint(c, Offset(left + 8, anchor.dy + 3));
  }

  TextPainter _tp(String s, Color color, {bool bold = false}) => TextPainter(
    text: TextSpan(
      text: s,
      style: labelStyle.copyWith(color: color, fontWeight: bold ? FontWeight.w700 : null),
    ),
    textDirection: textDirection,
  )..layout();

  /// Paints [s] and returns the box it took.
  Rect _text(
    Canvas c,
    String s,
    Offset at, {
    required Color color,
    bool center = false,
    bool top = false,
    bool bold = false,
    bool alignStart = false,
  }) {
    final tp = _tp(s, color, bold: bold);
    var dx = at.dx;
    if (center) dx -= tp.width / 2;
    if (alignStart) dx = rtl ? at.dx - tp.width : at.dx;
    final dy = top ? at.dy : (center ? at.dy - tp.height / 2 : at.dy);
    tp.paint(c, Offset(dx, dy));
    return Rect.fromLTWH(dx, dy, tp.width, tp.height).inflate(3);
  }

  @override
  bool shouldRepaint(_PlatePainter old) =>
      old.days != days ||
      old.woody != woody ||
      old.rtl != rtl ||
      old.colors != colors ||
      old.marker != marker ||
      old.markerLabel != markerLabel ||
      old.startLabel != startLabel;
}

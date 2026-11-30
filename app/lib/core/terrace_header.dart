import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/core/motion.dart';
import 'package:oman_agri/core/scene_photo.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// The app's one memorable picture: Jabal Akhdar terraces stepping down a
/// slope, a falaj channel running along them, and the sun (or moon) where it
/// stands at this hour. Each tab passes its own [seed], so the hill changes
/// shape between screens while staying the same place.
///
/// It rises into place once per app launch (the only motion the user did not
/// ask for), then stays still. Collapses to a plain title bar on scroll.
class TerraceHeader extends StatelessWidget {
  const TerraceHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.seed = 0,
    this.actions = const [],
    this.showSettings = true,
    this.leading,
    this.tint,
    this.expandedHeight = 200,
    this.photoAsset,
  });

  /// A photograph for this header (asset path); overrides the tab's scene.
  final String? photoAsset;

  final String title;
  final String? subtitle;
  final int seed;
  final List<Widget> actions;
  final bool showSettings;
  final Widget? leading;

  /// Overrides the terrace greens (a crop's own colour on its page).
  final Color? tint;
  final double expandedHeight;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    // A real photograph needs more room than the drawn terraces.
    // A crop page passes its own photograph; tabs use their scene; a tinted
    // header without a photograph keeps the drawn terraces.
    final scene = photoAsset != null
        ? Scene(id: photoAsset!, placeAr: '', placeEn: '', author: '', license: '', source: '', path: photoAsset, focusY: 0.5)
        : (tint == null ? sceneFor(seed) : null);
    final photo = scene != null;
    final expanded = (photo ? expandedHeight + 70 : expandedHeight) + 34 * (scale - 1);
    final collapsed = kToolbarHeight + 4;
    return SliverAppBar(
      pinned: true,
      expandedHeight: expanded,
      collapsedHeight: collapsed,
      toolbarHeight: collapsed,
      automaticallyImplyLeading: false,
      // Pages opened over the tabs (map, calendar) get a way back.
      leading: leading ?? (Navigator.of(context).canPop() ? const _HeaderBack() : null),
      backgroundColor: photo ? Colors.transparent : theme.scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      actions: [
        ...actions,
        if (showSettings)
          IconButton(
            tooltip: l10n.settings,
            icon: const Icon(Icons.tune_rounded),
            // Over a photograph the icon sits on a small frosted disc.
            style: photo
                ? IconButton.styleFrom(backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.72))
                : null,
            onPressed: () => context.push('/settings'),
          ),
        const SizedBox(width: 4),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (context, box) {
          final t = ((box.maxHeight - collapsed) / (expanded - collapsed)).clamp(0.0, 1.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              // Collapsed: a frosted bar the content scrolls under.
              if (photo && t < 1)
                Opacity(
                  opacity: 1 - t,
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: ColoredBox(color: theme.scaffoldBackgroundColor.withValues(alpha: 0.72)),
                    ),
                  ),
                ),
              Opacity(
                opacity: Curves.easeOut.transform(t),
                child: photo
                    ? ScenePhotoHero(scene: scene, collapse: 1 - t)
                    : _TerraceScene(seed: seed, tint: tint, collapse: 1 - t),
              ),
              // Title: large over the terraces, small in the bar once collapsed.
              PositionedDirectional(
                start: 20 + (leading != null ? (1 - t) * 44 : 0),
                end: 20 + (1 - t) * 96,
                bottom: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontSize: 22 + 12 * t,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    if (subtitle != null && t > 0.35)
                      Opacity(
                        opacity: ((t - 0.35) / 0.65).clamp(0.0, 1.0),
                        child: Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeaderBack extends StatelessWidget {
  const _HeaderBack();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(6),
    child: Material(
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.75),
      shape: const CircleBorder(),
      child: const BackButton(),
    ),
  );
}

class _TerraceScene extends StatefulWidget {
  const _TerraceScene({required this.seed, this.tint, this.collapse = 0});
  final int seed;
  final Color? tint;

  /// 0 fully open .. 1 collapsed: nearer terraces slide further (parallax).
  final double collapse;

  @override
  State<_TerraceScene> createState() => _TerraceSceneState();
}

class _TerraceSceneState extends State<_TerraceScene> with SingleTickerProviderStateMixin {
  /// The rise plays once per launch; later screens appear already settled.
  static bool _played = false;
  late final AnimationController _c;

  /// Mouse position over the header, -1..1: the layers drift apart with depth.
  final _look = ValueNotifier<Offset>(Offset.zero);

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100), value: _played ? 1 : 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_played) {
      _played = true;
      if (Motion.reduced(context)) {
        _c.value = 1;
      } else {
        _c.forward();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _look.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduced = Motion.reduced(context);
    return MouseRegion(
      onHover: (e) {
        if (reduced || e.kind != PointerDeviceKind.mouse) return;
        final box = context.findRenderObject() as RenderBox?;
        if (box == null || !box.hasSize) return;
        _look.value = Offset(e.localPosition.dx / box.size.width * 2 - 1, e.localPosition.dy / box.size.height * 2 - 1);
      },
      onExit: (_) => _look.value = Offset.zero,
      child: RepaintBoundary(
        child: ValueListenableBuilder<Offset>(
          valueListenable: _look,
          builder: (context, look, _) => TweenAnimationBuilder<Offset>(
            tween: Tween(end: look),
            duration: const Duration(milliseconds: 600),
            curve: Motion.easeOut,
            builder: (context, lookNow, _) => AnimatedBuilder(
              animation: _c,
              builder: (context, _) => CustomPaint(
                painter: TerracePainter(
                  seed: widget.seed,
                  progress: _c.value,
                  collapse: reduced ? 0 : widget.collapse,
                  look: lookNow,
                  hour: DateTime.now().hour + DateTime.now().minute / 60,
                  dark: theme.brightness == Brightness.dark,
                  ground: theme.scaffoldBackgroundColor,
                  water: DataColors.of(context).water,
                  tint: widget.tint,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TerracePainter extends CustomPainter {
  TerracePainter({
    required this.seed,
    required this.progress,
    required this.hour,
    required this.dark,
    required this.ground,
    required this.water,
    this.tint,
    this.collapse = 0,
    this.look = Offset.zero,
  });

  final int seed;
  final double progress, hour, collapse;
  final Offset look;
  final bool dark;
  final Color ground, water;
  final Color? tint;

  static double _ease(double t) => Motion.easeOut.transform(t.clamp(0.0, 1.0));

  /// Progress of one staggered part, [start]..[end] of the whole run.
  double _part(double start, double end) => _ease((progress - start) / (end - start));

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final night = hour < 5.5 || hour >= 19;
    final dusk = !night && (hour < 7.5 || hour >= 17);

    // Sky: a quiet wash that ends in the page colour, so the header has no edge.
    final skyTop = dark
        ? const Color(0xFF12302A)
        : night
        ? const Color(0xFFC9D5DD)
        : dusk
        ? const Color(0xFFF0DEC6)
        : const Color(0xFFD3E7E1);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, h * 0.62), [skyTop, ground]),
    );

    final rnd = math.Random(seed * 7919 + 13);
    final peak = w * (0.62 + 0.22 * rnd.nextDouble());
    final spread = w * (0.42 + 0.12 * rnd.nextDouble());

    // Sun or moon over the open half of the sky, higher at midday.
    final dayT = night ? 0.25 : ((hour - 6) / 12).clamp(0.0, 1.0);
    final sx = w * (0.22 + 0.12 * dayT);
    final sy = h * (0.30 - 0.12 * math.sin(dayT * math.pi));
    final sunA = _part(0.35, 0.9);
    final moon = night || dark;
    final sunColor = moon ? const Color(0xFFF4F6EE) : const Color(0xFFF2C46D);
    canvas.drawCircle(Offset(sx, sy), 40, Paint()..color = sunColor.withValues(alpha: 0.12 * sunA));
    canvas.drawCircle(Offset(sx, sy), 25, Paint()..color = sunColor.withValues(alpha: 0.22 * sunA));
    canvas.drawCircle(Offset(sx, sy), 14, Paint()..color = sunColor.withValues(alpha: 0.95 * sunA));

    // The mountain: terraces are its contours, each cut into flat benches with
    // short risers, stepping down from the peak. The lowest band is the page
    // itself, leaving open ground for the title.
    final base = tint ?? (dark ? Palette.darkTerrace : Palette.terraceMid);
    const bands = 4;
    Path? falajPath;
    for (var i = 0; i < bands; i++) {
      final depth = i / (bands - 1); // 0 back .. 1 front
      final rise = _part(0.06 * i, 0.55 + 0.1 * i);
      final dy = (1 - rise) * (24 + 12 * i) + collapse * (10 + 22 * depth) + look.dy * (2 + 5 * depth);
      final px = look.dx * (3 + 12 * depth); // nearer terraces drift further
      final foot = h * (0.47 + 0.07 * i) + dy; // where the band meets the plain
      final height = h * (0.25 - 0.06 * i); // how far the band climbs at the peak
      final steps = 10 + i * 3;
      final w = size.width + 32; // a little wider than the screen, so drifting never shows an edge
      final path = Path()..moveTo(0, h);
      final edge = <Offset>[];
      double? prev;
      for (var s = 0; s <= steps; s++) {
        final x0 = w * s / steps - 16 + px, x1 = w * (s + 1) / steps - 16 + px;
        final xm = (x0 + x1) / 2;
        final g = math.exp(-math.pow((xm - peak) / spread, 2));
        // Quantise the climb into benches 6-9 px tall.
        final bench = 6.0 + 3 * depth;
        final y = foot - ((height * g) / bench).round() * bench;
        if (prev != null && prev != y) path.lineTo(x0, prev);
        path.lineTo(x0, y);
        path.lineTo(x1, y);
        edge
          ..add(Offset(x0, y))
          ..add(Offset(x1, y));
        prev = y;
      }
      path
        ..lineTo(w, h)
        ..close();
      final ww = size.width;
      final Color fill;
      if (i == bands - 1) {
        fill = ground;
      } else {
        final mixTo = dark ? Palette.darkBg : Colors.white;
        fill = Color.lerp(base, mixTo, dark ? 0.45 + 0.15 * (2 - i) : 0.70 - 0.18 * i)!;
      }
      canvas.drawPath(path, Paint()..color = fill.withValues(alpha: rise));
      if (i < bands - 1 && rise > 0) {
        // Each bench has a face: a band of shadow under its lip and a lit
        // edge on top, so the terraces read as built steps, not stripes.
        final faceColor = Color.lerp(fill, dark ? Colors.black : Palette.terrace, dark ? 0.35 : 0.28)!;
        canvas.drawPath(
          Path()..addPolygon([for (final p in edge) p.translate(0, 2.2)], false),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.4
            ..color = faceColor.withValues(alpha: 0.55 * rise),
        );
        canvas.drawPath(
          Path()..addPolygon([for (final p in edge) p.translate(0, -0.6)], false),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = Colors.white.withValues(alpha: (dark ? 0.10 : 0.55) * rise),
        );
      }
      if (i < bands - 1) {
        canvas.drawPath(
          Path()..addPolygon(edge, false),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = (dark ? Colors.white : Palette.terrace).withValues(alpha: 0.12 * rise),
        );
      }
      if (i == 1) falajPath = Path()..addPolygon([for (final p in edge) p.translate(0, 6)], false);
      if (i == 2) _palms(canvas, edge, ww, rise);
    }

    // The falaj: water running along a terrace, drawn in as it flows downhill.
    final f = falajPath;
    if (f != null) {
      final flow = _part(0.45, 1.0);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = water.withValues(alpha: dark ? 0.9 : 0.8);
      for (final m in f.computeMetrics()) {
        final len = m.length * flow;
        canvas.drawPath(m.extractPath(m.length - len, m.length), paint);
      }
    }
  }

  void _palms(Canvas canvas, List<Offset> edge, double w, double a) {
    if (a <= 0) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = (dark ? const Color(0xFF6FAF8E) : Palette.terrace).withValues(alpha: 0.55 * a);
    for (final fx in [0.08 + 0.04 * (seed % 3), 0.13 + 0.04 * (seed % 3)]) {
      final x = w * fx;
      final base = edge.lastWhere((e) => e.dx <= x, orElse: () => edge.first);
      final top = Offset(x + 3, base.dy - 26);
      p.strokeWidth = 1.8;
      canvas.drawPath(
        Path()
          ..moveTo(x, base.dy)
          ..quadraticBezierTo(x + 3, base.dy - 12, top.dx, top.dy),
        p,
      );
      p.strokeWidth = 1.5;
      for (final ang in [-2.6, -2.0, -1.2, -0.5, 0.1]) {
        final end = top + Offset(math.cos(ang) * 11, math.sin(ang) * 6 + 5);
        final mid = top + Offset(math.cos(ang) * 6, math.sin(ang) * 6 - 2);
        canvas.drawPath(
          Path()
            ..moveTo(top.dx, top.dy)
            ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy),
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant TerracePainter o) =>
      o.progress != progress ||
      o.collapse != collapse ||
      o.look != look ||
      o.seed != seed ||
      o.dark != dark ||
      o.ground != ground ||
      o.tint != tint;
}

/// The bottom bar: a falaj channel slides along the top edge to the chosen tab.
class TerraceNavBar extends StatelessWidget {
  const TerraceNavBar({
    super.key,
    required this.index,
    required this.onSelect,
    required this.items,
    this.centerIndex,
  });
  final int index;

  /// The tab drawn as a raised round button (Diagnose: the camera, SPEC §3).
  final int? centerIndex;
  final ValueChanged<int> onSelect;
  final List<(IconData, IconData, String)> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final water = DataColors.of(context).water;
    final reduced = Motion.reduced(context);
    final n = items.length;
    // Frosted glass over the page's photograph, as the header bar is.
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Material(
          color: (theme.brightness == Brightness.dark ? Palette.darkSurface : Colors.white).withValues(alpha: 0.80),
          child: SafeArea(
            top: false,
            child: Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: s.outlineVariant)),
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  final slot = box.maxWidth / n;
                  final rtl = Directionality.of(context) == TextDirection.rtl;
                  final x = (rtl ? (n - 1 - index) : index) * slot;
                  return Stack(
                    children: [
                      Row(
                        children: [
                          for (var i = 0; i < n; i++)
                            Expanded(
                              child: Semantics(
                                selected: i == index,
                                button: true,
                                label: items[i].$3,
                                excludeSemantics: true,
                                child: InkResponse(
                                  onTap: () => onSelect(i),
                                  radius: 34,
                                  child: SizedBox(
                                    height: 72,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        if (i == centerIndex)
                                          // The camera: always a filled disc, so it reads as the
                                          // app's main action from any tab.
                                          AnimatedContainer(
                                            duration: reduced ? Duration.zero : Motion.page,
                                            curve: Motion.easeOut,
                                            width: 44,
                                            height: 44,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: i == index ? s.primary : s.primaryContainer,
                                            ),
                                            child: Icon(
                                              items[i].$2,
                                              size: 24,
                                              color: i == index ? s.onPrimary : s.primary,
                                            ),
                                          )
                                        else
                                          AnimatedScale(
                                            scale: i == index ? 1.08 : 1,
                                            duration: reduced ? Duration.zero : Motion.page,
                                            curve: Motion.easeOut,
                                            child: Icon(
                                              i == index ? items[i].$2 : items[i].$1,
                                              size: 24,
                                              color: i == index ? s.primary : s.outline,
                                            ),
                                          ),
                                        const SizedBox(height: 4),
                                        Text(
                                          items[i].$3,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelMedium?.copyWith(
                                            color: i == index ? s.primary : s.outline,
                                            fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      AnimatedPositioned(
                        duration: reduced ? Duration.zero : const Duration(milliseconds: 320),
                        curve: Motion.easeOut,
                        top: 0,
                        left: x + slot / 2 - 16,
                        child: Container(
                          width: 32,
                          height: 3.5,
                          decoration: BoxDecoration(color: water, borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A tab's page: the terrace header, then the content as a scrolling list.
/// The first screenful settles in one item after another when the page opens.
class TabPage extends StatefulWidget {
  const TabPage({
    super.key,
    required this.header,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 32),
    this.before = const [],
  });

  final TerraceHeader header;
  final List<Widget> children;
  final EdgeInsets padding;

  /// Slivers placed between the header and the padded list (banners, pinned bars).
  final List<Widget> before;

  @override
  State<TabPage> createState() => _TabPageState();
}

class _TabPageState extends State<TabPage> {
  final _born = DateTime.now();

  @override
  Widget build(BuildContext context) {
    // Spacers do not count as steps in the stagger.
    var step = 0;
    return CustomScrollView(
      slivers: [
        widget.header,
        ...widget.before,
        SliverPadding(
          // Room for the bottom bar the page scrolls under.
          padding: widget.padding + EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              for (final c in widget.children)
                c is SizedBox && c.child == null ? c : Reveal(index: step++, born: _born, child: c),
            ]),
          ),
        ),
      ],
    );
  }
}

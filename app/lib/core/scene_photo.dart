import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:oman_agri/core/motion.dart';
import 'package:oman_agri/core/theme.dart';

/// A real photograph of Omani farmland, with the credit its licence asks for.
class Scene {
  const Scene({
    required this.id,
    required this.placeAr,
    required this.placeEn,
    required this.author,
    required this.license,
    required this.source,
    this.focusY = 0.5,
    this.path,
  });

  /// A photo stored outside assets/photos (a crop's own picture).
  final String? path;

  final String id, placeAr, placeEn, author, license, source;

  /// Vertical focus of the photo (0 top .. 1 bottom) when cropped into the header.
  final double focusY;

  String get asset => path ?? 'assets/photos/$id.jpg';

  /// A small, pre-blurred copy used as the page background behind the cards.
  String get blurAsset => 'assets/photos/${id}_blur.jpg';
}

/// One photograph per tab (by the header's seed). Every file is from
/// Wikimedia Commons under a free licence; see [scenes] for credits, shown in
/// Settings → Photo credits.
const scenes = <Scene>[
  // 0 Home: terraces, palms and the village under the mountain.
  Scene(
    id: 'bald_sayt',
    placeAr: 'بلد سيت، الحمراء',
    placeEn: 'Bald Sayt, Al Hamra',
    author: 'Izeberg007',
    license: 'CC0 1.0',
    source: 'https://commons.wikimedia.org/wiki/File:View_of_Bald_Sayt_11-2025.jpg',
    focusY: 0.62,
  ),
  // 1 Map: walled farms across a wadi floor, the land read from above.
  Scene(
    id: 'riwaygh_fields',
    placeAr: 'مزارع في رويغ',
    placeEn: 'Farms at Riwaygh',
    author: 'dconvertini',
    license: 'CC BY-SA 2.0',
    source: 'https://commons.wikimedia.org/wiki/File:Riwaygh,_Oman_-_2024-11_10.jpg',
    focusY: 0.6,
  ),
  // 2 Calendar: dates ripening, the season made visible.
  Scene(
    id: 'bidiyah_palms',
    placeAr: 'واحة نخيل في بدية',
    placeEn: 'Date palm oasis, Bidiyah',
    author: 'محمد حمدان الحجري',
    license: 'CC BY-SA 4.0',
    source: 'https://commons.wikimedia.org/wiki/File:Date_palm_oasis_in_Bidiyah_Oman_by_Mohammed_Al_Hajri.jpg',
    focusY: 0.4,
  ),
  // 3 My farm: planted beds and a stand of maize, a working farm.
  Scene(
    id: 'farm_plots',
    placeAr: 'حقول في العين، الجبل الأخضر',
    placeEn: 'Fields at Al Ain, Jebel Akhdar',
    author: 'dconvertini',
    license: 'CC BY-SA 4.0',
    source: 'https://commons.wikimedia.org/wiki/File:Al_Ain,_Jabel_Akhdar,_Oman_2024_6.jpg',
    focusY: 0.7,
  ),
  // 4 Store: the terraced gardens that feed the markets.
  Scene(
    id: 'jebel_akhdar_gardens',
    placeAr: 'مدرجات الجبل الأخضر',
    placeEn: 'Terraced gardens, Jebel Akhdar',
    author: 'Ketan Mehta',
    license: 'CC BY-SA 3.0',
    source: 'https://commons.wikimedia.org/wiki/File:Step_Gardens_of_Jebel_Akhdar_-_Oman.jpg',
    focusY: 0.4,
  ),
  // 5 Settings: green fields under date palms.
  Scene(
    id: 'nizwa_fields',
    placeAr: 'حقول خضراء في نزوى',
    placeEn: 'Green fields, Nizwa',
    author: 'hotshoe!',
    license: 'CC BY 2.0',
    source: 'https://commons.wikimedia.org/wiki/File:Nizwa_flickr02.jpg',
    focusY: 0.5,
  ),
];

Scene sceneFor(int seed) => scenes[seed.abs() % scenes.length];

/// The header photograph as a surface in space.
///
/// - It materialises once per launch: arrives from a slightly larger, soft,
///   transparent state and settles on a critically damped spring.
/// - Scrolling folds it back: as the header collapses the photo tilts away
///   from the reader, sinks slower than the page (parallax) and dims.
/// - A mouse over it leans the plane toward the pointer, with a soft light
///   following it; each axis is its own interruptible spring.
/// - With reduced motion it simply appears and stays flat.
class ScenePhotoHero extends StatefulWidget {
  const ScenePhotoHero({super.key, required this.scene, this.collapse = 0});

  final Scene scene;

  /// 0 fully open .. 1 collapsed into the bar.
  final double collapse;

  @override
  State<ScenePhotoHero> createState() => _ScenePhotoHeroState();
}

class _ScenePhotoHeroState extends State<ScenePhotoHero> with TickerProviderStateMixin {
  /// The arrival plays once per app launch; later screens are already settled.
  static bool _arrived = false;

  late final _arrive = SpringValue(this, _arrived ? 1 : 0);
  late final _lookX = SpringValue(this, 0), _lookY = SpringValue(this, 0);
  late final Listenable _motion = Listenable.merge([_arrive.animation, _lookX.animation, _lookY.animation]);

  static const _arriveSpring = SpringSpec(response: 0.9);
  static const _lookSpring = SpringSpec(response: 0.55);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_arrived) {
      _arrived = true;
      _arrive.to(1, _arriveSpring, instant: Motion.reduced(context));
    }
  }

  @override
  void dispose() {
    _arrive.dispose();
    _lookX.dispose();
    _lookY.dispose();
    super.dispose();
  }

  void _look(Offset local, Size size) {
    _lookX.to((local.dx / size.width * 2 - 1).clamp(-1.0, 1.0), _lookSpring);
    _lookY.to((local.dy / size.height * 2 - 1).clamp(-1.0, 1.0), _lookSpring);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scene = widget.scene;
    final image = Image.asset(
      scene.asset,
      fit: BoxFit.cover,
      alignment: Alignment(0, scene.focusY * 2 - 1),
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
    return LayoutBuilder(
      builder: (context, box) {
        return MouseRegion(
          onHover: (e) {
            if (reduced || e.kind != PointerDeviceKind.mouse) return;
            _look(e.localPosition, box.biggest);
          },
          onExit: (_) {
            _lookX.to(0, _lookSpring);
            _lookY.to(0, _lookSpring);
          },
          child: AnimatedBuilder(
            animation: _motion,
            child: image,
            builder: (context, child) {
              final a = _arrive.value.clamp(0.0, 1.0);
              final c = reduced ? 0.0 : widget.collapse;
              final lx = _lookX.value, ly = _lookY.value;
              // The plane: perspective, a fold back on collapse, a lean toward the pointer.
              final m = Matrix4.identity()
                ..setEntry(3, 2, 0.0009)
                ..translateByDouble(0, c * 34, 0, 1) // sinks slower than the page
                ..rotateX(c * 0.32 + ly * 0.035)
                ..rotateY(-lx * 0.05);
              final s = 1.06 + 0.14 * (1 - a) + 0.06 * c;
              m.scaleByDouble(s, s, 1, 1);
              Widget photo = Transform(transform: m, alignment: Alignment.bottomCenter, child: child);
              final blur = (1 - a) * 14;
              if (blur > 0.3) {
                photo = ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: photo,
                );
              }
              // Clipped to the header: the folding plane must never spill onto the page.
              return ClipRect(
                child: Opacity(
                  opacity: a,
                  child: ShaderMask(
                    // The photo dissolves into the page at its foot, so the title
                    // stands on calm ground and there is no hard edge.
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (r) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.white, Colors.white, Color(0x00FFFFFF)],
                      stops: [0, 0.46, 0.96],
                    ).createShader(r),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        photo,
                        // Evening light and dark mode both quieten the photo.
                        if (dark || c > 0)
                          ColoredBox(
                            color: (dark ? Palette.darkBg : Colors.white).withValues(
                              alpha: (dark ? 0.35 : 0) + 0.45 * c,
                            ),
                          ),
                        // A soft light that follows the pointer, as on a glossy print.
                        if (lx != 0 || ly != 0)
                          IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: Alignment(lx, ly),
                                  radius: 0.9,
                                  colors: [
                                    Colors.white.withValues(alpha: 0.16 * math.min(1, Offset(lx, ly).distance)),
                                    Colors.white.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// The page behind every tab: the tab's photograph, heavily blurred and
/// washed with the page colour, fixed while content scrolls over it. Changing
/// tab cross-fades to the next photograph.
class SceneBackdrop extends StatelessWidget {
  const SceneBackdrop({super.key, required this.seed});
  final int seed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final scene = sceneFor(seed);
    return AnimatedSwitcher(
      duration: Motion.reduced(context) ? Duration.zero : const Duration(milliseconds: 450),
      switchInCurve: Motion.easeOut,
      switchOutCurve: Motion.easeOut.flipped,
      child: Stack(
        key: ValueKey(scene.id),
        fit: StackFit.expand,
        children: [
          Image.asset(scene.blurAsset, fit: BoxFit.cover, alignment: Alignment(0, scene.focusY * 2 - 1)),
          // A light wash keeps text calm while the farm stays clearly visible.
          ColoredBox(color: theme.scaffoldBackgroundColor.withValues(alpha: dark ? 0.62 : 0.48)),
        ],
      ),
    );
  }
}

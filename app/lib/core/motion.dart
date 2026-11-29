import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Motion tokens. Strong ease-out for anything entering or responding to the
/// user (starts fast, so the app feels like it heard you); never ease-in.
abstract final class Motion {
  static const easeOut = Cubic(0.23, 1, 0.32, 1);
  static const press = Duration(milliseconds: 160);
  static const page = Duration(milliseconds: 260);
  static const pageBack = Duration(milliseconds: 180);

  /// Explanatory motion (drawing the water curve) may run longer than UI motion.
  static const explain = Duration(milliseconds: 700);

  /// Reduced motion: honour the platform setting by skipping movement.
  static bool reduced(BuildContext context) => MediaQuery.disableAnimationsOf(context);
}

/// Tappable surfaces have depth: pressing tips the card in toward the finger
/// (a real 3D tilt with perspective) and sinks it slightly; a mouse resting
/// over it leans it a little toward the pointer. Small angles, fast ease-out,
/// and nothing at all with reduced motion.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child});
  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false, _hover = false;

  /// Pointer position across the card, -1..1 on each axis.
  Offset _at = Offset.zero;
  double _width = 160;

  void _track(Offset local) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final s = box.size;
    _width = s.width;
    _at = Offset((local.dx / s.width * 2 - 1).clamp(-1.0, 1.0), (local.dy / s.height * 2 - 1).clamp(-1.0, 1.0));
  }

  void _set({bool? down, bool? hover}) {
    final d = down ?? _down, h = hover ?? _hover;
    if (d != _down || h != _hover) {
      setState(() {
        _down = d;
        _hover = h;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    // Wide cards tip by a smaller angle so their edges do not swing far.
    final k = (160 / _width).clamp(0.35, 1.0);
    final deg = reduced ? 0.0 : (_down ? 7.0 : (_hover ? 4.0 : 0.0)) * k;
    final rad = deg * 3.14159265 / 180;
    final m = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..rotateX(-_at.dy * rad)
      ..rotateY(_at.dx * rad);
    final scale = reduced ? 1.0 : (_down ? 0.975 : 1.0);
    m.scaleByDouble(scale, scale, 1, 1);
    return MouseRegion(
      onHover: (e) {
        if (e.kind != PointerDeviceKind.mouse) return;
        _track(e.localPosition);
        if (_hover) {
          setState(() {});
        } else {
          _set(hover: true);
        }
      },
      onExit: (_) => _set(hover: false),
      child: Listener(
        onPointerDown: (e) {
          _track(e.localPosition);
          _set(down: true);
        },
        onPointerUp: (_) => _set(down: false),
        onPointerCancel: (_) => _set(down: false),
        child: TweenAnimationBuilder<Matrix4>(
          tween: Matrix4Tween(end: m),
          duration: _down ? Motion.press : const Duration(milliseconds: 240),
          curve: Motion.easeOut,
          builder: (context, value, child) => Transform(transform: value, alignment: Alignment.center, child: child),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Content that settles into place when a page first opens: a short fade and
/// rise, each item a beat after the one above. Items built later (scrolled to)
/// appear at once; reduced motion keeps only the fade.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.index, required this.born, required this.child});
  final int index;

  /// When the page was created; items built long after it do not animate.
  final DateTime born;
  final Widget child;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  static const _item = Duration(milliseconds: 280), _stagger = 45;
  late final int _delay = (widget.index.clamp(0, 7)) * _stagger;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _item.inMilliseconds + _delay),
  );
  late final Animation<double> _a = CurvedAnimation(
    parent: _c,
    curve: Interval(_delay / (_item.inMilliseconds + _delay), 1, curve: Motion.easeOut),
  );

  @override
  void initState() {
    super.initState();
    final late = DateTime.now().difference(widget.born).inMilliseconds > 400;
    if (late) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_c.isCompleted) return widget.child;
    final reduced = Motion.reduced(context);
    return AnimatedBuilder(
      animation: _a,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _a.value,
        child: reduced ? child : Transform.translate(offset: Offset(0, 14 * (1 - _a.value)), child: child),
      ),
    );
  }
}

/// Page that fades in from 98% scale; leaving is faster than arriving.
CustomTransitionPage<void> fadeScalePage(GoRouterState state, Widget child) => CustomTransitionPage<void>(
  key: state.pageKey,
  child: child,
  transitionDuration: Motion.page,
  reverseTransitionDuration: Motion.pageBack,
  transitionsBuilder: (context, animation, secondary, child) {
    if (Motion.reduced(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final a = CurvedAnimation(parent: animation, curve: Motion.easeOut, reverseCurve: Motion.easeOut.flipped);
    return FadeTransition(
      opacity: a,
      child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(a), child: child),
    );
  },
);

import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/physics.dart';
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

/// Spring parameters in Apple's designer terms rather than mass/stiffness.
/// [damping] 1.0 settles without overshoot; below 1 it bounces. [response]
/// is roughly how long (seconds) it takes to get there; it is not a duration,
/// the settle time comes out of the physics.
class SpringSpec {
  const SpringSpec({this.damping = 1.0, required this.response});
  final double damping, response;

  /// Default UI spring: no overshoot.
  static const ui = SpringSpec(response: 0.35);

  /// Feedback on touch-down: fast enough to feel instant.
  static const press = SpringSpec(response: 0.22);

  SpringDescription get description {
    const mass = 1.0;
    final stiffness = math.pow(2 * math.pi / response, 2) * mass;
    final d = 4 * math.pi * damping * mass / response;
    return SpringDescription(mass: mass, stiffness: stiffness.toDouble(), damping: d);
  }
}

/// One animated value driven by a spring that can be re-aimed at any moment:
/// a new target starts from where the value is on screen now and keeps its
/// current velocity, so reversing mid-flight never jumps or stalls.
class SpringValue {
  SpringValue(TickerProvider vsync, double initial) : _c = AnimationController.unbounded(vsync: vsync, value: initial);
  final AnimationController _c;
  double _target = double.nan;

  Animation<double> get animation => _c;
  double get value => _c.value;

  void to(double target, SpringSpec spec, {bool instant = false}) {
    if (target == _target && (_c.isAnimating || _c.value == target)) return;
    _target = target;
    if (instant) {
      _c.value = target;
      return;
    }
    _c.animateWith(SpringSimulation(spec.description, _c.value, target, _c.velocity));
  }

  void dispose() => _c.dispose();
}

/// Tappable cards with depth. On touch-down the card tips toward the finger
/// and sinks; with a mouse it leans toward the pointer and lifts a little.
/// Every channel (tilt on two axes, scale) is its own critically damped
/// spring, re-aimed from its live value and velocity whenever the pointer
/// moves, presses, releases or leaves, so hover, press and release can
/// interrupt each other freely. With reduced motion nothing moves: a press
/// dims the card briefly instead.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child});
  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with TickerProviderStateMixin {
  bool _down = false, _hover = false;

  /// Pointer position across the card, -1..1 on each axis.
  Offset _at = Offset.zero;
  double _width = 160;

  late final _tiltX = SpringValue(this, 0), _tiltY = SpringValue(this, 0), _scale = SpringValue(this, 1);
  late final Listenable _all = Listenable.merge([_tiltX.animation, _tiltY.animation, _scale.animation]);

  @override
  void dispose() {
    _tiltX.dispose();
    _tiltY.dispose();
    _scale.dispose();
    super.dispose();
  }

  void _track(Offset local) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final s = box.size;
    _width = s.width;
    _at = Offset((local.dx / s.width * 2 - 1).clamp(-1.0, 1.0), (local.dy / s.height * 2 - 1).clamp(-1.0, 1.0));
  }

  /// Aim every spring at the state the pointer describes right now.
  void _aim() {
    final reduced = Motion.reduced(context);
    // Wide cards tip by a smaller angle so their edges do not swing far.
    final k = (160 / _width).clamp(0.35, 1.0);
    final deg = reduced ? 0.0 : (_down ? 7.0 : (_hover ? 4.0 : 0.0)) * k;
    final rad = deg * math.pi / 180;
    final spec = _down ? SpringSpec.press : SpringSpec.ui;
    _tiltX.to(-_at.dy * rad, spec, instant: reduced);
    _tiltY.to(_at.dx * rad, spec, instant: reduced);
    _scale.to(reduced ? 1 : (_down ? 0.975 : (_hover ? 1.012 : 1.0)), spec, instant: reduced);
  }

  void _set({bool? down, bool? hover}) {
    final d = down ?? _down, h = hover ?? _hover;
    final changed = d != _down || h != _hover;
    _down = d;
    _hover = h;
    _aim();
    // Only the reduced-motion dim depends on build; springs drive the rest.
    if (changed && Motion.reduced(context)) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    return MouseRegion(
      onHover: (e) {
        if (e.kind != PointerDeviceKind.mouse) return;
        _track(e.localPosition);
        _set(hover: true);
      },
      onExit: (_) => _set(hover: false),
      child: Listener(
        // Feedback on the press itself, never waiting for release.
        onPointerDown: (e) {
          _track(e.localPosition);
          _set(down: true);
        },
        onPointerUp: (_) => _set(down: false),
        onPointerCancel: (_) => _set(down: false),
        child: reduced
            ? AnimatedOpacity(
                opacity: _down ? 0.82 : 1,
                duration: const Duration(milliseconds: 120),
                child: widget.child,
              )
            : AnimatedBuilder(
                animation: _all,
                child: widget.child,
                builder: (context, child) {
                  final s = _scale.value;
                  final m = Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateX(_tiltX.value)
                    ..rotateY(_tiltY.value)
                    ..scaleByDouble(s, s, 1, 1);
                  return Transform(transform: m, alignment: Alignment.center, child: child);
                },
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

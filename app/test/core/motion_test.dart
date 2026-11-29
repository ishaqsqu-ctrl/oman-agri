import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/motion.dart';

class _Host extends StatefulWidget {
  const _Host();
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with TickerProviderStateMixin {
  late final spring = SpringValue(this, 0);
  @override
  void dispose() {
    spring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  testWidgets('a spring re-aimed mid-flight continues from where it is, with its velocity', (tester) async {
    await tester.pumpWidget(const _Host());
    final s = tester.state<_HostState>(find.byType(_Host)).spring;
    s.to(1, SpringSpec.ui);
    await tester.pump(); // the ticker starts on this frame
    await tester.pump(const Duration(milliseconds: 60));
    final mid = s.value;
    expect(mid, greaterThan(0.05));
    expect(mid, lessThan(1));

    // Reverse: no jump, and the value keeps rising briefly before turning back.
    s.to(0, SpringSpec.ui);
    await tester.pump();
    expect((s.value - mid).abs(), lessThan(0.05));
    await tester.pump(const Duration(milliseconds: 16));
    expect(s.value, greaterThan(mid));

    await tester.pumpAndSettle();
    expect(s.value, closeTo(0, 0.001));
  });

  testWidgets('critically damped UI spring does not overshoot', (tester) async {
    await tester.pumpWidget(const _Host());
    final s = tester.state<_HostState>(find.byType(_Host)).spring;
    s.to(1, SpringSpec.ui);
    var peak = 0.0;
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (s.value > peak) peak = s.value;
    }
    expect(peak, lessThanOrEqualTo(1.0005));
  });

  Widget card({required bool reduced}) => MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: Pressable(child: SizedBox(width: 160, height: 100, child: Text('card')))),
        ),
      );

  testWidgets('pressing tips and sinks the card, release springs it back', (tester) async {
    await tester.pumpWidget(card(reduced: false));
    final g = await tester.startGesture(tester.getTopLeft(find.text('card')) + const Offset(10, 10));
    await tester.pump(const Duration(milliseconds: 200));
    final pressed = tester.widget<Transform>(find.byType(Transform).first).transform;
    expect(pressed.isIdentity(), isFalse);
    await g.up();
    await tester.pumpAndSettle();
    final rest = tester.widget<Transform>(find.byType(Transform).first).transform;
    expect(rest.getMaxScaleOnAxis(), closeTo(1, 0.001));
  });

  testWidgets('with reduced motion a press dims the card and nothing moves', (tester) async {
    await tester.pumpWidget(card(reduced: true));
    expect(find.byType(Transform), findsNothing);
    final g = await tester.startGesture(tester.getCenter(find.text('card')));
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity, lessThan(1));
    expect(find.byType(Transform), findsNothing);
    await g.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity, 1);
  });
}

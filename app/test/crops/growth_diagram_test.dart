// The drawn growth plate on the crop page: stage widths follow the FAO-56
// stage lengths (with a floor so short stages still fit a plant), the
// farmer's day lands inside the right stage, and the plate draws in both
// languages, for herbs and for trees, without overflow.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/ui/growth_diagram.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

Widget _host(Widget child, {Locale locale = const Locale('ar'), Brightness b = Brightness.light}) => MaterialApp(
  locale: locale,
  theme: buildTheme(brightness: b),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SizedBox(width: 340, child: SingleChildScrollView(child: child)),
  ),
);

void main() {
  group('stageSpans', () {
    test('proportional to days when no stage is short', () {
      final s = stageSpans([25, 25, 25, 25]);
      expect(s.length, 4);
      for (var i = 0; i < 4; i++) {
        expect(s[i].$1, closeTo(i * 0.25, 1e-9));
        expect(s[i].$2, closeTo((i + 1) * 0.25, 1e-9));
      }
    });

    test('a short stage gets the floor, and the spans still cover 0..1 in order', () {
      // Cucumber, FAO-56 Table 11: 20, 30, 40, 15 days.
      final s = stageSpans([20, 30, 40, 15]);
      expect(s.first.$1, 0);
      expect(s.last.$2, closeTo(1, 1e-9));
      for (var i = 1; i < s.length; i++) {
        expect(s[i].$1, closeTo(s[i - 1].$2, 1e-9));
      }
      for (final (a, b) in s) {
        expect(b - a, greaterThan(0.14));
      }
      // The longest stage stays the widest.
      final widths = [for (final (a, b) in s) b - a];
      expect(widths[2], widths.reduce((x, y) => x > y ? x : y));
    });

    test('empty and all-zero input', () {
      expect(stageSpans([]), isEmpty);
      final z = stageSpans([0, 0]);
      expect(z[0].$2, closeTo(0.5, 1e-9));
    });
  });

  group('dayPosition', () {
    final days = [20, 30, 40, 15];
    final spans = stageSpans(days);

    test('day 0 is the start, a stage boundary is the next span start', () {
      expect(dayPosition(days, spans, 0), 0);
      expect(dayPosition(days, spans, 20), closeTo(spans[1].$1, 1e-9));
      expect(dayPosition(days, spans, 50), closeTo(spans[2].$1, 1e-9));
    });

    test('a day inside a stage falls inside that span', () {
      final p = dayPosition(days, spans, 34)!; // development: days 20..49
      expect(p, greaterThan(spans[1].$1));
      expect(p, lessThan(spans[1].$2));
      // 14 of 30 days into the stage.
      expect(p, closeTo(spans[1].$1 + 14 / 30 * (spans[1].$2 - spans[1].$1), 1e-9));
    });

    test('past harvest sits at the end; before planting is null', () {
      expect(dayPosition(days, spans, 500), 1.0);
      expect(dayPosition(days, spans, -1), isNull);
      expect(dayPosition(days, const [], 3), isNull);
    });
  });

  testWidgets('Arabic herb plate with the farmer marker: legend of five parts, no overflow', (t) async {
    await t.pumpWidget(
      _host(const GrowthDiagram(days: [20, 30, 40, 15], woody: false, accent: Palette.palmGreen, age: 34)),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('growth-diagram')), findsOneWidget);
    for (final s in ['الجذر', 'الساق', 'الورقة', 'الزهرة', 'الثمرة']) {
      expect(find.text(s), findsOneWidget);
    }
    expect(find.bySemanticsLabel(RegExp('105')), findsOneWidget);
  });

  testWidgets('English tree plate, dark theme, not planted: trunk and canopy named', (t) async {
    await t.pumpWidget(
      _host(
        const GrowthDiagram(days: [30, 90, 120, 60], woody: true, accent: Palette.darkPalm),
        locale: const Locale('en'),
        b: Brightness.dark,
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Trunk'), findsOneWidget);
    expect(find.text('Canopy'), findsOneWidget);
    expect(find.text('Stem'), findsNothing);
  });

  testWidgets('a two-stage crop draws without flower or fruit parts', (t) async {
    await t.pumpWidget(_host(const GrowthDiagram(days: [10, 30], woody: false, accent: Palette.palmGreen)));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('الزهرة'), findsNothing);
    expect(find.text('الثمرة'), findsNothing);
  });
}

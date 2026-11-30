import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/settings/design_showcase_screen.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

Widget _app() => MaterialApp(
      theme: buildTheme(),
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const DesignShowcaseScreen(),
    );

void main() {
  testWidgets('showcase lays out at 320 px with double text, day and night', (tester) async {
    tester.view.physicalSize = const Size(320, 3000);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('أخضر النخيل'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Switch to night: the page itself turns dark.
    await tester.tap(find.text('ليلي'));
    await tester.pumpAndSettle();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, isNull); // from the theme
    final ctx = tester.element(find.byKey(const ValueKey('design-list')));
    expect(Theme.of(ctx).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);

    // Scroll through every section without layout errors.
    await tester.drag(find.byKey(const ValueKey('design-list')), const Offset(0, -6000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

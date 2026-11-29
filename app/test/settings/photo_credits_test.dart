import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/scene_photo.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/settings/settings_screen.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('every tab has a photograph with author, licence and source', () {
    expect(scenes.length, greaterThanOrEqualTo(6));
    for (final s in scenes) {
      expect(s.author, isNotEmpty);
      expect(s.license, anyOf(startsWith('CC0'), startsWith('CC BY')));
      expect(s.source, startsWith('https://commons.wikimedia.org/wiki/File:'));
    }
  });

  testWidgets('settings lists the photo credits', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(390, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        theme: buildTheme(),
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const SettingsScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('مصادر الصور'), findsOneWidget);
    for (final s in scenes) {
      expect(find.text(s.placeAr), findsOneWidget);
      expect(find.textContaining(s.author), findsOneWidget);
    }
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/features/settings/privacy_screen.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

Future<void> _pump(WidgetTester tester, String lang) async {
  tester.view.physicalSize = const Size(390, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const PrivacyScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('privacy policy shows every section in Arabic and English', (tester) async {
    await _pump(tester, 'ar');
    for (final h in ['ما نجمعه', 'كيف نستخدمه', 'مع من نشاركه', 'الحفظ والحذف', 'شروط الاستخدام']) {
      expect(find.text(h), findsOneWidget);
    }
    // No support address configured in tests: the contact line stays hidden.
    expect(find.text('التواصل'), findsNothing);

    await _pump(tester, 'en');
    expect(find.text('What we collect'), findsOneWidget);
    expect(find.textContaining('Delete my account'), findsOneWidget);
  });
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/core/auth.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/settings/account_screen.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// An in-memory server: one registered farmer, a@b.om / secret123.
class FakeAuth implements AuthRepository {
  FakeAuth({this.confirmEmails = false});
  final bool confirmEmails;
  final _changes = StreamController<Account?>.broadcast();
  final _users = {'a@b.om': 'secret123'};
  Account? _current;
  int calls = 0;

  @override
  Account? get current => _current;
  @override
  Stream<Account?> changes() => _changes.stream;

  void _set(Account? a) {
    _current = a;
    _changes.add(a);
  }

  @override
  Future<void> signIn(String email, String password) async {
    calls++;
    if (_users[email] != password) throw const AuthFailure(AuthProblem.wrongCredentials);
    _set(Account(id: 'u-$email', email: email));
  }

  @override
  Future<bool> signUp(String email, String password) async {
    calls++;
    if (_users.containsKey(email)) throw const AuthFailure(AuthProblem.emailTaken);
    _users[email] = password;
    if (confirmEmails) return true;
    _set(Account(id: 'u-$email', email: email));
    return false;
  }

  @override
  Future<void> sendPasswordReset(String email) async => calls++;

  @override
  Future<void> signOut() async => _set(null);
}

Future<FakeAuth> _pump(WidgetTester tester, {bool online = true, bool confirmEmails = false}) async {
  final fake = FakeAuth(confirmEmails: confirmEmails);
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      hasBackendProvider.overrideWithValue(online),
      authRepositoryProvider.overrideWithValue(fake),
    ],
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
      home: const AccountScreen(),
    ),
  ));
  await tester.pumpAndSettle();
  return fake;
}

Future<void> _fill(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(const ValueKey('account-email-field')), email);
  await tester.enterText(find.byKey(const ValueKey('account-password-field')), password);
  await tester.tap(find.byKey(const ValueKey('account-submit')));
  await tester.pumpAndSettle();
}

void main() {
  test('email and password rules', () {
    expect(AuthRules.validEmail('farmer@oman.om'), isTrue);
    expect(AuthRules.validEmail(' farmer@oman.om '), isTrue);
    expect(AuthRules.validEmail('farmer@oman'), isFalse);
    expect(AuthRules.validEmail('no at sign'), isFalse);
    expect(AuthRules.validPassword('1234567'), isFalse);
    expect(AuthRules.validPassword('12345678'), isTrue);
  });

  testWidgets('offline build explains that data stays on the device', (tester) async {
    await _pump(tester, online: false);
    expect(find.textContaining('محفوظ على جهازك'), findsOneWidget);
    expect(find.byKey(const ValueKey('account-submit')), findsNothing);
  });

  testWidgets('bad email or short password is caught before asking the server', (tester) async {
    final fake = await _pump(tester);
    await _fill(tester, 'not-an-email', 'secret123');
    expect(find.byKey(const ValueKey('account-error')), findsOneWidget);
    await _fill(tester, 'a@b.om', 'short');
    expect(find.textContaining('8 أحرف'), findsWidgets);
    expect(fake.calls, 0);
  });

  testWidgets('wrong password says so; right password signs in; sign out returns', (tester) async {
    await _pump(tester);
    await _fill(tester, 'a@b.om', 'wrongpass');
    expect(find.text('البريد أو كلمة المرور غير صحيحة.'), findsOneWidget);

    await _fill(tester, 'a@b.om', 'secret123');
    expect(find.byKey(const ValueKey('account-email')), findsOneWidget);
    expect(find.text('a@b.om'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('account-sign-out')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('account-submit')), findsOneWidget);
  });

  testWidgets('new account: taken email is explained; confirmation email is announced', (tester) async {
    await _pump(tester, confirmEmails: true);
    await tester.tap(find.text('حساب جديد').first);
    await tester.pumpAndSettle();
    await _fill(tester, 'a@b.om', 'another123');
    expect(find.textContaining('مسجّل من قبل'), findsOneWidget);
    await _fill(tester, 'new@b.om', 'another123');
    final info = tester.widget<Text>(find.byKey(const ValueKey('account-info')));
    expect(info.data, contains('new@b.om'));
  });
}

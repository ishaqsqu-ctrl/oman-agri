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

  final codesSent = <String>[];
  static const goodCode = '123456';

  @override
  Future<void> sendPhoneCode(String e164) async {
    calls++;
    codesSent.add(e164);
  }

  @override
  Future<void> verifyPhoneCode(String e164, String code) async {
    calls++;
    if (code != goodCode || !codesSent.contains(e164)) throw const AuthFailure(AuthProblem.wrongCode);
    _set(Account(id: 'u-$e164', email: null, phone: e164));
  }

  @override
  Future<void> signOut() async => _set(null);

  bool failDelete = false;
  final deleted = <String>[];

  @override
  Future<void> deleteAccount() async {
    if (failDelete) throw const AuthFailure(AuthProblem.network);
    deleted.add(_current!.id);
    _users.remove(_current!.email);
    _set(null);
  }
}

Future<FakeAuth> _pump(
  WidgetTester tester, {
  bool online = true,
  bool confirmEmails = false,
  bool phone = false,
}) async {
  final fake = FakeAuth(confirmEmails: confirmEmails);
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        hasBackendProvider.overrideWithValue(online),
        authRepositoryProvider.overrideWithValue(fake),
        phoneAuthProvider.overrideWithValue(phone),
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
    ),
  );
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

  test('Omani mobile numbers: +968 and 8 digits starting with 9 or 7, in any digits', () {
    expect(AuthRules.omaniMobile('91234567'), '+96891234567');
    expect(AuthRules.omaniMobile('9123 4567'), '+96891234567');
    expect(AuthRules.omaniMobile('+968 7123-4567'), '+96871234567');
    expect(AuthRules.omaniMobile('0096891234567'), '+96891234567');
    expect(AuthRules.omaniMobile('٩١٢٣٤٥٦٧'), '+96891234567');
    expect(AuthRules.omaniMobile('24123456'), isNull); // landline
    expect(AuthRules.omaniMobile('9123456'), isNull); // 7 digits
    expect(AuthRules.omaniMobile('+971501234567'), isNull); // not Oman
    expect(AuthRules.validCode('١٢٣٤٥٦'), isTrue);
    expect(AuthRules.code(' ١٢٣٤٥٦ '), '123456');
    expect(AuthRules.validCode('12345'), isFalse);
  });

  testWidgets('without an SMS provider the phone option stays hidden and says it comes later', (tester) async {
    await _pump(tester);
    expect(find.byKey(const ValueKey('account-method')), findsNothing);
    expect(find.textContaining('رقم الهاتف العُماني'), findsOneWidget);
  });

  testWidgets('phone sign-in: bad number caught, code sent, wrong code explained, right code signs in', (tester) async {
    final fake = await _pump(tester, phone: true);
    expect(find.byKey(const ValueKey('account-method')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('account-phone-field')), '2412 3456');
    await tester.tap(find.byKey(const ValueKey('account-send-code')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('account-error')), findsOneWidget);
    expect(fake.calls, 0);

    await tester.enterText(find.byKey(const ValueKey('account-phone-field')), '9123 4567');
    await tester.tap(find.byKey(const ValueKey('account-send-code')));
    await tester.pumpAndSettle();
    expect(fake.codesSent, ['+96891234567']);
    expect(find.textContaining('+96891234567'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('account-code-field')), '111111');
    await tester.tap(find.byKey(const ValueKey('account-verify')));
    await tester.pumpAndSettle();
    expect(find.textContaining('الرمز غير صحيح'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('account-code-field')), '١٢٣٤٥٦');
    await tester.tap(find.byKey(const ValueKey('account-verify')));
    await tester.pumpAndSettle();
    expect(find.text('+96891234567'), findsOneWidget); // signed in, shown by number
    expect(find.byKey(const ValueKey('account-sign-out')), findsOneWidget);
  });

  testWidgets('with phone on, email sign-in is still one tap away', (tester) async {
    await _pump(tester, phone: true);
    await tester.tap(find.text('البريد الإلكتروني'));
    await tester.pumpAndSettle();
    await _fill(tester, 'a@b.om', 'secret123');
    expect(find.text('a@b.om'), findsOneWidget);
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

  testWidgets('delete my account: asks first, cancel keeps it, confirm deletes and signs out', (tester) async {
    final fake = await _pump(tester);
    await _fill(tester, 'a@b.om', 'secret123');

    await tester.tap(find.byKey(const ValueKey('account-delete')));
    await tester.pumpAndSettle();
    expect(find.text('حذف الحساب نهائياً؟'), findsOneWidget);
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(fake.deleted, isEmpty);
    expect(find.byKey(const ValueKey('account-email')), findsOneWidget);

    fake.failDelete = true;
    await tester.tap(find.byKey(const ValueKey('account-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('account-delete-error')), findsOneWidget);
    expect(fake.deleted, isEmpty);

    fake.failDelete = false;
    await tester.tap(find.byKey(const ValueKey('account-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-delete-confirm')));
    await tester.pumpAndSettle();
    expect(fake.deleted, ['u-a@b.om']);
    expect(find.text('حُذف حسابك وبياناتك من الخادم.'), findsOneWidget);
    expect(find.byKey(const ValueKey('account-submit')), findsOneWidget);
  });
}

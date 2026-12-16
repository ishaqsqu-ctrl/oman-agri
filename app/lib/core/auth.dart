import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Why a sign-in or sign-up did not go through, in terms the screen can explain.
enum AuthProblem {
  wrongCredentials,
  emailTaken,
  weakPassword,
  invalidEmail,
  notConfirmed,
  invalidPhone,
  wrongCode,
  tooManyRequests,
  smsUnavailable,
  network,
  other,
}

class AuthFailure implements Exception {
  const AuthFailure(this.problem);
  final AuthProblem problem;
}

/// The signed-in person, or null.
class Account {
  const Account({required this.id, required this.email, this.phone});
  final String id;
  final String? email;

  /// E.164, e.g. +96891234567, when signed in by phone.
  final String? phone;
}

/// The one sign-in point of the app (PLAN step 1.1): email and password, or
/// an Omani phone number with a code by SMS once a provider is chosen. The
/// store and the admin panel share this session.
abstract class AuthRepository {
  Account? get current;
  Stream<Account?> changes();
  Future<void> signIn(String email, String password);

  /// True when the address must be confirmed from an email before signing in.
  Future<bool> signUp(String email, String password);
  Future<void> sendPasswordReset(String email);

  /// Sends a one-time code by SMS to [e164] (+968…). Signs up a new number.
  Future<void> sendPhoneCode(String e164);
  Future<void> verifyPhoneCode(String e164, String code);
  Future<void> signOut();

  /// Deletes the account and its server data for good (store requirement),
  /// then signs out. Throws [AuthFailure] when the server refuses.
  Future<void> deleteAccount();
}

class SupabaseAuthRepository implements AuthRepository {
  GoTrueClient get _auth => Supabase.instance.client.auth;

  static Account? _toAccount(User? u) => u == null
      ? null
      : Account(
          id: u.id,
          email: (u.email ?? '').isEmpty ? null : u.email,
          phone: (u.phone ?? '').isEmpty ? null : '+${u.phone!.replaceFirst('+', '')}',
        );

  @override
  Account? get current => _toAccount(_auth.currentUser);

  @override
  Stream<Account?> changes() => _auth.onAuthStateChange.map((s) => _toAccount(s.session?.user));

  @override
  Future<void> signIn(String email, String password) =>
      _guard(() => _auth.signInWithPassword(email: email, password: password));

  @override
  Future<bool> signUp(String email, String password) async {
    final res = await _guard(() => _auth.signUp(email: email, password: password));
    return res.session == null;
  }

  @override
  Future<void> sendPasswordReset(String email) => _guard(() => _auth.resetPasswordForEmail(email));

  @override
  Future<void> sendPhoneCode(String e164) => _guard(() => _auth.signInWithOtp(phone: e164));

  @override
  Future<void> verifyPhoneCode(String e164, String code) =>
      _guard(() => _auth.verifyOTP(phone: e164, token: code, type: OtpType.sms));

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> deleteAccount() async {
    try {
      final res = await Supabase.instance.client.functions.invoke('delete-account', body: {'confirm': 'DELETE'});
      if (res.status != 200) throw const AuthFailure(AuthProblem.other);
    } on AuthFailure {
      rethrow;
    } on FunctionException {
      throw const AuthFailure(AuthProblem.other);
    } catch (_) {
      throw const AuthFailure(AuthProblem.network);
    }
    await _auth.signOut();
  }

  static Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on AuthException catch (e) {
      final code = e.code ?? '';
      final msg = e.message.toLowerCase();
      if (code == 'invalid_credentials' || msg.contains('invalid login')) {
        throw const AuthFailure(AuthProblem.wrongCredentials);
      }
      if (code == 'user_already_exists' || code == 'email_exists' || msg.contains('already registered')) {
        throw const AuthFailure(AuthProblem.emailTaken);
      }
      if (code == 'weak_password' || msg.contains('password should')) {
        throw const AuthFailure(AuthProblem.weakPassword);
      }
      if (code == 'email_address_invalid' || msg.contains('invalid email')) {
        throw const AuthFailure(AuthProblem.invalidEmail);
      }
      if (code == 'email_not_confirmed' || msg.contains('not confirmed')) {
        throw const AuthFailure(AuthProblem.notConfirmed);
      }
      if (code == 'otp_expired' || msg.contains('token has expired') || msg.contains('invalid otp')) {
        throw const AuthFailure(AuthProblem.wrongCode);
      }
      if (code == 'over_sms_send_rate_limit' || code == 'over_request_rate_limit' || e.statusCode == '429') {
        throw const AuthFailure(AuthProblem.tooManyRequests);
      }
      if (code == 'phone_provider_disabled' || code == 'sms_send_failed' || msg.contains('sms provider')) {
        throw const AuthFailure(AuthProblem.smsUnavailable);
      }
      if (code == 'validation_failed' && msg.contains('phone')) {
        throw const AuthFailure(AuthProblem.invalidPhone);
      }
      throw const AuthFailure(AuthProblem.other);
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(AuthProblem.network);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => SupabaseAuthRepository());

/// The signed-in account, kept current. Null when signed out or offline.
final accountProvider = StreamProvider<Account?>((ref) async* {
  if (!ref.watch(hasBackendProvider)) {
    yield null;
    return;
  }
  final repo = ref.watch(authRepositoryProvider);
  yield repo.current;
  yield* repo.changes();
});

/// Checks the screen runs before calling the server, so the farmer sees the
/// problem at once and the server is not asked for something it will refuse.
abstract final class AuthRules {
  static const minPasswordLength = 8;

  static bool validEmail(String v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch(v.trim());
  static bool validPassword(String v) => v.length >= minPasswordLength;

  /// SMS codes from Supabase Auth are 6 digits by default.
  static bool validCode(String v) => RegExp(r'^\d{6}$').hasMatch(_latin(v.trim()));
  static String code(String v) => _latin(v.trim());

  /// An Omani mobile number as +968 and 8 digits, or null. Accepts Arabic
  /// digits, spaces and dashes, and a leading +968, 00968 or 968. Mobile
  /// numbers in Oman start with 7 or 9 (TRA national numbering plan);
  /// landlines (2…) cannot receive the code.
  static String? omaniMobile(String input) {
    var d = _latin(input).replaceAll(RegExp(r'[\s\-()]'), '');
    if (d.startsWith('+')) d = d.substring(1);
    if (d.startsWith('00')) d = d.substring(2);
    if (d.length == 11 && d.startsWith('968')) d = d.substring(3);
    if (!RegExp(r'^[79]\d{7}$').hasMatch(d)) return null;
    return '+968$d';
  }

  static String _latin(String s) {
    const ar = '٠١٢٣٤٥٦٧٨٩', fa = '۰۱۲۳۴۵۶۷۸۹';
    final b = StringBuffer();
    for (final r in s.runes) {
      final c = String.fromCharCode(r);
      final i = ar.indexOf(c), j = fa.indexOf(c);
      b.write(i >= 0 ? '$i' : (j >= 0 ? '$j' : c));
    }
    return b.toString();
  }
}

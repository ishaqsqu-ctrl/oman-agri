import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Why a sign-in or sign-up did not go through, in terms the screen can explain.
enum AuthProblem { wrongCredentials, emailTaken, weakPassword, invalidEmail, notConfirmed, network, other }

class AuthFailure implements Exception {
  const AuthFailure(this.problem);
  final AuthProblem problem;
}

/// The signed-in person, or null.
class Account {
  const Account({required this.id, required this.email});
  final String id;
  final String? email;
}

/// The one sign-in point of the app (PLAN step 1.1). Email for now; phone
/// number with a code comes later (owner's decision, 30 Nov 2026). The store
/// and the admin panel share this session.
abstract class AuthRepository {
  Account? get current;
  Stream<Account?> changes();
  Future<void> signIn(String email, String password);

  /// True when the address must be confirmed from an email before signing in.
  Future<bool> signUp(String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  GoTrueClient get _auth => Supabase.instance.client.auth;

  static Account? _toAccount(User? u) => u == null ? null : Account(id: u.id, email: u.email);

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
  Future<void> signOut() => _auth.signOut();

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
}

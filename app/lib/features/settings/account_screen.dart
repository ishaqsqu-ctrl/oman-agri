import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/auth.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// حسابي: sign in, create an account, or sign out (PLAN step 1.1).
/// Without a server the app still works fully on the device; the account
/// only adds keeping the farm in the cloud.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _creating = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String _problemText(AppLocalizations l, AuthProblem p) => switch (p) {
        AuthProblem.wrongCredentials => l.authWrongCredentials,
        AuthProblem.emailTaken => l.authEmailTaken,
        AuthProblem.weakPassword => l.authWeakPassword(AuthRules.minPasswordLength),
        AuthProblem.invalidEmail => l.authInvalidEmail,
        AuthProblem.notConfirmed => l.authNotConfirmed,
        AuthProblem.network => l.authNetwork,
        AuthProblem.other => l.authOther,
      };

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final email = _email.text.trim(), password = _password.text;
    setState(() {
      _error = null;
      _info = null;
    });
    if (!AuthRules.validEmail(email)) {
      setState(() => _error = l.authInvalidEmail);
      return;
    }
    if (!AuthRules.validPassword(password)) {
      setState(() => _error = l.authWeakPassword(AuthRules.minPasswordLength));
      return;
    }
    setState(() => _busy = true);
    final repo = ref.read(authRepositoryProvider);
    try {
      if (_creating) {
        final mustConfirm = await repo.signUp(email, password);
        if (mustConfirm && mounted) setState(() => _info = l.authCheckEmail(email));
      } else {
        await repo.signIn(email, password);
      }
      _password.clear();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = _problemText(l, e.problem));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    final l = AppLocalizations.of(context);
    final email = _email.text.trim();
    if (!AuthRules.validEmail(email)) {
      setState(() => _error = l.authInvalidEmail);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(email);
      if (mounted) setState(() => _info = l.authResetSent(email));
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = _problemText(l, e.problem));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final online = ref.watch(hasBackendProvider);
    final account = ref.watch(accountProvider).asData?.value;
    return Scaffold(
      appBar: AppBar(title: Text(l.accountTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          if (!online)
            _Note(icon: Icons.cloud_off_outlined, text: l.accountOffline)
          else if (account != null) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: sectionDecoration(context),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.verified_user_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l.accountSignedInAs, style: theme.textTheme.titleMedium)),
                ]),
                const SizedBox(height: 6),
                Text(account.email ?? '', key: const ValueKey('account-email'), style: theme.textTheme.bodyLarge),
                const SizedBox(height: 12),
                Text(l.accountWhatIsSaved, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline)),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  key: const ValueKey('account-sign-out'),
                  onPressed: () => ref.read(authRepositoryProvider).signOut(),
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(l.signOut),
                ),
              ]),
            ),
          ] else ...[
            Text(l.accountWhy, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              key: const ValueKey('account-mode'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: false, label: Text(l.signIn)),
                ButtonSegment(value: true, label: Text(l.accountCreate)),
              ],
              selected: {_creating},
              onSelectionChanged: (v) => setState(() {
                _creating = v.first;
                _error = null;
                _info = null;
              }),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('account-email-field'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(labelText: l.email),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('account-password-field'),
              controller: _password,
              obscureText: true,
              textDirection: TextDirection.ltr,
              autofillHints: [_creating ? AutofillHints.newPassword : AutofillHints.password],
              decoration: InputDecoration(
                labelText: l.password,
                helperText: _creating ? l.authPasswordHelp(AuthRules.minPasswordLength) : null,
              ),
              onSubmitted: (_) => _busy ? null : _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, key: const ValueKey('account-error'), style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
            ],
            if (_info != null) ...[
              const SizedBox(height: 12),
              Text(_info!, key: const ValueKey('account-info'), style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.secondary)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('account-submit'),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Text(_creating ? l.accountCreate : l.signIn),
            ),
            if (!_creating)
              TextButton(onPressed: _busy ? null : _reset, child: Text(l.authForgotPassword)),
            const SizedBox(height: 20),
            _Note(icon: Icons.phone_iphone_outlined, text: l.accountPhoneLater),
          ],
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: theme.colorScheme.surfaceContainer, borderRadius: BorderRadius.circular(Radii.tile)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: theme.colorScheme.outline),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ]),
    );
  }
}

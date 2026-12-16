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
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _byPhone = true; // phone first when it is on: most farmers have no email

  /// The number a code was sent to; null before sending.
  String? _sentTo;
  bool _busy = false;
  bool _creating = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  String _problemText(AppLocalizations l, AuthProblem p) => switch (p) {
    AuthProblem.wrongCredentials => l.authWrongCredentials,
    AuthProblem.emailTaken => l.authEmailTaken,
    AuthProblem.weakPassword => l.authWeakPassword(AuthRules.minPasswordLength),
    AuthProblem.invalidEmail => l.authInvalidEmail,
    AuthProblem.notConfirmed => l.authNotConfirmed,
    AuthProblem.invalidPhone => l.authInvalidPhone,
    AuthProblem.wrongCode => l.authWrongCode,
    AuthProblem.tooManyRequests => l.authTooMany,
    AuthProblem.smsUnavailable => l.authSmsUnavailable,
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

  Future<void> _run(Future<void> Function() job) async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await job();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = _problemText(l, e.problem));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _error = null;
      _info = null;
    });
    final number = AuthRules.omaniMobile(_phone.text);
    if (number == null) return setState(() => _error = l.authInvalidPhone);
    await _run(() async {
      await ref.read(authRepositoryProvider).sendPhoneCode(number);
      if (mounted) {
        setState(() {
          _sentTo = number;
          _info = l.authCodeSent(number);
        });
      }
    });
  }

  Future<void> _verify() async {
    final l = AppLocalizations.of(context);
    final number = _sentTo;
    if (number == null) return;
    setState(() => _error = null);
    if (!AuthRules.validCode(_code.text)) return setState(() => _error = l.authBadCode);
    await _run(() async {
      await ref.read(authRepositoryProvider).verifyPhoneCode(number, AuthRules.code(_code.text));
      _code.clear();
    });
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

  List<Widget> _phoneForm(AppLocalizations l, ThemeData theme) {
    final sent = _sentTo != null;
    Widget busyOr(String text) =>
        _busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)) : Text(text);
    return [
      TextField(
        key: const ValueKey('account-phone-field'),
        controller: _phone,
        enabled: !sent,
        keyboardType: TextInputType.phone,
        textDirection: TextDirection.ltr,
        autofillHints: const [AutofillHints.telephoneNumberNational],
        decoration: InputDecoration(labelText: l.authPhone, hintText: l.authPhoneHint, prefixText: '+968 '),
        onSubmitted: (_) => _busy || sent ? null : _sendCode(),
      ),
      if (sent) ...[
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('account-code-field'),
          controller: _code,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          autofillHints: const [AutofillHints.oneTimeCode],
          maxLength: 6,
          decoration: InputDecoration(labelText: l.authCode),
          onSubmitted: (_) => _busy ? null : _verify(),
        ),
      ],
      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(
          _error!,
          key: const ValueKey('account-error'),
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
        ),
      ],
      if (_info != null) ...[
        const SizedBox(height: 12),
        Text(
          _info!,
          key: const ValueKey('account-info'),
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.secondary),
        ),
      ],
      const SizedBox(height: 16),
      if (!sent)
        FilledButton(
          key: const ValueKey('account-send-code'),
          onPressed: _busy ? null : _sendCode,
          child: busyOr(l.authSendCode),
        )
      else ...[
        FilledButton(
          key: const ValueKey('account-verify'),
          onPressed: _busy ? null : _verify,
          child: busyOr(l.authVerify),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(
              key: const ValueKey('account-resend'),
              onPressed: _busy ? null : _sendCode,
              child: Text(l.authResend),
            ),
            TextButton(
              key: const ValueKey('account-change-number'),
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _sentTo = null;
                      _info = null;
                      _error = null;
                      _code.clear();
                    }),
              child: Text(l.authChangeNumber),
            ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      Text(l.authPhoneNote, style: theme.textTheme.bodySmall),
    ];
  }

  Future<void> _deleteAccount() async {
    final l = AppLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.accountDeleteTitle),
        content: Text(l.accountDeleteBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.accountDeleteCancel)),
          FilledButton(
            key: const ValueKey('account-delete-confirm'),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.accountDeleteConfirm),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).deleteAccount();
      if (mounted) setState(() => _info = l.accountDeleted);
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
    final phoneOn = ref.watch(phoneAuthProvider);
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.verified_user_outlined, color: theme.colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(child: Text(l.accountSignedInAs, style: theme.textTheme.titleMedium)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    account.email ?? account.phone ?? '',
                    key: const ValueKey('account-email'),
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.accountWhatIsSaved,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    key: const ValueKey('account-sign-out'),
                    onPressed: () => ref.read(authRepositoryProvider).signOut(),
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(l.signOut),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    key: const ValueKey('account-delete'),
                    onPressed: _busy ? null : _deleteAccount,
                    style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: Text(l.accountDelete),
                  ),
                  if (_error != null)
                    Text(
                      _error!,
                      key: const ValueKey('account-delete-error'),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                ],
              ),
            ),
          ] else ...[
            Text(l.accountWhy, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (phoneOn) ...[
              SegmentedButton<bool>(
                key: const ValueKey('account-method'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: true, icon: const Icon(Icons.sms_outlined), label: Text(l.authMethodPhone)),
                  ButtonSegment(value: false, icon: const Icon(Icons.mail_outline), label: Text(l.authMethodEmail)),
                ],
                selected: {_byPhone},
                onSelectionChanged: (v) => setState(() {
                  _byPhone = v.first;
                  _error = null;
                  _info = null;
                }),
              ),
              const SizedBox(height: 16),
            ],
            if (phoneOn && _byPhone)
              ..._phoneForm(l, theme)
            else ...[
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
                Text(
                  _error!,
                  key: const ValueKey('account-error'),
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                ),
              ],
              if (_info != null) ...[
                const SizedBox(height: 12),
                Text(
                  _info!,
                  key: const ValueKey('account-info'),
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.secondary),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: const ValueKey('account-submit'),
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(_creating ? l.accountCreate : l.signIn),
              ),
              if (!_creating) TextButton(onPressed: _busy ? null : _reset, child: Text(l.authForgotPassword)),
            ],
            const SizedBox(height: 20),
            if (!phoneOn) _Note(icon: Icons.phone_iphone_outlined, text: l.accountPhoneLater),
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
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(Radii.tile),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.outline),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

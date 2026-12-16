import 'package:flutter/material.dart';
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// Privacy policy and terms of use, in the app's language (store requirement).
/// The same text lives in docs/release/privacy_policy.md for the public link
/// the stores ask for.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sections = [
      (l.privacyCollectH, l.privacyCollect),
      (l.privacyUseH, l.privacyUse),
      (l.privacyShareH, l.privacyShare),
      (l.privacyKeepH, l.privacyKeep),
      (l.privacyTermsH, l.privacyTerms),
      if (supportEmail.isNotEmpty) (l.privacyContactH, l.privacyContact(supportEmail)),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.privacyTitle)),
      body: ListView(
        key: const ValueKey('privacy-list'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          Text(l.privacyUpdated, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
          for (final (h, body) in sections) ...[
            const SizedBox(height: 20),
            Text(h, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(body, style: theme.textTheme.bodyLarge?.copyWith(height: 1.6)),
          ],
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/auth.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/core/scene_photo.dart';
import 'package:oman_agri/core/terrace_header.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/consult/consult_repository.dart';
import 'package:oman_agri/features/notifications/reminder_settings.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final current = ref.watch(localeControllerProvider).languageCode;
    final account = ref.watch(accountProvider).asData?.value;
    final controller = ref.read(localeControllerProvider.notifier);
    Widget section({required String title, required Widget child}) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
            child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.outline)),
          ),
          Material(
            color: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.section),
              side: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      body: TabPage(
        header: TerraceHeader(
          title: l10n.settings,
          subtitle: l10n.settingsSubtitle,
          seed: 5,
          showSettings: false,
          expandedHeight: 170,
          leading: const BackButton(),
        ),
        children: [
          section(
            title: l10n.accountTitle,
            child: ListTile(
              key: const ValueKey('settings-account'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              leading: const Icon(Icons.account_circle_outlined),
              title: Text(l10n.accountEntry),
              subtitle: Text(
                (account?.email ?? account?.phone) != null
                    ? l10n.accountEntrySignedIn((account!.email ?? account.phone)!)
                    : l10n.accountEntrySignedOut,
              ),
              trailing: Icon(Icons.chevron_right_rounded /* mirrors itself in RTL */),
              onTap: () => context.push('/account'),
            ),
          ),
          section(
            title: l10n.language,
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 'ar', label: Text(l10n.arabic)),
                  ButtonSegment(value: 'en', label: Text(l10n.english)),
                ],
                selected: {current},
                onSelectionChanged: (v) => controller.setLocale(Locale(v.first)),
              ),
            ),
          ),
          section(title: l10n.rSection, child: const ReminderSettings()),
          section(
            title: l10n.designTitle,
            child: ListTile(
              key: const ValueKey('settings-design'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              leading: const Icon(Icons.palette_outlined),
              title: Text(l10n.designEntry),
              trailing: Icon(Icons.chevron_right_rounded /* mirrors itself in RTL */),
              onTap: () => context.push('/design'),
            ),
          ),
          section(
            title: l10n.admin,
            child: ListTile(
              key: const ValueKey('settings-admin'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              leading: const Icon(Icons.admin_panel_settings_outlined),
              title: Text(l10n.admin),
              trailing: Icon(Icons.chevron_right_rounded /* mirrors itself in RTL */),
              onTap: () => context.push('/admin'),
            ),
          ),
          section(
            title: l10n.settingsAbout,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.appTitle, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(l10n.settingsAboutBody, style: theme.textTheme.bodySmall),
                  ListTile(
                    key: const ValueKey('settings-privacy'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(l10n.privacyEntry),
                    trailing: Icon(Icons.chevron_right_rounded /* mirrors itself in RTL */),
                    onTap: () => context.push('/privacy'),
                  ),
                ],
              ),
            ),
          ),
          section(
            title: l10n.csEntryEngineer,
            child: ListTile(
              key: const ValueKey('settings-engineer'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              leading: Builder(
                builder: (_) {
                  final n = unreadSummary(ref.watch(unreadNotesProvider).asData?.value ?? const []).engineer;
                  const icon = Icon(Icons.engineering_outlined);
                  return n > 0
                      ? Badge(key: const ValueKey('settings-engineer-badge'), label: Text('$n'), child: icon)
                      : icon;
                },
              ),
              title: Text(l10n.csEntryEngineer),
              subtitle: Text(l10n.csEntryEngineerSub),
              trailing: Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/engineer'),
            ),
          ),
          section(
            title: l10n.photoCredits,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final sc in scenes)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(sc.asset, width: 64, height: 48, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                Localizations.localeOf(context).languageCode == 'ar' ? sc.placeAr : sc.placeEn,
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                l10n.photoCreditLine(sc.author, sc.license),
                                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                              ),
                              SelectableText(
                                sc.source,
                                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.secondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

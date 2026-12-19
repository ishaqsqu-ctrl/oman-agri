import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/features/pest_map/pest_map.dart' show pestAlertsUnreadProvider;
import 'package:go_router/go_router.dart';
import 'package:oman_agri/core/coming_soon.dart';
import 'package:oman_agri/core/terrace_header.dart';
import 'package:oman_agri/features/advisor/advisor_chat.dart';
import 'package:oman_agri/features/consult/consult_repository.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// المرشد: the smart advisor (3.3), human consultations (3.4), and later
/// lab tests and the agricultural library (SPEC §10).
class AdvisorScreen extends ConsumerWidget {
  const AdvisorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget entry({
      required Key key,
      required IconData icon,
      required String title,
      String? subtitle,
      required String to,
      int badge = 0,
    }) => Card(
      child: ListTile(
        key: key,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: badge > 0
            ? Badge(
                label: Text('$badge'),
                child: Icon(icon, color: theme.colorScheme.primary),
              )
            : Icon(icon, color: theme.colorScheme.primary),
        title: Text(title, style: theme.textTheme.titleMedium),
        subtitle: subtitle == null ? null : Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => context.push(to),
      ),
    );
    return TabPage(
      header: TerraceHeader(title: l10n.advisorTitle, subtitle: l10n.advisorSubtitle, seed: 7),
      children: [
        if (ref.watch(advisorEnabledProvider))
          entry(
            key: const ValueKey('adv-chat'),
            icon: Icons.chat_outlined,
            title: l10n.advChatTitle,
            subtitle: l10n.advChatEntrySub,
            to: '/advisor/chat',
          ),
        entry(
          key: const ValueKey('adv-ask'),
          icon: Icons.support_agent_outlined,
          title: l10n.csEntryAsk,
          subtitle: l10n.csEntryAskSub,
          to: '/consult/new',
        ),
        entry(
          key: const ValueKey('adv-mine'),
          icon: Icons.forum_outlined,
          title: l10n.csEntryMine,
          to: '/consult',
          badge: unreadSummary(ref.watch(unreadNotesProvider).asData?.value ?? const []).farmer,
        ),
        entry(
          key: const ValueKey('adv-pestmap'),
          icon: Icons.coronavirus_outlined,
          title: l10n.pmTitle,
          subtitle: l10n.pmEntrySub,
          to: '/pest-map',
          badge: ref.watch(pestAlertsUnreadProvider).asData?.value ?? 0,
        ),
        entry(
          key: const ValueKey('adv-labs'),
          icon: Icons.science_outlined,
          title: l10n.labTitle,
          subtitle: l10n.labEntrySub,
          to: '/labs',
        ),
        entry(
          key: const ValueKey('adv-practices'),
          icon: Icons.lightbulb_outline,
          title: l10n.ipTitle,
          subtitle: l10n.ipEntrySub,
          to: '/practices',
        ),
        if (!ref.watch(advisorEnabledProvider)) ...[
          const SizedBox(height: 12),
          ComingSoonCard(
            icon: Icons.chat_outlined,
            title: l10n.advisorComingTitle,
            points: [l10n.advisorPoint1, l10n.advisorPoint3],
            phase: l10n.comingInPhase(3),
          ),
        ],
      ],
    );
  }
}

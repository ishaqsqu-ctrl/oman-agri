import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/notifications/reminders.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

String hhmm(int m) => latinDigits('${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}');

/// Settings: the daily irrigation reminder and quiet hours (PLAN 1.8).
class ReminderSettings extends ConsumerWidget {
  const ReminderSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = ref.watch(reminderPrefsProvider);
    final ctl = ref.read(reminderPrefsProvider.notifier);
    Future<int?> pick(int m) async {
      final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
      return t == null ? null : t.hour * 60 + t.minute;
    }

    final moved = reminderMinute(p) != p.at;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SwitchListTile(
        key: const ValueKey('r-enabled'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        title: Text(l.rEnabled),
        value: p.enabled,
        onChanged: (v) async {
          await ctl.set(p.copyWith(enabled: v));
          if (v && !kIsWeb) {
            final ok = await ref.read(reminderSinkProvider).requestPermission();
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.rDenied)));
            }
          }
        },
      ),
      ListTile(
        key: const ValueKey('r-at'),
        enabled: p.enabled,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        leading: const Icon(Icons.alarm_rounded),
        title: Text(l.rAt),
        trailing: Text(hhmm(p.at), style: theme.textTheme.titleMedium),
        onTap: () async {
          final m = await pick(p.at);
          if (m != null) await ctl.set(p.copyWith(at: m));
        },
      ),
      ListTile(
        key: const ValueKey('r-quiet'),
        enabled: p.enabled,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        leading: const Icon(Icons.bedtime_outlined),
        title: Text(l.rQuiet(hhmm(p.quietFrom), hhmm(p.quietTo))),
        onTap: () async {
          final from = await pick(p.quietFrom);
          if (from == null) return;
          final to = await pick(p.quietTo);
          if (to == null) return;
          await ctl.set(p.copyWith(quietFrom: from, quietTo: to));
        },
      ),
      if (moved && p.enabled)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(l.rMoved(hhmm(reminderMinute(p))), key: const ValueKey('r-moved'), style: theme.textTheme.bodySmall),
        ),
      if (kIsWeb)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(l.rWebNote, style: theme.textTheme.bodySmall),
        ),
    ]);
  }
}

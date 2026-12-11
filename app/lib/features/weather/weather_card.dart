import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/farm/farm_location.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/weather/weather.dart';
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// Official warnings page of the Omani Meteorology (Civil Aviation Authority,
/// Directorate General of Meteorology), in the farmer's language.
Uri omanMetWarningsUrl(String lang) =>
    Uri.parse(lang == 'ar' ? 'https://met.caa.gov.om/warnings/' : 'https://met.caa.gov.om/en/warnings/');

/// Today's weather at the farm and the coming week, with its source, on the
/// home dashboard (PLAN 1.6).
class TodayWeatherCard extends ConsumerWidget {
  const TodayWeatherCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (ref.watch(farmLocationProvider) == null) return const SizedBox.shrink();
    final async = ref.watch(farmWeatherProvider);
    final today = ref.watch(todayProvider);
    final lang = Localizations.localeOf(context).languageCode;
    Widget frame(List<Widget> children) => Container(
          key: const ValueKey('weather-card'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.wb_sunny_outlined, color: theme.colorScheme.secondary),
              const SizedBox(width: 8),
              Expanded(child: Text(l.wTitle, style: theme.textTheme.titleMedium)),
            ]),
            const SizedBox(height: 10),
            ...children,
          ]),
        );
    return async.when(
      loading: () => frame([const LinearProgressIndicator()]),
      error: (_, _) => frame([Text(l.wUnavailable)]),
      data: (r) {
        final d = r?.on(today) ?? r?.days.firstOrNull;
        if (r == null || d == null) {
          return frame([
            Text(l.wUnavailable, style: theme.textTheme.bodyMedium),
            TextButton(onPressed: () => ref.invalidate(farmWeatherProvider), child: Text(l.wRetry)),
          ]);
        }
        String n(double v) => latinDigits(v.round().toString());
        final facts = [
          if (d.rhMean != null) l.wHumidity(n(d.rhMean!)),
          if (d.wind != null) l.wWind(n(d.wind! * 3.6)),
          d.rainMm >= 0.5 ? l.wRain(latinDigits(d.rainMm.toStringAsFixed(1))) : l.wNoRain,
        ];
        return frame([
          Text(l.wMaxMin(n(d.tmax), n(d.tmin)), key: const ValueKey('weather-today'), style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(facts.join(' · '), style: theme.textTheme.bodyLarge),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final x in r.days.where((x) => !x.date.isBefore(DateTime(today.year, today.month, today.day))))
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 14),
                  child: Column(children: [
                    Text(latinDigits(DateFormat.E(lang).format(x.date)), style: theme.textTheme.labelMedium),
                    Text('${n(x.tmax)}°', style: theme.textTheme.titleSmall),
                    Text('${n(x.tmin)}°',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ]),
                ),
            ]),
          ),
          const Divider(height: 24),
          Text(r.origin == WeatherOrigin.omanMet ? l.wSourceOman : l.wSourceOpen, style: theme.textTheme.bodySmall),
          if (r.fromCache)
            Text(l.wStale(latinDigits(DateFormat.MMMd(lang).add_Hm().format(r.fetchedAt))),
                key: const ValueKey('weather-stale'),
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
          const SizedBox(height: 6),
          Text(l.wOfficial, style: theme.textTheme.bodySmall),
          for (final w in r.warnings)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error),
              title: Text(lang == 'ar' ? w.titleAr : w.titleEn),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => launchUrl(omanMetWarningsUrl(lang), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new_rounded),
              label: Text(l.wOfficialOpen),
            ),
          ),
        ]);
      },
    );
  }
}

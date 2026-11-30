import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/calendar/durur.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/farm/farm_location.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// The darr of [date]: its name, the farm work the book gives for it, and the next one.
class DarrCard extends ConsumerStatefulWidget {
  const DarrCard({super.key, required this.date, this.compact = false});
  final DateTime date;

  /// Home: shorter, opens the calendar.
  final bool compact;

  @override
  ConsumerState<DarrCard> createState() => _DarrCardState();
}

class _DarrCardState extends ConsumerState<DarrCard> {
  DururRegion? _chosen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final all = ref.watch(dururProvider).asData?.value ?? const <Darr>[];
    final farmRegion = ref.watch(farmDururRegionProvider);
    final hasLocation = ref.watch(farmLocationProvider) != null;
    final region = _chosen ?? farmRegion ?? DururRegion.batinah;
    final d = darrOn(all, region, widget.date);
    if (d == null) return const SizedBox.shrink();
    String date(DateTime x) => latinDigits(DateFormat.MMMd(lang).format(x));
    final end = d.nextStart.subtract(const Duration(days: 1));
    final heat = DataColors.of(context);
    final body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(Icons.auto_awesome_outlined, size: 18, color: heat.heat),
        const SizedBox(width: 6),
        Flexible(
          child: Text(l10n.dururLabel, style: theme.textTheme.labelLarge?.copyWith(color: heat.heat)),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text('${date(d.start)} – ${date(end)}',
              style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.outline)),
        ),
      ]),
      const SizedBox(height: 4),
      Text(d.current.nameAr, style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.primary)),
      const SizedBox(height: 6),
      Text(d.current.text,
          maxLines: widget.compact ? 3 : null,
          overflow: widget.compact ? TextOverflow.ellipsis : null,
          style: theme.textTheme.bodyMedium),
      if (!widget.compact) ...[
        const SizedBox(height: 10),
        Text(l10n.dururNext(d.next.nameAr, date(d.nextStart)),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (r, label) in [
            (DururRegion.batinah, l10n.dururBatinah),
            (DururRegion.interior, l10n.dururInterior),
          ])
            ChoiceChip(
              label: Text(label, style: region == r ? TextStyle(color: theme.colorScheme.onPrimary) : null),
              selected: region == r,
              onSelected: (_) => setState(() => _chosen = r),
            ),
        ]),
        if (hasLocation && farmRegion == null) ...[
          const SizedBox(height: 8),
          Text(l10n.dururOutside, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
        ],
        const SizedBox(height: 8),
        Text(l10n.dururSource, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
      ],
    ]);
    final box = Container(
      key: const ValueKey('darr-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: sectionDecoration(context, color: heat.heatSoft.withValues(alpha: 0.55)),
      child: body,
    );
    if (!widget.compact) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.section),
        onTap: () => context.push('/calendar'),
        child: box,
      ),
    );
  }
}

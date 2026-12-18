import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/journey/irrigation_schedule.dart';
import 'package:oman_agri/features/farm/spray/spray_record.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);

/// Days until the nearest spray not yet given; an overdue one counts as today.
/// Null when nothing is pending.
int? daysToNextSpray(Iterable<SprayRecord> sprays, DateTime today) {
  int? best;
  for (final s in sprays) {
    if (s.doneAt != null) continue;
    final d = _d(s.plannedOn).difference(_d(today)).inDays;
    final v = d < 0 ? 0 : d;
    if (best == null || v < best) best = v;
  }
  return best;
}

/// Litres the engine planned for today, summed over the farms. Null when no
/// farm has a plan yet; 0 when there are plans but none falls today.
double? litresToday(Iterable<FarmSchedule> schedules, DateTime today) {
  double? sum;
  for (final s in schedules) {
    if (s is! Planned) continue;
    sum ??= 0;
    for (final p in s.items) {
      if (_d(p.date) == _d(today)) sum = sum! + p.litres;
    }
  }
  return sum;
}

final _n = NumberFormat.decimalPattern('en');

/// The farm's day in big numbers: water today and the next spray (the
/// nearest harvest is already in the overview). Every number comes from the
/// engine's plan or the farmer's own records; a tile with nothing to say is
/// left out.
class TodayStats extends ConsumerWidget {
  const TodayStats({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final today = ref.watch(todayProvider);
    final schedules = [
      for (final f in ref.watch(farmRecordsProvider)) ?ref.watch(farmScheduleProvider(f.id)).asData?.value,
    ];
    final litres = litresToday(schedules, today);
    final spray = daysToNextSpray(ref.watch(spraysProvider), today);
    final data = DataColors.of(context);
    final tiles = <Widget>[
      if (litres != null)
        _Tile(
          key: const ValueKey('stat-water'),
          icon: Icons.water_drop_outlined,
          color: data.water,
          big: _n.format(litres.round()),
          unit: l.statLitres,
          caption: l.statWaterToday,
        ),
      if (spray != null)
        _Tile(
          key: const ValueKey('stat-spray'),
          icon: Icons.sanitizer_outlined,
          color: data.heat,
          big: spray == 0 ? l.statToday : '$spray',
          unit: spray == 0 ? null : l.statDays,
          caption: l.statNextSpray,
        ),
    ];
    if (tiles.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        container: true,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: tiles.length == 1 ? (tiles[i] as _Tile).wide() : tiles[i]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.icon,
    required this.color,
    required this.big,
    this.unit,
    required this.caption,
    this.isWide = false,
  });

  _Tile wide() => _Tile(key: key, icon: icon, color: color, big: big, unit: unit, caption: caption, isWide: true);
  final bool isWide;
  final IconData icon;
  final Color color;
  final String big, caption;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final captionText = Text(
      caption,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Flex(
        direction: isWide ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: isWide ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: color),
          ),
          isWide ? const SizedBox(width: 12) : const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(big, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.1)),
                if (unit != null) ...[
                  const SizedBox(width: 4),
                  Text(unit!, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.outline)),
                ],
              ],
            ),
          ),
          isWide ? const SizedBox(width: 12) : const SizedBox(height: 4),
          if (isWide) Flexible(child: captionText) else captionText,
        ],
      ),
    );
  }
}

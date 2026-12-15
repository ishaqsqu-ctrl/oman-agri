import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/map/map_data.dart';
import 'package:oman_agri/features/map/map_labels.dart';
import 'package:oman_agri/features/pest_map/pest_map.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// The wilayat infestation map (PLAN 4.2): engineer-confirmed cases per
/// wilayat, the farmer's own wilayat first.
class PestMapScreen extends ConsumerStatefulWidget {
  const PestMapScreen({super.key});

  @override
  ConsumerState<PestMapScreen> createState() => _PestMapScreenState();
}

class _PestMapScreenState extends ConsumerState<PestMapScreen> {
  int _days = 30;

  @override
  void initState() {
    super.initState();
    // Seeing the map answers the "in your wilayat" alerts.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await ref.read(pestMapRepositoryProvider)?.markAlertsRead();
      } catch (_) {}
      if (mounted) ref.invalidate(pestAlertsUnreadProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final data = ref.watch(pestMapProvider(_days));
    final places = {for (final p in ref.watch(placeNamesProvider).asData?.value ?? const <PlaceName>[]) p.id: p};
    final wilayats = {for (final w in ref.watch(knowledgeProvider).asData?.value.wilayats ?? const []) w.id: w};
    final mine = ref.watch(myWilayatsProvider).asData?.value ?? const <String>{};
    final pests = ref.watch(knowledgeProvider).asData?.value.pests ?? const {};
    String wName(String id) => places[id]?.localizedName(locale) ?? wilayats[id]?.localizedName(locale) ?? id;
    String date(DateTime d) => latinDigits(DateFormat.yMMMd(locale.languageCode).format(d));

    Widget pestLine(PestCount r) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(Icons.bug_report_outlined, size: 20, color: theme.colorScheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.name(locale), style: theme.textTheme.titleSmall),
                Text(l.pmCases(r.cases, date(r.lastSeen)), style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          // The library page only once it is reviewed and published.
          if (pests.containsKey(r.pestId))
            TextButton(
              key: ValueKey('pm-pest-${r.wilayatId}-${r.pestId}'),
              onPressed: () => context.push('/pest/${r.pestId}'),
              child: Text(l.pmOpenPest),
            ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.pmTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          SegmentedButton<int>(
            segments: [
              for (final d in pestMapPeriods)
                ButtonSegment(
                  value: d,
                  label: Text(switch (d) {
                    7 => l.pmPeriod7,
                    30 => l.pmPeriod30,
                    _ => l.pmPeriod90,
                  }),
                ),
            ],
            selected: {_days},
            onSelectionChanged: (s) => setState(() => _days = s.first),
          ),
          const SizedBox(height: 12),
          ...switch (data) {
            AsyncData(:final value) => () {
              final groups = value.byWilayat();
              final mineGroups = [
                for (final g in groups)
                  if (mine.contains(g.$1)) g,
              ];
              return [
                if (value.offline && value.rows.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      l.pmOffline(date(value.fetchedAt)),
                      key: const ValueKey('pm-offline'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                Card(
                  key: const ValueKey('pm-mine'),
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l.pmMine, style: theme.textTheme.titleMedium),
                        if (mine.isEmpty)
                          Padding(padding: const EdgeInsets.only(top: 6), child: Text(l.pmMineNoFarm))
                        else if (mineGroups.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(l.pmMineNone, key: const ValueKey('pm-mine-none')),
                          )
                        else
                          for (final (w, rows) in mineGroups) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(wName(w), style: theme.textTheme.labelLarge),
                            ),
                            for (final r in rows) pestLine(r),
                          ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _OmanCases(groups: groups, places: places, mine: mine),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: Text(l.pmLegend, style: theme.textTheme.bodySmall),
                ),
                Text(l.pmAllWilayats, style: theme.textTheme.titleLarge),
                if (groups.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(l.pmEmpty, key: const ValueKey('pm-empty'), style: theme.textTheme.bodyLarge),
                  ),
                for (final (w, rows) in groups)
                  Card(
                    key: ValueKey('pm-w-$w'),
                    margin: const EdgeInsets.only(top: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(wName(w), style: theme.textTheme.titleMedium),
                          for (final r in rows) pestLine(r),
                        ],
                      ),
                    ),
                  ),
              ];
            }(),
            AsyncError() => [Text(l.pmEmpty)],
            _ => [
              const Center(
                child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
              ),
            ],
          },
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const ValueKey('pm-ask'),
            onPressed: () => context.push('/consult/new?topic=diagnosis'),
            icon: const Icon(Icons.support_agent_outlined),
            label: Text(l.pmAsk),
          ),
          const SizedBox(height: 16),
          Text(l.pmAbout, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(l.pmApprox, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Oman's outline with a circle on each wilayat that has cases.
class _OmanCases extends ConsumerWidget {
  const _OmanCases({required this.groups, required this.places, required this.mine});
  final List<(String, List<PestCount>)> groups;
  final Map<String, PlaceName> places;
  final Set<String> mine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outline = ref.watch(mapDataProvider).asData?.value.outline;
    if (outline == null || outline.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final dots = [
      for (final (w, rows) in groups)
        if (places[w] case final p?)
          (lon: p.lon, lat: p.lat, cases: rows.fold<int>(0, (a, r) => a + r.cases), mine: mine.contains(w)),
    ];
    final myDots = [
      for (final w in mine)
        if (places[w] case final p?) (lon: p.lon, lat: p.lat),
    ];
    return Semantics(
      label: AppLocalizations.of(context).pmTitle,
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          key: const ValueKey('pm-map'),
          decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(20)),
          child: CustomPaint(
            painter: _CasesPainter(
              outline: outline,
              dots: dots,
              myDots: myDots,
              land: cs.surface,
              border: cs.outline,
              hit: cs.error,
              me: cs.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CasesPainter extends CustomPainter {
  _CasesPainter({
    required this.outline,
    required this.dots,
    required this.myDots,
    required this.land,
    required this.border,
    required this.hit,
    required this.me,
  });
  final List<List<Offset>> outline; // (lon, lat)
  final List<({double lon, double lat, int cases, bool mine})> dots;
  final List<({double lon, double lat})> myDots;
  final Color land, border, hit, me;

  @override
  void paint(Canvas canvas, Size size) {
    var minX = double.infinity, maxX = -double.infinity, minY = double.infinity, maxY = -double.infinity;
    for (final ring in outline) {
      for (final p in ring) {
        minX = math.min(minX, p.dx);
        maxX = math.max(maxX, p.dx);
        minY = math.min(minY, p.dy);
        maxY = math.max(maxY, p.dy);
      }
    }
    final k = math.cos((minY + maxY) / 2 * math.pi / 180);
    const pad = 12.0;
    final scale = math.min((size.width - 2 * pad) / ((maxX - minX) * k), (size.height - 2 * pad) / (maxY - minY));
    final ox = (size.width - (maxX - minX) * k * scale) / 2, oy = (size.height - (maxY - minY) * scale) / 2;
    Offset at(double lon, double lat) => Offset(ox + (lon - minX) * k * scale, oy + (maxY - lat) * scale);

    final fill = Paint()..color = land;
    final line = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final ring in outline) {
      final path = Path()..addPolygon([for (final p in ring) at(p.dx, p.dy)], true);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, line);
    }
    for (final d in myDots) {
      canvas.drawCircle(
        at(d.lon, d.lat),
        7,
        Paint()
          ..color = me
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
    for (final d in dots) {
      final r = math.min(6 + 4 * math.sqrt(d.cases), 24.0);
      final c = at(d.lon, d.lat);
      canvas.drawCircle(c, r, Paint()..color = hit.withValues(alpha: 0.35));
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = d.mine ? me : hit
          ..style = PaintingStyle.stroke
          ..strokeWidth = d.mine ? 3 : 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_CasesPainter old) => old.dots != dots || old.myDots != myDots || old.land != land;
}

/// "Dubas bug appeared in your wilayat this week" on the farm tab.
class PestNearbyBanner extends ConsumerWidget {
  const PestNearbyBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(nearbyThisWeekProvider).asData?.value ?? const <PestCount>[];
    if (rows.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final names = {for (final r in rows) r.name(locale)}.toList();
    return Card(
      key: const ValueKey('pm-banner'),
      color: theme.colorScheme.errorContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        minTileHeight: 56,
        leading: Icon(Icons.warning_amber_rounded, color: theme.colorScheme.onErrorContainer),
        title: Text(
          l.pmAlert(names.join(l.listSeparator)),
          style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onErrorContainer),
        ),
        subtitle: Text(l.pmAlertMore, style: TextStyle(color: theme.colorScheme.onErrorContainer)),
        trailing: Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onErrorContainer),
        onTap: () => context.push('/pest-map'),
      ),
    );
  }
}

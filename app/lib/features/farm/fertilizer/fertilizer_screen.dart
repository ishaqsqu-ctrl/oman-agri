import 'package:oman_agri/features/farm/farm_location.dart' show nearestWilayat;
import 'package:oman_agri/features/map/map_labels.dart' show placeNamesProvider;

import 'dart:convert';

import 'package:calc_engine/calc_engine.dart' show Confidence, FertMethod, ProductAmount;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/features/calendar/calendar_screen.dart' show hijriOf;
import 'package:oman_agri/features/calendar/omani_hijri.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/fertilizer/fertilizer_plan.dart';
import 'package:oman_agri/features/farm/fertilizer/fertilizer_shops.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/journey/irrigation_schedule.dart';
import 'package:oman_agri/features/weather/weather.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

String _key(DateTime d) => d.toIso8601String().substring(0, 10);

/// Rain on the dose day at or above this washes broadcast fertilizer away
/// (SPEC §7: postpone for heavy rain). NEEDS OWNER REVIEW: no source gives
/// the figure.
const heavyRainMm = 10.0;

/// The farm's fertilizer plan, with doses moved off days of heavy rain.
final fertilizerPlanProvider =
    FutureProvider.family<({FertilizerPlan? plan, NoPlanReason? reason, Set<String> postponed}), String>((
      ref,
      farmId,
    ) async {
      final farm = ref.watch(farmRecordsProvider).where((f) => f.id == farmId).firstOrNull;
      final snap = await ref.watch(knowledgeProvider.future);
      final crop = snap.crops.where((c) => c.id == farm?.cropId).firstOrNull;
      if (farm == null) return (plan: null, reason: NoPlanReason.noCrop, postponed: <String>{});
      // Season water from the irrigation plan, for the nitrate in the well water.
      double? mm;
      try {
        final s = await ref.watch(farmScheduleProvider(farmId).future);
        if (s is Planned) mm = s.items.fold<double>(0, (a, p) => a + p.litres) / farm.areaM2;
      } catch (_) {}
      final today = ref.watch(todayProvider);
      final r = farmFertilizerPlan(
        farm: farm,
        crop: crop,
        products: snap.fertilizerProducts,
        today: today,
        irrigationMmSeason: mm,
      );
      final plan = r.plan;
      if (plan == null) return (plan: null, reason: r.reason, postponed: <String>{});
      WeatherReport? w;
      try {
        w = await ref.watch(weatherServiceProvider).forecast(lat: farm.location.lat, lon: farm.location.lon);
      } catch (_) {}
      final postponed = <String>{};
      final doses = [
        for (final d in plan.doses)
          () {
            var date = d.date;
            if (plan.method == FertMethod.broadcast && w != null) {
              for (var i = 0; i < 7 && (w.on(date)?.rainMm ?? 0) >= heavyRainMm; i++) {
                date = DateTime(date.year, date.month, date.day + 1);
              }
            }
            if (date != d.date) postponed.add(_key(date));
            return PlannedDose(date: date, nutrients: d.nutrients, products: d.products, tankWarnings: d.tankWarnings);
          }(),
      ];
      return (
        plan: FertilizerPlan(
          need: plan.need,
          doses: doses,
          method: plan.method,
          targetYieldTPerHa: plan.targetYieldTPerHa,
          yieldIsOmaniAverage: plan.yieldIsOmaniAverage,
          byTrees: plan.byTrees,
          calcareousHint: plan.calcareousHint,
        ),
        reason: null,
        postponed: postponed,
      );
    });

const fertDonePrefKey = 'farm.fert_done.v1';

/// Doses the farmer marked as given, per farm (on the phone, offline).
final fertDoneProvider = NotifierProvider<FertDoneController, Map<String, Set<String>>>(FertDoneController.new);

class FertDoneController extends Notifier<Map<String, Set<String>>> {
  @override
  Map<String, Set<String>> build() {
    final raw = ref.read(sharedPreferencesProvider).getString(fertDonePrefKey);
    if (raw == null) return const {};
    try {
      return {
        for (final e in (jsonDecode(raw) as Map).entries) e.key as String: {...(e.value as List).cast<String>()},
      };
    } catch (_) {
      return const {};
    }
  }

  Future<void> set(String farmId, DateTime day, bool done) async {
    final s = {...?state[farmId]};
    done ? s.add(_key(day)) : s.remove(_key(day));
    state = {...state, farmId: s};
    await ref
        .read(sharedPreferencesProvider)
        .setString(fertDonePrefKey, jsonEncode({for (final e in state.entries) e.key: e.value.toList()..sort()}));
  }
}

final _n1 = NumberFormat('#,##0.#', 'en');

/// "يوريا 12.4 كغم، داب 8 كغم".
String productsLine(AppLocalizations l, Locale locale, List<FertilizerProductInfo> info, List<ProductAmount> items) => [
  for (final i in items.where((i) => i.kg >= 0.05))
    '${info.where((p) => p.id == i.product.id).firstOrNull?.localizedName(locale) ?? i.product.id} '
        '${l.fKg(_n1.format(i.kg))}',
].join(l.listSep);

class FertilizerScheduleScreen extends ConsumerWidget {
  const FertilizerScheduleScreen({super.key, required this.farmId});
  final String farmId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final lang = locale.languageCode;
    final farm = ref.watch(farmRecordsProvider).where((f) => f.id == farmId).firstOrNull;
    final info = ref.watch(knowledgeProvider).asData?.value.fertilizerProducts ?? const <FertilizerProductInfo>[];
    final starts = ref.watch(hijriStartsProvider).asData?.value ?? const <HijriStart>[];
    final today = ref.watch(todayProvider);
    final done = ref.watch(fertDoneProvider)[farmId] ?? const <String>{};
    String conf(Confidence c) => switch (c) {
      Confidence.estimate => l.confEstimate,
      Confidence.medium => l.confMedium,
      Confidence.precise => l.confPrecise,
    };
    String dateLine(DateTime d) {
      final h = hijriOf(d, lang, starts);
      return '${latinDigits(DateFormat.yMMMEd(lang).format(d))} · ${latinDigits('${h.day} ${h.month} ${h.year}')}';
    }

    if (farm == null) return Scaffold(appBar: AppBar(title: Text(l.fTitle)));
    final soil = farm.soil;
    return Scaffold(
      appBar: AppBar(title: Text('${l.fTitle} · ${farm.name}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(areaLabel(l, farm.areaM2), style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const ValueKey('f-tests'),
              leading: const Icon(Icons.science_outlined),
              title: Text(l.fSoilTest),
              subtitle: Text(
                soil.pMgKg == null && soil.kMgKg == null
                    ? l.fSoilNone
                    : l.fSoilHas(
                        soil.pMgKg == null ? '—' : fmtNum(soil.pMgKg),
                        soil.kMgKg == null ? '—' : fmtNum(soil.kMgKg),
                      ),
              ),
              trailing: TextButton(onPressed: () => _editTests(context, ref, farm), child: Text(l.fEnterTests)),
            ),
          ),
          const SizedBox(height: 8),
          ...ref
              .watch(fertilizerPlanProvider(farmId))
              .when(
                loading: () => [const LinearProgressIndicator()],
                error: (e, _) => [Text(l.fNoData)],
                data: (r) {
                  final plan = r.plan;
                  if (plan == null) {
                    return [
                      Text(
                        switch (r.reason) {
                          NoPlanReason.noCrop => l.fNoCrop,
                          NoPlanReason.needsYield => l.fNeedsYield,
                          NoPlanReason.needsTrees => l.fNeedsTrees,
                          _ => l.fNoData,
                        },
                        key: const ValueKey('f-no-plan'),
                        style: theme.textTheme.bodyLarge,
                      ),
                      if (r.reason == NoPlanReason.needsYield) _yieldButton(context, ref, farm, l),
                      if (r.reason == NoPlanReason.needsTrees) _treesButton(context, ref, farm, l),
                    ];
                  }
                  return [
                    Text(
                      plan.method == FertMethod.fertigation ? l.fMethodFertigation : l.fMethodBroadcast,
                      style: theme.textTheme.titleSmall,
                    ),
                    if (plan.byTrees)
                      _treesButton(context, ref, farm, l)
                    else ...[
                      Text(
                        plan.yieldIsOmaniAverage
                            ? l.fYieldOman(fmtNum(plan.targetYieldTPerHa))
                            : l.fYieldMine(fmtNum(plan.targetYieldTPerHa)),
                        key: const ValueKey('f-yield'),
                        style: theme.textTheme.bodyMedium,
                      ),
                      _yieldButton(context, ref, farm, l),
                    ],
                    const SizedBox(height: 8),
                    Card(
                      color: theme.colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.fSeason, style: theme.textTheme.titleSmall),
                            const SizedBox(height: 4),
                            Text(
                              productsLine(l, locale, info, plan.seasonProducts),
                              key: const ValueKey('f-season'),
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(l.jConfidence(conf(plan.need.confidence)), style: theme.textTheme.labelLarge),
                            Material(
                              type: MaterialType.transparency,
                              child: ExpansionTile(
                                tilePadding: EdgeInsets.zero,
                                title: Text(l.jHow),
                                children: [
                                  for (final st in plan.need.steps)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Text(
                                            st.formula,
                                            textDirection: TextDirection.ltr,
                                            style: theme.textTheme.bodyMedium,
                                          ),
                                          Text(
                                            '= ${fmtNum(st.value)} ${st.unit} · ${st.source}',
                                            textDirection: TextDirection.ltr,
                                            style: theme.textTheme.bodySmall,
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
                    ),
                    const SizedBox(height: 8),
                    FertilizerShops(
                      season: plan.seasonProducts,
                      info: info,
                      wilayatId: nearestWilayat(
                        ref.watch(placeNamesProvider).asData?.value ?? const [],
                        farm.location.lat,
                        farm.location.lon,
                      )?.id,
                    ),
                    if (plan.calcareousHint)
                      Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.fCalcareous)),
                    if (plan.byTrees) Padding(padding: const EdgeInsets.only(top: 8), child: Text(l.fLeafTest)),
                    const SizedBox(height: 12),
                    for (final d in plan.doses)
                      Card(
                        key: ValueKey('f-dose-${_key(d.date)}'),
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text(dateLine(d.date), style: theme.textTheme.titleSmall)),
                                  if (done.contains(_key(d.date)))
                                    Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary)
                                  else if (d.date.isBefore(DateTime(today.year, today.month, today.day)))
                                    Text(l.fPast, style: theme.textTheme.labelMedium),
                                ],
                              ),
                              if (r.postponed.contains(_key(d.date)))
                                Text(
                                  l.fPostponed,
                                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                                ),
                              const SizedBox(height: 6),
                              Text(productsLine(l, locale, info, d.products), style: theme.textTheme.bodyLarge),
                              for (final w in d.tankWarnings)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    w == 'calcium_phosphate' ? l.fWarnCaP : l.fWarnCaS,
                                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: done.contains(_key(d.date))
                                    ? OutlinedButton.icon(
                                        key: ValueKey('f-undo-${_key(d.date)}'),
                                        onPressed: () => ref.read(fertDoneProvider.notifier).set(farmId, d.date, false),
                                        icon: const Icon(Icons.check_rounded),
                                        label: Text(l.fDoneRecorded),
                                      )
                                    : FilledButton.tonalIcon(
                                        key: ValueKey('f-done-${_key(d.date)}'),
                                        onPressed: () => ref.read(fertDoneProvider.notifier).set(farmId, d.date, true),
                                        icon: const Icon(Icons.grass_rounded),
                                        label: Text(l.fDone),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Text(l.fReview, style: theme.textTheme.bodySmall),
                  ];
                },
              ),
        ],
      ),
    );
  }

  Widget _yieldButton(BuildContext context, WidgetRef ref, FarmRecord farm, AppLocalizations l) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      key: const ValueKey('f-yield-edit'),
      icon: const Icon(Icons.edit_outlined),
      label: Text(l.fYield),
      onPressed: () async {
        final v = await _askNumbers(context, l.fYield, [(l.fYield, farm.targetYieldTPerHa)]);
        if (v == null) return;
        final y = v.first;
        await ref
            .read(farmRecordsProvider.notifier)
            .replace(farm.copyWith(targetYieldTPerHa: () => y != null && y > 0 && y <= 500 ? y : null));
      },
    ),
  );

  Widget _treesButton(BuildContext context, WidgetRef ref, FarmRecord farm, AppLocalizations l) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      key: const ValueKey('f-trees-edit'),
      icon: const Icon(Icons.park_outlined),
      label: Text(
        farm.trees == null ? l.fTrees : '${l.fTrees}: ${farm.trees} · ${l.fTreeAge}: ${farm.treeAgeYears ?? '—'}',
      ),
      onPressed: () async {
        final v = await _askNumbers(context, l.fTrees, [
          (l.fTrees, farm.trees?.toDouble()),
          (l.fTreeAge, farm.treeAgeYears?.toDouble()),
        ]);
        if (v == null) return;
        int? ok(double? x, int max) => x != null && x >= 0 && x <= max ? x.round() : null;
        await ref
            .read(farmRecordsProvider.notifier)
            .replace(
              farm.copyWith(
                trees: () => ok(v[0], 100000) == 0 ? null : ok(v[0], 100000),
                treeAgeYears: () => ok(v[1], 200),
              ),
            );
      },
    ),
  );

  Future<void> _editTests(BuildContext context, WidgetRef ref, FarmRecord farm) async {
    final l = AppLocalizations.of(context);
    final v = await _askNumbers(context, l.fSoilTest, [
      (l.fSoilP, farm.soil.pMgKg),
      (l.fSoilK, farm.soil.kMgKg),
      (l.fWaterNo3, farm.waterNo3N),
    ]);
    if (v == null) return;
    double? ok(double? x, double max) => x != null && x >= 0 && x <= max ? x : null;
    final s = farm.soil;
    final soil = SoilInfo(
      level: s.level,
      hand: s.hand,
      gravel: s.gravel,
      saltCrust: s.saltCrust,
      infiltration: s.infiltration,
      sandPct: s.sandPct,
      siltPct: s.siltPct,
      clayPct: s.clayPct,
      ecDsm: s.ecDsm,
      ph: s.ph,
      organicMatterPct: s.organicMatterPct,
      texture: s.texture,
      pMgKg: ok(v[0], 1000),
      kMgKg: ok(v[1], 5000),
    );
    final json = farm.toJson()
      ..['soil'] = soil.toJson()
      ..remove('no3n');
    final no3 = ok(v[2], 500);
    if (no3 != null) json['no3n'] = no3;
    final updated = FarmRecord.tryParse(json);
    if (updated != null) await ref.read(farmRecordsProvider.notifier).replace(updated);
  }
}

/// A small dialog asking for a few numbers; null when cancelled.
Future<List<double?>?> _askNumbers(BuildContext context, String title, List<(String, double?)> fields) =>
    showDialog<List<double?>>(
      context: context,
      builder: (_) => _NumbersDialog(title: title, fields: fields),
    );

class _NumbersDialog extends StatefulWidget {
  const _NumbersDialog({required this.title, required this.fields});
  final String title;
  final List<(String, double?)> fields;

  @override
  State<_NumbersDialog> createState() => _NumbersDialogState();
}

class _NumbersDialogState extends State<_NumbersDialog> {
  late final _c = [for (final (_, v) in widget.fields) TextEditingController(text: v == null ? '' : fmtNum(v))];

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.fields.length; i++)
              TextField(
                key: ValueKey('f-field-$i'),
                controller: _c[i],
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: widget.fields[i].$1),
              ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          key: const ValueKey('f-save'),
          onPressed: () => Navigator.pop(context, [for (final c in _c) double.tryParse(latinDigits(c.text.trim()))]),
          child: Text(l.sSave),
        ),
      ],
    );
  }
}

import 'dart:convert';

import 'package:calc_engine/calc_engine.dart' show Confidence, PlannedIrrigation;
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
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/journey/first_irrigation.dart';
import 'package:oman_agri/features/map/map_data.dart';
import 'package:oman_agri/features/weather/weather.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

String _key(DateTime d) => d.toIso8601String().substring(0, 10);

/// Which planned irrigations the farmer marked as given, per farm. Kept on
/// the phone (works offline).
const irrigationDonePrefKey = 'farm.irrigation_done.v1';

final irrigationDoneProvider = NotifierProvider<IrrigationDoneController, Map<String, Set<String>>>(
  IrrigationDoneController.new,
);

class IrrigationDoneController extends Notifier<Map<String, Set<String>>> {
  @override
  Map<String, Set<String>> build() {
    final raw = ref.read(sharedPreferencesProvider).getString(irrigationDonePrefKey);
    if (raw == null) return const {};
    try {
      return {
        for (final e in (jsonDecode(raw) as Map).entries) e.key as String: {...(e.value as List).cast<String>()},
      };
    } catch (_) {
      return const {};
    }
  }

  bool isDone(String farmId, DateTime day) => state[farmId]?.contains(_key(day)) ?? false;

  Future<void> set(String farmId, DateTime day, bool done) async {
    final s = {...?state[farmId]};
    done ? s.add(_key(day)) : s.remove(_key(day));
    state = {...state, farmId: s};
    await ref
        .read(sharedPreferencesProvider)
        .setString(irrigationDonePrefKey, jsonEncode({for (final e in state.entries) e.key: e.value.toList()..sort()}));
  }
}

/// A farm's schedule from today, with the weather at the farm itself.
sealed class FarmSchedule {
  const FarmSchedule();
}

class NoCrop extends FarmSchedule {
  const NoCrop();
}

class NoWaterData extends FarmSchedule {
  const NoWaterData();
}

class Planned extends FarmSchedule {
  const Planned(this.items);
  final List<PlannedIrrigation> items;
}

final farmScheduleProvider = FutureProvider.family<FarmSchedule, String>((ref, farmId) async {
  final farm = ref.watch(farmRecordsProvider).where((f) => f.id == farmId).firstOrNull;
  if (farm == null || farm.cropId == null) return const NoCrop();
  final crops = (await ref.watch(knowledgeProvider.future)).crops;
  final crop = crops.where((c) => c.id == farm.cropId).firstOrNull;
  if (crop == null) return const NoCrop();
  final data = await ref.watch(mapDataProvider.future);
  final cell = data.cellAt(farm.location.lat, farm.location.lon);
  if (cell == null) return const NoWaterData();
  WeatherReport? weather;
  try {
    weather = await ref.watch(weatherServiceProvider).forecast(lat: farm.location.lat, lon: farm.location.lon);
  } catch (_) {
    weather = null;
  }
  final items = farmPlan(farm: farm, crop: crop, cell: cell, today: ref.watch(todayProvider), weather: weather);
  return items.isEmpty ? const NoWaterData() : Planned(items);
});

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

final _n = NumberFormat.decimalPattern('en');
String litresText(double v) => _n.format(v.round());

/// Today's task on the farm card: how much to give, and "Done" (PLAN 1.7).
class TodayIrrigationTask extends ConsumerWidget {
  const TodayIrrigationTask({super.key, required this.farm});
  final FarmRecord farm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final lang = Localizations.localeOf(context).languageCode;
    final done = ref.watch(irrigationDoneProvider)[farm.id]?.contains(_key(today)) ?? false;
    return ref
        .watch(farmScheduleProvider(farm.id))
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => const SizedBox.shrink(),
          data: (s) => switch (s) {
            NoCrop() => Text(l.sNoCrop, style: theme.textTheme.bodyMedium),
            NoWaterData() => Text(l.sNoPlan, style: theme.textTheme.bodyMedium),
            Planned(:final items) => () {
              final first = items.first;
              if (!_sameDay(first.date, today)) {
                return Text(
                  l.sNoToday(latinDigits(DateFormat.MMMEd(lang).format(first.date)), litresText(first.litres)),
                  key: ValueKey('task-${farm.id}'),
                  style: theme.textTheme.bodyLarge,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.sTodayWater(litresText(first.litres)),
                    key: ValueKey('task-${farm.id}'),
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    first.minutes != null ? l.sTodayMinutes(latinDigits(first.minutes!.round().toString())) : l.sNoFlow,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  done
                      ? OutlinedButton.icon(
                          key: ValueKey('undo-${farm.id}'),
                          onPressed: () => ref.read(irrigationDoneProvider.notifier).set(farm.id, today, false),
                          icon: const Icon(Icons.check_circle_rounded),
                          label: Text(l.sDoneToday),
                        )
                      : FilledButton.icon(
                          key: ValueKey('done-${farm.id}'),
                          onPressed: () => ref.read(irrigationDoneProvider.notifier).set(farm.id, today, true),
                          icon: const Icon(Icons.water_drop_rounded),
                          label: Text(l.sDone),
                        ),
                ],
              );
            }(),
          },
        );
  }
}

/// The whole season's irrigations for one farm, with «كيف حُسبت؟» on each.
class IrrigationScheduleScreen extends ConsumerWidget {
  const IrrigationScheduleScreen({super.key, required this.farmId});
  final String farmId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final farm = ref.watch(farmRecordsProvider).where((f) => f.id == farmId).firstOrNull;
    final starts = ref.watch(hijriStartsProvider).asData?.value ?? const <HijriStart>[];
    final done = ref.watch(irrigationDoneProvider)[farmId] ?? const <String>{};
    final crops = ref.watch(knowledgeProvider).asData?.value.crops ?? const <Crop>[];
    final crop = crops.where((c) => c.id == farm?.cropId).firstOrNull;
    String conf(Confidence c) => switch (c) {
      Confidence.estimate => l.confEstimate,
      Confidence.medium => l.confMedium,
      Confidence.precise => l.confPrecise,
    };
    return Scaffold(
      appBar: AppBar(title: Text(farm == null ? l.sTitle : '${l.sTitle} · ${farm.name}')),
      body: farm == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (crop != null)
                  Text(
                    '${crop.localizedName(Localizations.localeOf(context))} · ${l.farmArea(litresText(farm.areaM2))}',
                    style: theme.textTheme.titleMedium,
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey('s-flow'),
                  onPressed: () => _editFlow(context, ref, farm),
                  icon: const Icon(Icons.speed_rounded),
                  label: Text(farm.systemFlowLph == null ? l.sFlow : '${l.sFlow}: ${litresText(farm.systemFlowLph!)}'),
                ),
                const SizedBox(height: 8),
                Text(l.sForecastNote, style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                ...ref
                    .watch(farmScheduleProvider(farmId))
                    .when(
                      loading: () => [const LinearProgressIndicator()],
                      error: (_, _) => [Text(l.wUnavailable)],
                      data: (s) => switch (s) {
                        NoCrop() => [Text(l.sNoCrop)],
                        NoWaterData() => [Text(l.sNoPlan)],
                        Planned(:final items) => [
                          for (final p in items)
                            Card(
                              key: ValueKey('s-${_key(p.date)}'),
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                latinDigits(DateFormat.MMMEd(lang).format(p.date)),
                                                style: theme.textTheme.titleSmall,
                                              ),
                                              Text(() {
                                                final h = hijriOf(p.date, lang, starts);
                                                return latinDigits('${h.day} ${h.month} ${h.year}');
                                              }(), style: theme.textTheme.bodySmall),
                                            ],
                                          ),
                                        ),
                                        if (done.contains(_key(p.date)))
                                          Icon(Icons.check_circle_rounded, color: theme.colorScheme.primary),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(l.jLitres(litresText(p.litres)), style: theme.textTheme.headlineSmall),
                                    Text(
                                      [
                                        if (p.minutes != null)
                                          l.sTodayMinutes(latinDigits(p.minutes!.round().toString())),
                                        p.coversDays > 1 ? l.sCovers('${p.coversDays}') : l.sEveryDay,
                                        if (p.splitInTwo) l.sSplitShort,
                                        l.jConfidence(conf(p.confidence)),
                                      ].join(' · '),
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                    ExpansionTile(
                                      tilePadding: EdgeInsets.zero,
                                      title: Text(l.jHow),
                                      children: [
                                        for (final st in p.steps)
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
                                  ],
                                ),
                              ),
                            ),
                        ],
                      },
                    ),
              ],
            ),
    );
  }

  Future<void> _editFlow(BuildContext context, WidgetRef ref, FarmRecord farm) async {
    final v = await showDialog<double>(context: context, builder: (_) => _FlowDialog(initial: farm.systemFlowLph));
    if (v == null) return;
    final flow = v > 0 && v <= 5e6 ? v : null;
    await ref.read(farmRecordsProvider.notifier).replace(farm.copyWith(systemFlowLph: () => flow));
  }
}

/// Asks for the system's total flow; owns its text controller.
class _FlowDialog extends StatefulWidget {
  const _FlowDialog({this.initial});
  final double? initial;

  @override
  State<_FlowDialog> createState() => _FlowDialogState();
}

class _FlowDialogState extends State<_FlowDialog> {
  late final _c = TextEditingController(text: widget.initial?.round().toString() ?? '');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.sFlow),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          key: const ValueKey('s-flow-field'),
          controller: _c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
        ),
        const SizedBox(height: 8),
        Text(l.sFlowHelp),
      ]),
      actions: [
        FilledButton(
          key: const ValueKey('s-flow-save'),
          onPressed: () => Navigator.pop(context, double.tryParse(latinDigits(_c.text.trim())) ?? -1),
          child: Text(l.sSave),
        ),
      ],
    );
  }
}

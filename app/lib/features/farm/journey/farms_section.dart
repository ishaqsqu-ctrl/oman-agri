import 'package:calc_engine/calc_engine.dart' show IrrigationMethod;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/journey/irrigation_schedule.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// Top of the farm page: the farmer's farms, and the way into the add-farm
/// journey (PLAN 1.5).
class FarmsSection extends ConsumerWidget {
  const FarmsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final farms = ref.watch(farmRecordsProvider);
    String method(IrrigationMethod m) => switch (m) {
      IrrigationMethod.drip => l.irrDrip,
      IrrigationMethod.bubbler => l.irrBubbler,
      IrrigationMethod.sprinkler => l.irrSprinkler,
      IrrigationMethod.flood => l.irrFlood,
      IrrigationMethod.falaj => l.irrFalaj,
    };
    final add = Material(
      color: theme.colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        key: const ValueKey('farm-add-journey'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/farm/add'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.add_location_alt_outlined, size: 36, color: theme.colorScheme.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.farmAddJourney, style: theme.textTheme.titleMedium),
                    Text(l.farmAddJourneyNote, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
    if (farms.isEmpty) return Padding(padding: const EdgeInsets.only(bottom: 16), child: add);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.farmMyFarms, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final f in farms)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      key: ValueKey('farm-${f.id}'),
                      leading: Icon(f.remoteId == null ? Icons.phone_android_rounded : Icons.cloud_done_outlined),
                      title: Text(f.name),
                      subtitle: Text('${areaLabel(l, f.areaM2)} · ${method(f.irrigation)}'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/farm/schedule/${f.id}'),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TodayIrrigationTask(farm: f),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Wrap(spacing: 8, runSpacing: 8, children: [
                          OutlinedButton.icon(
                            key: ValueKey('fert-${f.id}'),
                            onPressed: () => context.push('/farm/fertilizer/${f.id}'),
                            icon: const Icon(Icons.grass_rounded),
                            label: Text(l.fOpen),
                          ),
                          OutlinedButton.icon(
                            key: ValueKey('spray-${f.id}'),
                            onPressed: () => context.push('/farm/spray/${f.id}'),
                            icon: const Icon(Icons.pest_control_outlined),
                            label: Text(l.spOpen),
                          ),
                          OutlinedButton.icon(
                            key: ValueKey('labs-${f.id}'),
                            onPressed: () => context.push('/farm/labs/${f.id}'),
                            icon: const Icon(Icons.science_outlined),
                            label: Text(l.labOpen),
                          ),
                          if (f.cropId != null)
                            OutlinedButton.icon(
                              key: ValueKey('pests-${f.id}'),
                              onPressed: () => context.push('/pests?crop=${f.cropId}'),
                              icon: const Icon(Icons.bug_report_outlined),
                              label: Text(l.plOpen),
                            ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          add,
        ],
      ),
    );
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/motion.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/growth_diagram.dart';
import 'package:oman_agri/features/farm/farm_store.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// Where a crop photograph came from (Wikimedia Commons, free licence).
class PhotoCredit {
  const PhotoCredit({required this.slot, required this.author, required this.license, required this.source});
  final String slot, author, license, source;
}

/// The four stages of the life cycle shown with photographs, in order.
enum LifeStage { seedling, vegetative, flowering, harvest }

String cropPhotoAsset(String cropId, String slot) => 'assets/crops/${cropId}_$slot.jpg';

/// crop id -> slot -> credit, from assets/crops/credits.json
/// (written by pipeline/crop_photos.py). A crop without an entry keeps its drawing.
final cropPhotosProvider = FutureProvider<Map<String, Map<String, PhotoCredit>>>((ref) async {
  try {
    final rows = jsonDecode(await rootBundle.loadString('assets/crops/credits.json')) as List;
    final out = <String, Map<String, PhotoCredit>>{};
    for (final r in rows.cast<Map<String, dynamic>>()) {
      (out[r['crop_id'] as String] ??= {})[r['slot'] as String] = PhotoCredit(
        slot: r['slot'] as String,
        author: r['author'] as String? ?? '',
        license: r['license'] as String? ?? '',
        source: r['source'] as String? ?? '',
      );
    }
    return out;
  } catch (_) {
    return const {};
  }
});

/// The photographs of one crop, or empty.
final cropPhotoSetProvider = Provider.family<Map<String, PhotoCredit>, String>(
  (ref, id) => ref.watch(cropPhotosProvider).asData?.value[id] ?? const {},
);

/// What a stage is called, by the kind of plant. Trees and perennials have a
/// yearly cycle, field crops a seasonal one.
String stageName(AppLocalizations l, LifeStage s, Crop crop) {
  final woody = crop.lifecycle == 'tree' || crop.lifecycle == 'perennial';
  return switch (s) {
    LifeStage.seedling => woody ? l.stageYoungPlant : l.stageSeedling,
    LifeStage.vegetative => l.stageVegetative,
    LifeStage.flowering => l.stageFlowering,
    LifeStage.harvest => l.stageHarvest,
  };
}

/// FAO-56 growth stages (initial, development, mid-season, late season) line
/// up with the four photographed stages; what each means is from FAO-56 ch. 6.
String? stageMeaning(AppLocalizations l, LifeStage s) => switch (s) {
  LifeStage.seedling => l.stageInitialText,
  LifeStage.vegetative => l.stageDevelopmentText,
  LifeStage.flowering => l.stageMidText,
  LifeStage.harvest => l.stageLateText,
};

/// The crop's life, from seedling to harvest: one photograph per stage on a
/// vertical line, with the days each stage lasts (FAO-56) where known. If the
/// farmer has planted this crop, the stage it is in now is marked.
class LifeCycleSection extends ConsumerWidget {
  const LifeCycleSection({super.key, required this.crop, required this.accent});
  final Crop crop;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final photos = ref.watch(cropPhotoSetProvider(crop.id));
    // Days per stage from FAO-56, in the order initial, development, mid, late.
    final days = crop.stages.length == 4 ? [for (final s in crop.stages) s.durationDays] : null;
    final planting = ref.watch(farmProvider).where((p) => p.cropId == crop.id).firstOrNull;
    int? current;
    int? age;
    if (planting != null && days != null) {
      age = DateTime.now().difference(planting.plantedOn).inDays;
      var acc = 0;
      for (var i = 0; i < 4; i++) {
        acc += days[i];
        if (age < acc) {
          current = i;
          break;
        }
      }
      current ??= 3;
    }
    final total = days?.fold<int>(0, (a, b) => a + b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (total != null && total > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              l10n.lifeCycleTotal(total),
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ),
        if (age != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(l10n.lifeCyclePlantedAgo(age), style: theme.textTheme.titleSmall?.copyWith(color: accent)),
          ),
        if (days != null) ...[
          GrowthDiagram(days: days, woody: crop.lifecycle == 'tree', accent: accent, age: age),
          const SizedBox(height: 20),
        ],
        for (final s in LifeStage.values)
          _StageRow(
            crop: crop,
            stage: s,
            photo: photos.containsKey(s.name) ? cropPhotoAsset(crop.id, s.name) : null,
            from: days == null ? null : days.take(s.index).fold<int>(0, (a, b) => a + b) + 1,
            to: days?.take(s.index + 1).fold<int>(0, (a, b) => a + b),
            meaning: days == null ? null : stageMeaning(l10n, s),
            accent: accent,
            isNow: current == s.index,
            isLast: s == LifeStage.harvest,
            credit: photos[s.name],
          ),
        if (days != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l10n.lifeCycleSource,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
          ),
      ],
    );
  }
}

class _StageRow extends StatelessWidget {
  const _StageRow({
    required this.crop,
    required this.stage,
    required this.photo,
    required this.from,
    required this.to,
    required this.meaning,
    required this.accent,
    required this.isNow,
    required this.isLast,
    required this.credit,
  });

  final Crop crop;
  final LifeStage stage;
  final String? photo;
  final int? from, to;
  final String? meaning;
  final Color accent;
  final bool isNow, isLast;
  final PhotoCredit? credit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final name = stageName(l10n, stage, crop);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The line of life: a numbered node per stage joined by a stem.
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isNow ? accent : s.surface,
                    border: Border.all(color: accent, width: 2),
                  ),
                  child: Text(
                    '${stage.index + 1}',
                    style: theme.textTheme.labelLarge?.copyWith(color: isNow ? s.surface : accent),
                  ),
                ),
                if (!isLast) Expanded(child: Container(width: 2, color: accent.withValues(alpha: 0.35))),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 8 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(name, style: theme.textTheme.titleMedium)),
                      if (isNow)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(20)),
                          child: Text(
                            l10n.lifeCycleNow,
                            style: theme.textTheme.labelMedium?.copyWith(color: s.surface),
                          ),
                        ),
                    ],
                  ),
                  if (from != null && to != null)
                    Text(l10n.lifeCycleDays(from!, to!), style: theme.textTheme.labelLarge?.copyWith(color: accent)),
                  if (photo != null) ...[
                    const SizedBox(height: 8),
                    _StagePhoto(asset: photo!, label: name, credit: credit),
                  ],
                  if (meaning != null) ...[
                    const SizedBox(height: 8),
                    Text(meaning!, style: theme.textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A stage photograph: rounded, with depth; tap to see it large with its credit.
class _StagePhoto extends StatelessWidget {
  const _StagePhoto({required this.asset, required this.label, required this.credit});
  final String asset, label;
  final PhotoCredit? credit;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: label,
      button: true,
      child: Pressable(
        child: GestureDetector(
          onTap: () => showPhoto(context, asset: asset, title: label, credit: credit),
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.tile),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 14, offset: const Offset(0, 6)),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.tile),
                child: Hero(
                  tag: asset,
                  child: Image.asset(asset, fit: BoxFit.cover, gaplessPlayback: true),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A photograph full size on a dark ground, with who took it and its licence.
Future<void> showPhoto(BuildContext context, {required String asset, required String title, PhotoCredit? credit}) {
  final l10n = AppLocalizations.of(context);
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black.withValues(alpha: 0.88),
      barrierDismissible: true,
      transitionDuration: Motion.reduced(context) ? Duration.zero : Motion.page,
      reverseTransitionDuration: Motion.reduced(context) ? Duration.zero : Motion.pageBack,
      pageBuilder: (context, a, _) => FadeTransition(
        opacity: a,
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: IconButton(
                      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      color: Colors.white,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Expanded(
                    child: InteractiveViewer(
                      maxScale: 4,
                      child: Center(
                        child: Hero(
                          tag: asset,
                          child: Image.asset(asset, fit: BoxFit.contain),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      children: [
                        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white)),
                        if (credit != null)
                          Text(
                            l10n.photoCreditLine(credit.author, credit.license),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white70),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Every photograph on a crop page, credited as its licence asks.
class CropPhotoCredits extends ConsumerWidget {
  const CropPhotoCredits({super.key, required this.crop});
  final Crop crop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final photos = ref.watch(cropPhotoSetProvider(crop.id));
    if (photos.isEmpty) return const SizedBox.shrink();
    String slotName(String slot) => switch (slot) {
      'main' => l10n.photoMain,
      _ => stageName(l10n, LifeStage.values.byName(slot), crop),
    };
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: Material(
        type: MaterialType.transparency,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 20),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          leading: Icon(Icons.photo_camera_outlined, color: theme.colorScheme.outline),
          title: Text(l10n.photoCredits, style: theme.textTheme.titleSmall),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final c in photos.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(slotName(c.slot), style: theme.textTheme.labelLarge),
                    Text(
                      l10n.photoCreditLine(c.author, c.license),
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                    ),
                    SelectableText(
                      c.source,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.secondary),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

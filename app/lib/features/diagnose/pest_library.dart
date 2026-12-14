import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/draft_banner.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/crops/ui/source_button.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/l10n/app_localizations.dart';

/// Crops that have at least one pest in the (filtered) snapshot.
List<Crop> cropsWithPests(KnowledgeSnapshot s) => [
      for (final c in s.crops)
        if (c.pests.any((p) => s.pests.containsKey(p.pestId))) c
    ];

String pestKindLabel(AppLocalizations l, PestKind k) => switch (k) {
      PestKind.insect => l.pkInsect,
      PestKind.mite => l.pkMite,
      PestKind.fungus => l.pkFungus,
      PestKind.oomycete => l.pkOomycete,
      PestKind.bacterium => l.pkBacterium,
      PestKind.phytoplasma => l.pkPhytoplasma,
      PestKind.virus => l.pkVirus,
      PestKind.nematode => l.pkNematode,
    };

IconData pestKindIcon(PestKind k) => switch (k) {
      PestKind.insect || PestKind.mite => Icons.bug_report_outlined,
      PestKind.virus || PestKind.bacterium || PestKind.phytoplasma => Icons.coronavirus_outlined,
      PestKind.nematode => Icons.gesture_rounded,
      _ => Icons.eco_outlined,
    };

/// The closed pest and disease library (SPEC §9, phase 3.1): pests of one crop,
/// those active this month first. No pesticide is named here (rule 6).
class PestLibraryScreen extends ConsumerStatefulWidget {
  const PestLibraryScreen({super.key, this.cropId});
  final String? cropId;

  @override
  ConsumerState<PestLibraryScreen> createState() => _PestLibraryScreenState();
}

class _PestLibraryScreenState extends ConsumerState<PestLibraryScreen> {
  String? _crop;
  bool _activeOnly = false;

  @override
  void initState() {
    super.initState();
    _crop = widget.cropId;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final loc = Localizations.localeOf(context);
    final theme = Theme.of(context);
    final snap = ref.watch(knowledgeProvider).asData?.value;
    final month = ref.watch(todayProvider).month;
    final crops = snap == null ? const <Crop>[] : cropsWithPests(snap);
    final crop = crops.where((c) => c.id == _crop).firstOrNull ?? crops.firstOrNull;
    final links = [
      for (final p in crop?.pests ?? const <CropPestLink>[])
        if (snap!.pests.containsKey(p.pestId) && (!_activeOnly || p.activeIn(month))) p
    ]..sort((a, b) {
        final x = (b.activeIn(month) ? 1 : 0) - (a.activeIn(month) ? 1 : 0);
        return x != 0 ? x : snap!.pests[a.pestId]!.name(loc).compareTo(snap.pests[b.pestId]!.name(loc));
      });
    return Scaffold(
      appBar: AppBar(title: Text(l.plTitle)),
      body: Column(children: [
        const DraftBanner(),
        if (snap == null)
          Padding(padding: const EdgeInsets.all(24), child: Text(l.loading))
        else if (crops.isEmpty)
          Padding(padding: const EdgeInsets.all(24), child: Text(l.plEmpty, style: theme.textTheme.bodyLarge))
        else
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
              Text(l.plIntro, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in crops)
                  ChoiceChip(
                    key: ValueKey('pl-crop-${c.id}'),
                    label: Text(c.localizedName(loc)),
                    selected: c.id == crop!.id,
                    onSelected: (_) => setState(() => _crop = c.id),
                  ),
              ]),
              const SizedBox(height: 8),
              SwitchListTile(
                key: const ValueKey('pl-active'),
                contentPadding: EdgeInsets.zero,
                title: Text(l.plActiveOnly),
                value: _activeOnly,
                onChanged: (v) => setState(() => _activeOnly = v),
              ),
              if (links.isEmpty) Text(l.plNoneActive, style: theme.textTheme.bodyLarge),
              for (final link in links)
                _PestTile(pest: snap.pests[link.pestId]!, link: link, cropId: crop!.id, activeNow: link.activeIn(month)),
            ]),
          ),
      ]),
    );
  }
}

class _PestTile extends StatelessWidget {
  const _PestTile({required this.pest, required this.link, required this.cropId, required this.activeNow});
  final Pest pest;
  final CropPestLink link;
  final String cropId;
  final bool activeNow;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final loc = Localizations.localeOf(context);
    final scheme = Theme.of(context).colorScheme;
    final parts = link.parts(loc);
    return Card(
      key: ValueKey('pl-${pest.id}'),
      child: ListTile(
        minVerticalPadding: 12,
        leading: Icon(pestKindIcon(pest.kind)),
        title: Text(pest.name(loc)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text([pestKindLabel(l, pest.kind), if (parts != null && parts.isNotEmpty) parts].join(' · ')),
          if (activeNow || pest.referral != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(spacing: 6, runSpacing: 6, children: [
                if (activeNow)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.schedule_rounded, size: 18),
                    label: Text(l.plActiveNow),
                  ),
                if (pest.referral != null)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: scheme.errorContainer,
                    avatar: Icon(Icons.report_outlined, size: 18, color: scheme.onErrorContainer),
                    label: Text(pest.referral == PestReferral.ministry ? l.plReferMinistryShort : l.plReferEngineerShort,
                        style: TextStyle(color: scheme.onErrorContainer)),
                  ),
              ]),
            ),
        ]),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => context.push('/pest/${pest.id}?crop=$cropId'),
      ),
    );
  }
}

/// One pest: symptoms, non-chemical prevention, when it is active on the crop,
/// and the referral rule. Treatment with a pesticide waits for confirmation.
class PestDetailScreen extends ConsumerWidget {
  const PestDetailScreen({super.key, required this.pestId, this.cropId});
  final String pestId;
  final String? cropId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final loc = Localizations.localeOf(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final snap = ref.watch(knowledgeProvider).asData?.value;
    final pest = snap?.pests[pestId];
    if (pest == null) return Scaffold(appBar: AppBar(title: Text(l.plTitle)), body: Center(child: Text(l.noData)));
    final crops = [
      for (final c in snap!.crops)
        for (final p in c.pests)
          if (p.pestId == pestId && (cropId == null || c.id == cropId)) (crop: c, link: p)
    ];
    final month = ref.watch(todayProvider).month;
    final lang = loc.languageCode;
    String monthName(int m) => latinDigits(DateFormat.MMM(lang).format(DateTime(2026, m)));

    Widget section(String title, String? body, {Widget? trailing}) => body == null || body.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(title, style: theme.textTheme.titleMedium)), ?trailing]),
              const SizedBox(height: 4),
              Text(body, style: theme.textTheme.bodyLarge),
            ]),
          );

    return Scaffold(
      appBar: AppBar(title: Text(pest.name(loc))),
      body: Column(children: [
        const DraftBanner(),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
            Row(children: [
              Icon(pestKindIcon(pest.kind), color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(pestKindLabel(l, pest.kind), style: theme.textTheme.titleSmall)),
              SourceButton(sourceId: pest.meta.sourceId, page: pest.meta.sourcePage),
            ]),
            if (pest.scientificName != null)
              Text(pest.scientificName!,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
            if (pest.referral != null)
              Card(
                key: const ValueKey('pd-referral'),
                margin: const EdgeInsets.only(top: 12),
                color: scheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(Icons.report_outlined, color: scheme.onErrorContainer),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(pest.referral == PestReferral.ministry ? l.plReferMinistry : l.plReferEngineer,
                              style: theme.textTheme.titleMedium?.copyWith(color: scheme.onErrorContainer))),
                    ]),
                    if (pest.referralReason(loc) != null) ...[
                      const SizedBox(height: 6),
                      Text(pest.referralReason(loc)!,
                          style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onErrorContainer)),
                    ],
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      key: const ValueKey('pd-ask'),
                      onPressed: () => context.push(
                          '/consult/new?topic=diagnosis&pest=${pest.id}${cropId == null ? '' : '&crop=$cropId'}'),
                      icon: const Icon(Icons.support_agent_outlined),
                      label: Text(l.csEntryAsk),
                    ),
                  ]),
                ),
              ),
            section(l.plSymptoms, pest.symptoms(loc)),
            section(l.plPrevention, pest.prevention(loc)),
            for (final e in crops)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(l.plOnCrop(e.crop.localizedName(loc)), style: theme.textTheme.titleMedium)),
                    SourceButton(sourceId: e.link.meta.sourceId, page: e.link.meta.sourcePage),
                  ]),
                  if (e.link.parts(loc) case final p? when p.isNotEmpty) Text(l.plParts(p), style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 6),
                  if (e.link.activeMonths.isEmpty)
                    Text(l.plMonthsUnknown, style: theme.textTheme.bodyMedium)
                  else
                    Wrap(spacing: 4, runSpacing: 4, children: [
                      for (var m = 1; m <= 12; m++)
                        Container(
                          key: ValueKey('pd-m-${e.crop.id}-$m'),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: e.link.activeIn(m) ? scheme.primaryContainer : scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                            border: m == month ? Border.all(color: scheme.primary, width: 2) : null,
                          ),
                          child: Text(monthName(m),
                              style: TextStyle(
                                  color: e.link.activeIn(m) ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
                                  fontWeight: e.link.activeIn(m) ? FontWeight.w600 : null)),
                        ),
                    ]),
                  if (e.link.monthsNote(loc) case final n? when n.isNotEmpty)
                    Padding(padding: const EdgeInsets.only(top: 6), child: Text(n, style: theme.textTheme.bodyMedium)),
                ]),
              ),
            Card(
              margin: const EdgeInsets.only(top: 20),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.info_outline, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(l.plNoPesticideNote, style: theme.textTheme.bodyLarge)),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

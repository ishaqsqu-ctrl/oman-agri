import 'package:calc_engine/calc_engine.dart'
    show CropFit, EcBasis, LimeLevel, OmClass, PhClass, SalinityClass, SoilClass;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/water_ui.dart' show WaterCard, parseNum;
import 'package:oman_agri/features/labs/soil_tests.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

final _n = NumberFormat('#,##0.##', 'en');

/// Lab tests home: pick the farm the report belongs to (PLAN 4.1).
class LabsHomeScreen extends ConsumerWidget {
  const LabsHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final farms = ref.watch(farmRecordsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.labTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (farms.isEmpty) ...[
            Text(l.labNoFarm, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const ValueKey('lab-add-farm'),
              onPressed: () => context.push('/farm/add'),
              icon: const Icon(Icons.add),
              label: Text(l.farmAddJourney),
            ),
          ] else ...[
            Text(l.labFarmsHint, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 12),
            for (final f in farms)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  key: ValueKey('lab-farm-${f.id}'),
                  minTileHeight: 56,
                  leading: Icon(Icons.science_outlined, color: theme.colorScheme.primary),
                  title: Text(f.name, style: theme.textTheme.titleMedium),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/farm/labs/${f.id}'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// One farm's soil, water and leaf tests.
class LabScreen extends ConsumerWidget {
  const LabScreen({super.key, required this.farmId});
  final String farmId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final farm = ref.watch(farmRecordsProvider).where((f) => f.id == farmId).firstOrNull;
    if (farm == null) return Scaffold(appBar: AppBar(title: Text(l.labTitle)));
    final crop = ref.watch(knowledgeProvider).asData?.value.crops.where((c) => c.id == farm.cropId).firstOrNull;
    final tests = [
      for (final t in ref.watch(soilTestsProvider))
        if (t.farmId == farmId) t,
    ];
    final isTree = farm.trees != null || (crop?.categories.contains(CropCategory.tree) ?? false);
    String date(DateTime d) => latinDigits(DateFormat.yMMMd(locale.languageCode).format(d));

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text, style: theme.textTheme.titleLarge),
    );

    return Scaffold(
      appBar: AppBar(title: Text('${l.labTitle} · ${farm.name}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          heading(l.labSoil),
          FilledButton.icon(
            key: const ValueKey('lab-add'),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (_) => AddSoilTestSheet(farm: farm),
            ),
            icon: const Icon(Icons.add),
            label: Text(l.labAddSoil),
          ),
          const SizedBox(height: 12),
          if (tests.isEmpty)
            Text(l.labNoSoil, key: const ValueKey('lab-none'), style: theme.textTheme.bodyLarge)
          else ...[
            Row(
              children: [
                Expanded(child: Text(l.labLatest(date(tests.first.date)), style: theme.textTheme.titleMedium)),
                _DeleteButton(test: tests.first),
              ],
            ),
            if (tests.first.lab != null) Text(tests.first.lab!, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            for (final r in readSoilTest(tests.first, crop: crop?.requirements, farmTexture: farm.soil.texture))
              _ReadingCard(reading: r, cropName: crop?.localizedName(locale), farmId: farmId),
            if (tests.length > 1) ...[
              heading(l.labHistory),
              for (final t in tests.skip(1))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(date(t.date)),
                  subtitle: t.lab == null ? null : Text(t.lab!),
                  trailing: _DeleteButton(test: t),
                ),
              _CompareTable(tests: tests.take(4).toList(), date: date),
            ],
          ],
          heading(l.labWater),
          WaterCard(crops: [?crop]),
          heading(l.labLeaf),
          Text(l.labLeafBody, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const ValueKey('lab-leaf-ask'),
            onPressed: () => context.push('/consult/new?topic=fertilizer&farm=$farmId'),
            icon: const Icon(Icons.support_agent_outlined),
            label: Text(l.labLeafAsk),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: ExpansionTile(
              key: const ValueKey('lab-guide'),
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(l.labGuide, style: theme.textTheme.titleMedium),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, s) in [
                  l.labGuide1,
                  l.labGuide2,
                  isTree ? l.labGuide3Tree : l.labGuide3Field,
                  l.labGuide4,
                  l.labGuide5,
                  l.labGuide6,
                  l.labGuide7,
                ].indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('${i + 1}. $s', style: theme.textTheme.bodyLarge),
                  ),
                Text(l.labGuideSource, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(l.labSources, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _DeleteButton extends ConsumerWidget {
  const _DeleteButton({required this.test});
  final SoilTest test;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    key: ValueKey('lab-del-${test.id}'),
    tooltip: AppLocalizations.of(context).labDelete,
    icon: const Icon(Icons.delete_outline),
    onPressed: () => ref.read(soilTestsProvider.notifier).remove(test.id),
  );
}

String _itemLabel(AppLocalizations l, SoilItem i) => switch (i) {
  SoilItem.salinity => l.labSalinity,
  SoilItem.ph => l.labPhLabel,
  SoilItem.lime => l.labLimeLabel,
  SoilItem.organicMatter => l.labOmLabel,
  SoilItem.phosphorus => l.labPLabel,
  SoilItem.potassium => l.labKLabel,
};

String _withUnit(AppLocalizations l, SoilItem i, double v) => switch (i) {
  SoilItem.salinity => '${_n.format(v)} ${l.labUnitDsm}',
  SoilItem.ph => _n.format(v),
  SoilItem.lime || SoilItem.organicMatter => '${_n.format(v)}%',
  SoilItem.phosphorus || SoilItem.potassium => '${_n.format(v)} ${l.labUnitMgKg}',
};

/// One value from the report, with what it means in plain words.
class _ReadingCard extends StatelessWidget {
  const _ReadingCard({required this.reading, required this.cropName, required this.farmId});
  final SoilReading reading;
  final String? cropName;
  final String farmId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = reading;
    final (bg, fg, icon, toneText) = switch (r.tone) {
      Tone.good => (cs.primaryContainer, cs.onPrimaryContainer, Icons.check_circle_outline, l.labToneGood),
      Tone.watch => (cs.tertiaryContainer, cs.onTertiaryContainer, Icons.visibility_outlined, l.labToneWatch),
      Tone.problem => (cs.errorContainer, cs.onErrorContainer, Icons.warning_amber_rounded, l.labToneProblem),
    };
    final crop = cropName;
    final lines = <String>[
      ...switch (r.item) {
        SoilItem.salinity => [
          if (r.needsPaste) l.labSalNeedsPaste,
          if (r.klass case final SalinityClass k)
            switch (k) {
              SalinityClass.veryLow => l.labSalClassVeryLow,
              SalinityClass.low => l.labSalClassLow,
              SalinityClass.moderate => l.labSalClassModerate,
              SalinityClass.high => l.labSalClassHigh,
              SalinityClass.veryHigh => l.labSalClassVeryHigh,
            },
          if (r.yieldPct != null && crop != null)
            r.yieldPct! >= 100 ? l.labSalFull(crop) : l.labSalYield(crop, r.yieldPct!.floor()),
          if (!r.needsPaste && r.tone != Tone.good) l.labSalAction,
        ],
        SoilItem.ph => [
          if (r.klass case final PhClass k)
            switch (k) {
              PhClass.stronglyAcid => l.labPhStronglyAcid,
              PhClass.moderatelyAcid => l.labPhModeratelyAcid,
              PhClass.slightlyAcid => l.labPhSlightlyAcid,
              PhClass.neutral => l.labPhNeutral,
              PhClass.slightlyAlkaline => l.labPhSlightlyAlkaline,
              PhClass.moderatelyAlkaline => l.labPhModeratelyAlkaline,
              PhClass.stronglyAlkaline => l.labPhStronglyAlkaline,
            },
          if (r.cropFit != null && crop != null)
            switch (r.cropFit!) {
              CropFit.below => l.labPhBelow(crop),
              CropFit.within => l.labPhWithin(crop),
              CropFit.above => l.labPhAbove(crop),
            },
          if (r.ironZincRisk) l.labPhIronZinc,
        ],
        SoilItem.lime => [
          if (r.klass case final LimeLevel k)
            switch (k) {
              LimeLevel.low => l.labLimeLow,
              LimeLevel.medium => l.labLimeMedium,
              LimeLevel.high => l.labLimeHigh,
            },
        ],
        SoilItem.organicMatter => [
          if (r.needsTexture) l.labOmNeedsTexture,
          if (r.klass case final OmClass k) ...[
            switch (k) {
              OmClass.veryLow => l.labOmVeryLow,
              OmClass.low => l.labOmLow,
              OmClass.medium => l.labOmMedium,
              OmClass.high => l.labOmHigh,
              OmClass.veryHigh => l.labOmVeryHigh,
            },
            if (r.tone != Tone.good) l.labOmAction,
          ],
        ],
        SoilItem.phosphorus || SoilItem.potassium => [
          if (r.soilClass case final SoilClass c)
            switch (c) {
              SoilClass.veryLow => l.labClassVeryLow,
              SoilClass.low => l.labClassLow,
              SoilClass.medium => l.labClassMedium,
              SoilClass.high => l.labClassHigh,
              SoilClass.veryHigh => l.labClassVeryHigh,
            },
          l.labNutrientEffect,
        ],
      },
    ];
    final nutrient = r.item == SoilItem.phosphorus || r.item == SoilItem.potassium;
    return Card(
      key: ValueKey('lab-read-${r.item.name}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_itemLabel(l, r.item)}: ${_withUnit(l, r.item, r.value)}',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Container(
                  key: ValueKey('lab-tone-${r.item.name}-${r.tone.name}'),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 18, color: fg),
                      const SizedBox(width: 4),
                      Text(toneText, style: theme.textTheme.labelLarge?.copyWith(color: fg)),
                    ],
                  ),
                ),
              ],
            ),
            for (final s in lines)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(s, style: theme.textTheme.bodyLarge),
              ),
            if (nutrient)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: ValueKey('lab-fert-${r.item.name}'),
                  onPressed: () => context.push('/farm/fertilizer/$farmId'),
                  child: Text(l.labOpenFert),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The last few reports side by side, to see a trend over the years.
class _CompareTable extends StatelessWidget {
  const _CompareTable({required this.tests, required this.date});
  final List<SoilTest> tests;
  final String Function(DateTime) date;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    double? value(SoilTest t, SoilItem i) => switch (i) {
      SoilItem.salinity => t.ece,
      SoilItem.ph => t.ph,
      SoilItem.lime => t.limePct,
      SoilItem.organicMatter => t.organicMatterPct,
      SoilItem.phosphorus => t.pMgKg,
      SoilItem.potassium => t.kMgKg,
    };
    final items = [
      for (final i in SoilItem.values)
        if (tests.any((t) => value(t, i) != null)) i,
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ExpansionTile(
        key: const ValueKey('lab-compare'),
        title: Text(l.labCompare, style: Theme.of(context).textTheme.titleMedium),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: DataTable(
              columns: [
                const DataColumn(label: SizedBox.shrink()),
                for (final t in tests.reversed) DataColumn(label: Text(date(t.date)), numeric: true),
              ],
              rows: [
                for (final i in items)
                  DataRow(
                    cells: [
                      DataCell(Text(_itemLabel(l, i))),
                      for (final t in tests.reversed)
                        DataCell(
                          Text(switch (value(t, i)) {
                            final v? => _n.format(v),
                            null => '–',
                          }),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Typing in a soil report.
class AddSoilTestSheet extends ConsumerStatefulWidget {
  const AddSoilTestSheet({super.key, required this.farm});
  final FarmRecord farm;

  @override
  ConsumerState<AddSoilTestSheet> createState() => _AddSoilTestSheetState();
}

class _AddSoilTestSheetState extends ConsumerState<AddSoilTestSheet> {
  DateTime _date = DateTime.now();
  EcBasis _basis = EcBasis.unknown;
  final _lab = TextEditingController();
  // Field, plausible range.
  late final _fields = <String, (TextEditingController, double, double)>{
    'ec': (TextEditingController(), 0, 200),
    'ph': (TextEditingController(), 3, 11),
    'om': (TextEditingController(), 0, 100),
    'lime': (TextEditingController(), 0, 100),
    'p': (TextEditingController(), 0, 1000),
    'k': (TextEditingController(), 0, 5000),
    'sand': (TextEditingController(), 0, 100),
    'silt': (TextEditingController(), 0, 100),
    'clay': (TextEditingController(), 0, 100),
  };
  String? _error;

  @override
  void dispose() {
    _lab.dispose();
    for (final f in _fields.values) {
      f.$1.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final v = <String, double?>{};
    for (final MapEntry(:key, value: (c, lo, hi)) in _fields.entries) {
      if (c.text.trim().isEmpty) {
        v[key] = null;
        continue;
      }
      final x = parseNum(c.text);
      if (x == null || x < lo || x > hi) return setState(() => _error = l.labBadValue);
      v[key] = x;
    }
    final tex = [v['sand'], v['silt'], v['clay']];
    if (tex.any((x) => x != null)) {
      if (tex.any((x) => x == null)) return setState(() => _error = l.labSumBad);
      final sum = tex.fold<double>(0, (a, x) => a + x!);
      if (sum < 95 || sum > 105) return setState(() => _error = l.labSumBad);
    }
    final t = SoilTest(
      id: '',
      farmId: widget.farm.id,
      date: DateTime(_date.year, _date.month, _date.day),
      ecDsm: v['ec'],
      ecBasis: _basis,
      ph: v['ph'],
      organicMatterPct: v['om'],
      limePct: v['lime'],
      pMgKg: v['p'],
      kMgKg: v['k'],
      sandPct: v['sand'],
      siltPct: v['silt'],
      clayPct: v['clay'],
      lab: _lab.text.trim().isEmpty ? null : _lab.text.trim(),
    );
    if (t.isEmpty) return setState(() => _error = l.labEmpty);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    await ref.read(soilTestsProvider.notifier).add(t);
    nav.pop();
    messenger.showSnackBar(SnackBar(content: Text(l.labSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    Widget num(String key, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        key: ValueKey('lab-$key'),
        controller: _fields[key]!.$1,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          Text(l.labAddSoil, style: theme.textTheme.titleLarge),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(l.labDate),
            subtitle: Text(latinDigits(DateFormat.yMMMd(lang).format(_date))),
            onTap: () async {
              final now = DateTime.now();
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2000),
                lastDate: now,
              );
              if (d != null) setState(() => _date = d);
            },
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              key: const ValueKey('lab-name'),
              controller: _lab,
              decoration: InputDecoration(labelText: l.labName, border: const OutlineInputBorder()),
            ),
          ),
          num('ec', l.labEc),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DropdownButtonFormField<EcBasis>(
              key: const ValueKey('lab-basis'),
              initialValue: _basis,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.labEcBasis, border: const OutlineInputBorder()),
              items: [
                for (final b in EcBasis.values)
                  DropdownMenuItem(
                    value: b,
                    child: Text(switch (b) {
                      EcBasis.saturatedPaste => l.labBasisPaste,
                      EcBasis.ratio1to1 => l.labBasis11,
                      EcBasis.ratio1to5 => l.labBasis15,
                      EcBasis.unknown => l.labBasisUnknown,
                    }),
                  ),
              ],
              onChanged: (b) => setState(() => _basis = b ?? EcBasis.unknown),
            ),
          ),
          num('ph', l.labPh),
          num('om', l.labOm),
          num('lime', l.labLime),
          num('p', l.labP),
          num('k', l.labK),
          num('sand', l.labSand),
          num('silt', l.labSilt),
          num('clay', l.labClay),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _error!,
                key: const ValueKey('lab-error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          FilledButton(key: const ValueKey('lab-save'), onPressed: _save, child: Text(l.labSave)),
        ],
      ),
    );
  }
}

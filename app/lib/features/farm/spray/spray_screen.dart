import 'package:calc_engine/calc_engine.dart'
    show SprayHour, sameModeAsLast, firstHarvestDay, phiConflict, reEntryAt, sprayWindows;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/season.dart';
import 'package:oman_agri/features/farm/farm_location.dart' show nearestWilayat;
import 'package:oman_agri/features/farm/spray/spray_record.dart';
import 'package:oman_agri/features/farm/spray/spray_shops.dart';
import 'package:oman_agri/features/map/map_labels.dart' show placeNamesProvider;
import 'package:oman_agri/features/store/store_screens.dart' show waNumber;
import 'package:url_launcher/url_launcher.dart';
import 'package:oman_agri/features/store/store_repository.dart';
import 'package:oman_agri/features/weather/weather.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

final pesticideOffersProvider = FutureProvider<List<FertOffer>>((ref) async {
  if (!ref.watch(hasBackendProvider)) return const [];
  return ref.watch(storeRepositoryProvider).pesticideOffers();
});

/// Spray windows in the next 48 hours at the farm (SPEC §8).
final sprayWindowsProvider =
    FutureProvider.family<List<({DateTime from, DateTime to})>?, ({String farmId, int rainFree})>((ref, k) async {
      final farm = ref.watch(farmRecordsProvider).where((f) => f.id == k.farmId).firstOrNull;
      if (farm == null) return null;
      WeatherReport? w;
      try {
        w = await ref.watch(weatherServiceProvider).forecast(lat: farm.location.lat, lon: farm.location.lon);
      } catch (_) {}
      if (w == null || w.hours.isEmpty) return null;
      final now = DateTime.now();
      final hours = [
        for (final h in w.hours)
          if (!h.time.isBefore(DateTime(now.year, now.month, now.day, now.hour)) &&
              h.time.isBefore(now.add(const Duration(hours: 48))))
            SprayHour(time: h.time, windKmh: h.windMs * 3.6, tempC: h.tempC, rainMm: h.rainMm),
      ];
      return sprayWindows(hours, rainFreeHours: k.rainFree);
    });

final _n = NumberFormat('#,##0.#', 'en');

/// True when the crop is in its FAO-56 mid-season stage on [day], which for
/// most crops includes flowering (bee warning, SPEC §8).
bool mayBeFlowering(Crop? crop, DateTime? plantedOn, DateTime day) {
  if (crop == null || crop.stages.isEmpty || plantedOn == null) return false;
  final pos = SeasonPosition.of(crop.stages, day: dayOfSeason(plantedOn, day));
  return pos.status == SeasonStatus.growing && pos.stageIndex != null && crop.stages[pos.stageIndex!].stage == 'mid';
}

class SprayScreen extends ConsumerWidget {
  const SprayScreen({super.key, required this.farmId});
  final String farmId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final farm = ref.watch(farmRecordsProvider).where((f) => f.id == farmId).firstOrNull;
    final sprays = [
      for (final s in ref.watch(spraysProvider))
        if (s.farmId == farmId) s,
    ];
    if (farm == null) return Scaffold(appBar: AppBar(title: Text(l.spTitle)));
    String d(DateTime x) => latinDigits(DateFormat.yMMMEd(lang).format(x));
    return Scaffold(
      appBar: AppBar(title: Text('${l.spTitle} · ${farm.name}')),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('sp-add'),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => AddSpraySheet(farm: farm),
        ),
        icon: const Icon(Icons.add),
        label: Text(l.spAdd),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          if (sprays.isEmpty) Text(l.spNone, style: theme.textTheme.bodyLarge),
          for (final s in sprays)
            Card(
              key: ValueKey('sp-${s.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('${s.productName} · ${s.pest}', style: theme.textTheme.titleMedium),
                    Text(
                      s.doneAt != null ? l.spDoneAt(d(s.doneAt!)) : l.spDate(d(s.plannedOn)),
                      style: theme.textTheme.bodyMedium,
                    ),
                    Text(
                      l.spFirstHarvest(d(firstHarvestDay(s.sprayDay, s.label.phiDays))),
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (s.plannedHarvest != null && phiConflict(s.sprayDay, s.label.phiDays, s.plannedHarvest!))
                      Text(
                        l.spPhiConflict,
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                      ),
                    if (s.doneAt != null && (s.label.reiHours ?? 0) > 0)
                      Text(
                        l.spRei(
                          latinDigits(DateFormat.MMMEd(lang).add_Hm().format(reEntryAt(s.doneAt!, s.label.reiHours!))),
                        ),
                      ),
                    if (s.doneAt == null) SprayShops(spray: s, farm: farm),
                    if (s.doneAt == null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FilledButton.tonalIcon(
                          key: ValueKey('sp-done-${s.id}'),
                          onPressed: () => ref.read(spraysProvider.notifier).markDone(s.id, DateTime.now()),
                          icon: const Icon(Icons.check_rounded),
                          label: Text(l.spDone),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Add a spray: pest, product (store label or typed label), volumes, date;
/// shows the engine's tanks and product per tank, the PHI, rotation, bee and
/// spray-window advice before saving.
class AddSpraySheet extends ConsumerStatefulWidget {
  const AddSpraySheet({super.key, required this.farm});
  final FarmRecord farm;

  @override
  ConsumerState<AddSpraySheet> createState() => _AddSpraySheetState();
}

class _AddSpraySheetState extends ConsumerState<AddSpraySheet> {
  final _pest = TextEditingController();
  final _name = TextEditingController();
  final _ai = TextEditingController();
  final _dose = TextEditingController();
  final _phi = TextEditingController();
  final _rei = TextEditingController();
  final _moa = TextEditingController();
  final _tank = TextEditingController(text: '16');
  final _volume = TextEditingController();
  bool _perHa = false;
  bool _manual = true;
  FertOffer? _offer;
  late DateTime _date = ref.read(todayProvider);
  DateTime? _harvest;

  @override
  void dispose() {
    for (final c in [_pest, _name, _ai, _dose, _phi, _rei, _moa, _tank, _volume]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _num(TextEditingController c) => double.tryParse(latinDigits(c.text.trim()));

  LabelInfo? get _label {
    if (!_manual) return _offer?.product.label;
    final dose = _num(_dose), phi = int.tryParse(_phi.text.trim());
    if (_ai.text.trim().length < 2 || dose == null || dose <= 0 || phi == null) return null;
    return LabelInfo(
      activeIngredient: _ai.text.trim(),
      dose: dose,
      perHectare: _perHa,
      phiDays: phi,
      reiHours: int.tryParse(_rei.text.trim()),
      moaGroup: _moa.text.trim().isEmpty ? null : _moa.text.trim(),
    );
  }

  SprayRecord? _record() {
    final label = _label, tank = _num(_tank), vol = _num(_volume);
    if (label == null || tank == null || vol == null || _pest.text.trim().isEmpty) return null;
    final byTree = widget.farm.trees != null;
    return SprayRecord(
      id: SprayRecord.newId(),
      farmId: widget.farm.id,
      pest: _pest.text.trim(),
      productName: _manual
          ? (_name.text.trim().isEmpty ? label.activeIngredient : _name.text.trim())
          : _offer!.product.name,
      label: label,
      tankLitres: tank,
      litresPerTree: byTree ? vol : null,
      litresPerHa: byTree ? null : vol,
      plannedOn: _date,
      plannedHarvest: _harvest,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final snap = ref.watch(knowledgeProvider).asData?.value;
    final crop = snap?.crops.where((c) => c.id == widget.farm.cropId).firstOrNull;
    final label = _label;
    final banned = label != null && snap?.bannedMatch(label.activeIngredient) != null;
    final rec = _record();
    String? error;
    Widget? preview;
    if (rec != null && !banned) {
      try {
        final r = computeSpray(rec, areaM2: widget.farm.areaM2, trees: widget.farm.trees);
        final unit = rec.label.packUnit ?? (rec.label.perHectare ? 'ml/g' : 'ml/g');
        final previous = [
          for (final s in ref.watch(spraysProvider))
            if (s.farmId == widget.farm.id && !s.plannedOn.isAfter(_date)) s.label.moaGroup,
        ];
        final windows = ref
            .watch(sprayWindowsProvider((farmId: widget.farm.id, rainFree: rec.label.rainFreeHours ?? 0)))
            .asData
            ?.value;
        String hm(DateTime x) => latinDigits(DateFormat.Hm(lang).format(x));
        preview = Card(
          key: const ValueKey('sp-preview'),
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.spResult(_n.format(r.sprayLitres), '${r.tanks}', _n.format(r.productPerTank), unit),
                  style: theme.textTheme.titleSmall,
                ),
                if (r.packs != null) Text(l.spPacks('${r.packs}')),
                Text(
                  l.spFirstHarvest(
                    latinDigits(DateFormat.yMMMEd(lang).format(firstHarvestDay(_date, rec.label.phiDays))),
                  ),
                ),
                if (_harvest != null && phiConflict(_date, rec.label.phiDays, _harvest!))
                  Text(l.spPhiConflict, style: TextStyle(color: theme.colorScheme.error)),
                if (sameModeAsLast(rec.label.moaGroup, previous))
                  Text(l.spRotation(rec.label.moaGroup!), style: TextStyle(color: theme.colorScheme.error)),
                if (mayBeFlowering(crop, widget.farm.plantedOn, _date)) Text(l.spBees),
                if (windows != null)
                  Text(
                    windows.isEmpty
                        ? l.spNoWindow
                        : l.spWindow(hm(windows.first.from), hm(windows.first.to), '3–15', '< 30'),
                  ),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(l.spHow),
                  children: [
                    for (final st in r.steps)
                      Text(
                        '${st.formula} = ${fmtNum(st.value)} ${st.unit}',
                        textDirection: TextDirection.ltr,
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      } catch (e) {
        error = '$e';
      }
    }
    Widget num(TextEditingController c, String label, String key, {bool decimal = true}) => TextField(
      key: ValueKey(key),
      controller: c,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(labelText: label),
      onChanged: (_) => setState(() {}),
    );
    final offers = ref.watch(pesticideOffersProvider).asData?.value ?? const <FertOffer>[];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        padding: const EdgeInsets.all(16),
        shrinkWrap: true,
        children: [
          Text(l.spAdd, style: theme.textTheme.titleLarge),
          TextField(
            key: const ValueKey('sp-pest'),
            controller: _pest,
            decoration: InputDecoration(labelText: l.spPest),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: true, label: Text(l.spManual)),
              ButtonSegment(value: false, label: Text(l.spFromStore), enabled: offers.isNotEmpty),
            ],
            selected: {_manual},
            onSelectionChanged: (v) => setState(() => _manual = v.first),
          ),
          if (!_manual)
            DropdownButtonFormField<FertOffer>(
              key: const ValueKey('sp-offer'),
              isExpanded: true,
              initialValue: _offer,
              decoration: InputDecoration(labelText: l.spProduct),
              items: [
                for (final o in offers)
                  DropdownMenuItem(
                    value: o,
                    child: Text('${o.product.name} · ${o.product.label!.activeIngredient} · ${o.shop.name}'),
                  ),
              ],
              onChanged: (o) => setState(() => _offer = o),
            )
          else ...[
            TextField(
              controller: _name,
              decoration: InputDecoration(labelText: l.spProductName),
            ),
            TextField(
              key: const ValueKey('sp-ai'),
              controller: _ai,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: l.pAi),
              onChanged: (_) => setState(() {}),
            ),
            num(_dose, l.pDose, 'sp-dose'),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(l.pPerLitre)),
                ButtonSegment(value: true, label: Text(l.pPerHa)),
              ],
              selected: {_perHa},
              onSelectionChanged: (v) => setState(() => _perHa = v.first),
            ),
            num(_phi, l.pPhi, 'sp-phi', decimal: false),
            num(_rei, l.pRei, 'sp-rei', decimal: false),
            TextField(
              controller: _moa,
              decoration: InputDecoration(labelText: l.pMoa),
              onChanged: (_) => setState(() {}),
            ),
          ],
          if (banned)
            Text(
              l.spBanned,
              key: const ValueKey('sp-banned'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          num(_tank, l.spTank, 'sp-tank'),
          num(_volume, widget.farm.trees != null ? l.spPerTree : l.spPerHa, 'sp-volume'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.spDate(latinDigits(DateFormat.yMMMEd(lang).format(_date)))),
            trailing: const Icon(Icons.event),
            onTap: () async {
              final today = ref.read(todayProvider);
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: today.subtract(const Duration(days: 30)),
                lastDate: today.add(const Duration(days: 365)),
              );
              if (d != null) setState(() => _date = d);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_harvest == null ? l.spHarvest : latinDigits(DateFormat.yMMMEd(lang).format(_harvest!))),
            trailing: const Icon(Icons.agriculture_outlined),
            onTap: () async {
              final today = ref.read(todayProvider);
              final d = await showDatePicker(
                context: context,
                initialDate: _harvest ?? _date,
                firstDate: today,
                lastDate: today.add(const Duration(days: 730)),
              );
              if (d != null) setState(() => _harvest = d);
            },
          ),
          ?preview,
          if (error != null) Text(error, style: TextStyle(color: theme.colorScheme.error)),
          const SizedBox(height: 8),
          FilledButton(
            key: const ValueKey('sp-save'),
            onPressed: rec == null || banned || error != null
                ? null
                : () async {
                    await ref.read(spraysProvider.notifier).add(rec);
                    if (context.mounted) Navigator.pop(context);
                  },
            child: Text(l.spSave),
          ),
        ],
      ),
    );
  }
}

final _omr3 = NumberFormat('#,##0.000', 'en');
final _num1 = NumberFormat('#,##0.#', 'en');

/// The cheapest shops for a planned spray's active ingredient, with the
/// engine's packs and cost, and a WhatsApp order (research item 5).
class SprayShops extends ConsumerWidget {
  const SprayShops({super.key, required this.spray, required this.farm});
  final SprayRecord spray;
  final FarmRecord farm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(hasBackendProvider)) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offers = ref.watch(pesticideOffersProvider).asData?.value;
    if (offers == null) return const SizedBox.shrink();
    final snap = ref.watch(knowledgeProvider).asData?.value;
    final places = ref.watch(placeNamesProvider).asData?.value ?? const [];
    final wilayat = nearestWilayat(places, farm.location.lat, farm.location.lon)?.id;
    final options = sprayBuyOptions(
      spray,
      offers,
      areaM2: farm.areaM2,
      trees: farm.trees,
      wilayatId: wilayat,
      isBanned: (ai) => snap?.bannedMatch(ai) != null,
    ).take(3).toList();
    return Container(
      key: ValueKey('sp-buy-${spray.id}'),
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.spBuyTitle, style: theme.textTheme.titleSmall),
          if (options.isEmpty)
            Text(l.spBuyNone, style: theme.textTheme.bodyMedium)
          else ...[
            for (final b in options)
              Text(
                l.spBuyLine(
                  b.offer.shop.name,
                  '${b.packs}',
                  _num1.format(b.offer.product.label!.packSize),
                  b.offer.product.label!.packUnit ?? '',
                  _omr3.format(b.cost),
                ),
                style: b == options.first ? theme.textTheme.bodyLarge : theme.textTheme.bodyMedium,
              ),
            Text(l.spBuyNote, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
            if (options.first.offer.shop.whatsapp != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: ValueKey('sp-order-${spray.id}'),
                  icon: const Icon(Icons.chat_outlined),
                  label: Text(l.fOrderWhatsApp(options.first.offer.shop.name)),
                  onPressed: () {
                    final b = options.first;
                    final item =
                        '- ${b.offer.product.name}: ${b.packs} × ${_num1.format(b.offer.product.label!.packSize)} '
                        '${b.offer.product.label!.packUnit ?? ''}';
                    launchUrl(
                      Uri.https('wa.me', '/${waNumber(b.offer.shop.whatsapp!)}', {'text': l.spOrderMessage(item)}),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }
}

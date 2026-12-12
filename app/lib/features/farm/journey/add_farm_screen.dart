import 'dart:math' as math;

import 'package:calc_engine/calc_engine.dart'
    show CalcInputError, Confidence, IrrigationMethod, LatLon, UsdaTexture, polygonAreaM2, usdaTexture;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/core/auth.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/crop_art.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/farm/farm_location.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/farm_store.dart';
import 'package:oman_agri/features/farm/journey/farm_map.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/journey/first_irrigation.dart';
import 'package:oman_agri/features/map/crop_suitability.dart';
import 'package:oman_agri/features/map/map_data.dart';
import 'package:oman_agri/features/map/map_labels.dart';
import 'package:oman_agri/features/map/suitability.dart';
import 'package:oman_agri/features/weather/weather.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// The add-farm journey (SPEC §3, PLAN 1.5): place → plot → crop →
/// irrigation → soil and water (optional) → the first irrigation figure.
/// Built to take under two minutes: about ten taps when the farmer accepts
/// the defaults.
class AddFarmScreen extends ConsumerStatefulWidget {
  const AddFarmScreen({super.key});

  @override
  ConsumerState<AddFarmScreen> createState() => _AddFarmScreenState();
}

enum _AreaMode { draw, type }

class _AddFarmScreenState extends ConsumerState<AddFarmScreen> {
  static const _steps = 6;
  static const _oman = LatLon(21.0, 57.0);

  int _step = 0;
  LatLon? _point;
  LatLon _camera = _oman;
  double _zoom = 5.6;
  bool _locating = false;
  String? _locError;

  _AreaMode _areaMode = _AreaMode.draw;
  final _corners = <LatLon>[];
  final _areaText = TextEditingController();

  String? _cropId;
  late DateTime _plantedOn = ref.read(todayProvider);
  final _search = TextEditingController();

  IrrigationMethod? _irrigation;

  SoilLevel _soilLevel = SoilLevel.map;
  HandTexture? _hand;
  bool _gravel = false, _saltCrust = false;
  Infiltration? _infiltration;
  UsdaTexture? _texture; // chosen from the lab report
  final _lab = {
    for (final k in ['sand', 'silt', 'clay', 'ec', 'ph', 'om']) k: TextEditingController(),
  };
  WaterSource? _waterSource;
  final _waterEc = TextEditingController();

  final _name = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_areaText, _search, _waterEc, _name, ..._lab.values]) {
      c.dispose();
    }
    super.dispose();
  }

  EnvCell? get _cell {
    final p = _point;
    final data = ref.read(mapDataProvider).asData?.value;
    return p == null || data == null ? null : data.cellAt(p.lat, p.lon);
  }

  // ---- area ---------------------------------------------------------------

  /// The plot area (m²) and, when the drawing is not usable, why.
  ({double? area, String? problem}) _area(AppLocalizations l) {
    if (_areaMode == _AreaMode.type) {
      final v = double.tryParse(latinDigits(_areaText.text.trim()).replaceAll(',', ''));
      if (v == null || v <= 0 || v > 50e6) return (area: null, problem: _areaText.text.isEmpty ? null : l.jAreaInvalid);
      return (area: v, problem: null);
    }
    if (_corners.length < 3) return (area: null, problem: l.jCornersNeeded);
    try {
      return (area: polygonAreaM2(_corners).value, problem: null);
    } on CalcInputError catch (e) {
      return (area: null, problem: e.message.contains('crosses') ? l.jBoundaryCrosses : l.jBoundaryTooBig);
    }
  }

  // ---- soil ---------------------------------------------------------------

  double? _num(TextEditingController c) => double.tryParse(latinDigits(c.text.trim()));

  /// Lab values outside physical ranges, or particles not summing to ~100.
  String? _labProblem(AppLocalizations l) {
    if (_soilLevel != SoilLevel.lab) return null;
    final s = _num(_lab['sand']!), si = _num(_lab['silt']!), c = _num(_lab['clay']!);
    for (final v in [s, si, c, _num(_lab['om']!)]) {
      if (v != null && (v < 0 || v > 100)) return l.jLabRange;
    }
    final ec = _num(_lab['ec']!), ph = _num(_lab['ph']!);
    if (ec != null && (ec < 0 || ec >= 200)) return l.jLabRange;
    if (ph != null && (ph < 0 || ph > 14)) return l.jLabRange;
    if (s != null && si != null && c != null && (s + si + c - 100).abs() > 2) return l.jLabSum;
    return null;
  }

  String? _waterProblem(AppLocalizations l) {
    if (_waterEc.text.trim().isEmpty) return null;
    final v = _num(_waterEc);
    return v == null || v < 0 || v >= 200 ? l.jLabRange : null;
  }

  SoilInfo _soil() => switch (_soilLevel) {
    SoilLevel.map => const SoilInfo(),
    SoilLevel.description => SoilInfo(
      level: _hand == null && _infiltration == null ? SoilLevel.map : SoilLevel.description,
      hand: _hand,
      gravel: _gravel,
      saltCrust: _saltCrust,
      infiltration: _infiltration,
    ),
    SoilLevel.lab => SoilInfo(
      level: SoilLevel.lab,
      sandPct: _num(_lab['sand']!),
      siltPct: _num(_lab['silt']!),
      clayPct: _num(_lab['clay']!),
      ecDsm: _num(_lab['ec']!),
      ph: _num(_lab['ph']!),
      organicMatterPct: _num(_lab['om']!),
      hand: _handFromLab(),
      texture: _labTexture() ?? _texture,
    ),
  };

  /// USDA class worked out by the engine when sand, silt and clay are all
  /// given and add up to about 100; null otherwise.
  UsdaTexture? _labTexture() {
    final s = _num(_lab['sand']!), si = _num(_lab['silt']!), c = _num(_lab['clay']!);
    if (s == null || si == null || c == null) return null;
    try {
      return usdaTexture(s, si, c);
    } on CalcInputError {
      return null;
    }
  }

  /// FAO three-class texture from lab particles, for the irrigation engine.
  HandTexture? _handFromLab() {
    final s = _num(_lab['sand']!), c = _num(_lab['clay']!);
    if (s == null || c == null) return null;
    if (c > 35) return HandTexture.clayey;
    if (c < 18 && s > 65) return HandTexture.sandy;
    return HandTexture.loamy;
  }

  FarmRecord _record(AppLocalizations l) {
    final a = _area(l).area!;
    return FarmRecord(
      id: '${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1 << 20)}',
      name: _name.text.trim().isEmpty ? l.jDefaultName : _name.text.trim(),
      location: _point!,
      boundary: _areaMode == _AreaMode.draw ? [..._corners] : const [],
      areaM2: a,
      cropId: _cropId,
      plantedOn: _plantedOn,
      irrigation: _irrigation!,
      soil: _soil(),
      waterSource: _waterSource,
      waterEc: _waterEc.text.trim().isEmpty ? null : _num(_waterEc),
      createdAt: DateTime.now(),
    );
  }

  bool _canGoOn(AppLocalizations l) => switch (_step) {
    0 => _point != null && _cell != null,
    1 => _area(l).area != null,
    2 => _cropId != null,
    3 => _irrigation != null,
    4 => _labProblem(l) == null && _waterProblem(l) == null,
    _ => !_saving,
  };

  Future<void> _save(AppLocalizations l) async {
    setState(() => _saving = true);
    final f = _record(l);
    final names = ref.read(placeNamesProvider).asData?.value ?? const <PlaceName>[];
    await ref
        .read(farmLocationProvider.notifier)
        .set(
          FarmLocation(
            lat: f.location.lat,
            lon: f.location.lon,
            placeId: nearestWilayat(names, f.location.lat, f.location.lon)?.id,
          ),
        );
    if (f.cropId != null) await ref.read(farmProvider.notifier).add(f.cropId!, f.plantedOn ?? ref.read(todayProvider));
    final synced = await ref.read(farmRecordsProvider.notifier).add(f);
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(synced ? l.jSavedSynced : l.jSavedLocal)));
    if (router == null) {
      await Navigator.of(context).maybePop();
    } else if (router.canPop()) {
      router.pop();
    } else {
      router.go('/farm');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    ref.watch(mapDataProvider);
    ref.watch(accountProvider); // known before saving, for the sync
    final titles = [l.jLocTitle, l.jAreaTitle, l.jCropTitle, l.jIrrTitle, l.jSoilTitle, l.jDoneTitle];
    final last = _step == _steps - 1;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.jTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: (_step + 1) / _steps, minHeight: 4),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.jStep('${_step + 1}', '$_steps'),
                    style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.secondary),
                  ),
                  Text(titles[_step], key: ValueKey('j-title-$_step'), style: theme.textTheme.headlineSmall),
                ],
              ),
            ),
            Expanded(
              child: switch (_step) {
                0 => _placeStep(l, theme),
                1 => _areaStep(l, theme),
                2 => _cropStep(l, theme),
                3 => _irrigationStep(l, theme),
                4 => _soilStep(l, theme),
                _ => _doneStep(l, theme),
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        key: const ValueKey('j-back'),
                        onPressed: _saving ? null : () => setState(() => _step--),
                        child: Text(l.jBack),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      key: const ValueKey('j-next'),
                      onPressed: !_canGoOn(l)
                          ? null
                          : last
                          ? () => _save(l)
                          : () => setState(() {
                              _step++;
                              if (_step == 1 && _point != null) {
                                _camera = _point!;
                                _zoom = 17;
                              }
                            }),
                      child: Text(last ? l.jSave : l.jNext),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _map({required ValueChanged<LatLon> onTap}) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: KeyedSubtree(
      key: const ValueKey('j-map'),
      child: ref.watch(farmMapBuilderProvider)(
        center: _camera,
        zoom: _zoom,
        point: _point,
        corners: _step == 1 && _areaMode == _AreaMode.draw ? List.unmodifiable(_corners) : const [],
        onTap: onTap,
      ),
    ),
  );

  Widget _note(ThemeData theme, String text, {bool error = false}) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      text,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: error ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );

  // ---- step 1: place -----------------------------------------------------

  Widget _placeStep(AppLocalizations l, ThemeData theme) {
    final names = ref.watch(placeNamesProvider).asData?.value ?? const <PlaceName>[];
    final lang = Localizations.localeOf(context).languageCode;
    final p = _point;
    final near = p == null ? null : nearestWilayat(names, p.lat, p.lon);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.jLocHint, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 10),
          Expanded(
            child: _map(
              onTap: (ll) => setState(() {
                _point = ll;
                _locError = null;
              }),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const ValueKey('j-locate'),
            onPressed: _locating
                ? null
                : () async {
                    setState(() => _locating = true);
                    final at = await ref.read(locateProvider)();
                    if (!mounted) return;
                    setState(() {
                      _locating = false;
                      if (at == null) {
                        _locError = l.jLocFailed;
                      } else {
                        _point = at;
                        _camera = at;
                        _zoom = 16;
                        _locError = null;
                      }
                    });
                  },
            icon: _locating
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location_rounded),
            label: Text(l.jMyLocation),
          ),
          if (_locError != null) _note(theme, _locError!, error: true),
          if (p != null && _cell == null) _note(theme, l.jOutsideOman, error: true),
          if (p != null && _cell != null && near != null)
            _note(theme, l.jPlaceNear(lang == 'ar' ? near.nameAr : near.nameEn)),
        ],
      ),
    );
  }

  // ---- step 2: plot --------------------------------------------------------

  Widget _areaStep(AppLocalizations l, ThemeData theme) {
    final a = _area(l);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<_AreaMode>(
            segments: [
              ButtonSegment(value: _AreaMode.draw, label: Text(l.jDraw), icon: const Icon(Icons.polyline_outlined)),
              ButtonSegment(value: _AreaMode.type, label: Text(l.jType), icon: const Icon(Icons.keyboard_outlined)),
            ],
            selected: {_areaMode},
            onSelectionChanged: (s) => setState(() => _areaMode = s.first),
          ),
          const SizedBox(height: 10),
          if (_areaMode == _AreaMode.draw) ...[
            Text(l.jDrawHint, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            Expanded(child: _map(onTap: (ll) => setState(() => _corners.add(ll)))),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _corners.isEmpty ? null : () => setState(_corners.removeLast),
                    icon: const Icon(Icons.undo_rounded),
                    label: Text(l.jUndo),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _corners.isEmpty ? null : () => setState(_corners.clear),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(l.jClear),
                  ),
                ),
              ],
            ),
          ] else ...[
            TextField(
              key: const ValueKey('j-area'),
              controller: _areaText,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,]'))],
              decoration: InputDecoration(labelText: l.jAreaM2, suffixText: l.unitM2),
              onChanged: (_) => setState(() {}),
            ),
            const Spacer(),
          ],
          if (a.area != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l.jAreaIs(areaLabel(l, a.area!)),
                key: const ValueKey('j-area-result'),
                style: theme.textTheme.titleMedium,
              ),
            )
          else if (a.problem != null)
            _note(theme, a.problem!, error: _corners.length >= 3 || _areaMode == _AreaMode.type),
        ],
      ),
    );
  }

  // ---- step 3: crop -------------------------------------------------------

  Widget _cropStep(AppLocalizations l, ThemeData theme) {
    final crops = ref.watch(knowledgeProvider).asData?.value.crops ?? const <Crop>[];
    final locale = Localizations.localeOf(context);
    final lang = locale.languageCode;
    final cell = _cell;
    final month = _plantedOn.month;
    final ranked =
        <(Crop, Suitability)>[
          if (cell != null)
            for (final c in crops)
              // Crops that need winter chill are left out: chill hours are not
              // on the map yet, so their suitability here cannot be confirmed.
              if (c.requirements != null && (c.requirements!.chillHoursMin ?? 0) <= 0)
                if (suitabilityOf(c.requirements!, cell, plantMonth: month) case final s? when s.isGood) (c, s),
        ]..sort((a, b) {
          // Best class first; among equals, crops whose water needs are known
          // (so the journey ends with a schedule), then reviewed data.
          final k = a.$2.klass.index.compareTo(b.$2.klass.index);
          if (k != 0) return k;
          final w = (_hasKc(b.$1) ? 1 : 0) - (_hasKc(a.$1) ? 1 : 0);
          if (w != 0) return w;
          return (b.$1.meta.status == KnowledgeStatus.published ? 1 : 0) -
              (a.$1.meta.status == KnowledgeStatus.published ? 1 : 0);
        });
    final q = _search.text.trim();
    final all = [
      for (final c in crops)
        if (q.isEmpty || c.nameAr.contains(q) || c.nameEn.toLowerCase().contains(q.toLowerCase())) c,
    ];
    Widget tile(Crop c, {Suitability? s}) => ListTile(
      key: ValueKey('j-crop-${c.id}${s == null ? '' : '-s'}'),
      selected: _cropId == c.id,
      onTap: () => setState(() => _cropId = c.id),
      leading: CropArt(cropArtAsset(c), size: 30),
      trailing: _cropId == c.id ? const Icon(Icons.check_circle_rounded) : null,
      title: Text(c.localizedName(locale)),
      subtitle: s == null ? null : Text(classLabel(l, s.klass)),
    );
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      children: [
        ListTile(
          leading: const Icon(Icons.event_outlined),
          title: Text(l.jPlantedOn(latinDigits(DateFormat.yMMMd(lang).format(_plantedOn)))),
          trailing: TextButton(
            onPressed: () async {
              final today = ref.read(todayProvider);
              final d = await showDatePicker(
                context: context,
                initialDate: _plantedOn,
                firstDate: today.subtract(const Duration(days: 3650)),
                lastDate: today.add(const Duration(days: 365)),
              );
              if (d != null) setState(() => _plantedOn = d);
            },
            child: Text(l.jChangeDate),
          ),
        ),
        ExpansionTile(
          key: const ValueKey('j-suggest'),
          initiallyExpanded: true,
          leading: const Icon(Icons.auto_awesome_outlined),
          title: Text(l.jSuggest, style: theme.textTheme.titleMedium),
          subtitle: Text(l.jSuggestNote),
          children: [
            if (ranked.isEmpty) ListTile(title: Text(l.jNoSuggest)),
            for (final (c, s) in ranked.take(8)) tile(c, s: s),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: TextField(
            key: const ValueKey('j-search'),
            controller: _search,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: l.jSearchCrop),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Text(l.jAllCrops, style: theme.textTheme.titleSmall),
        ),
        for (final c in all.take(60)) tile(c),
      ],
    );
  }

  bool _hasKc(Crop c) => c.stages.isNotEmpty || c.kcMonthly.isNotEmpty;

  // ---- step 4: irrigation -------------------------------------------------

  Widget _irrigationStep(AppLocalizations l, ThemeData theme) {
    String name(IrrigationMethod m) => switch (m) {
      IrrigationMethod.drip => l.irrDrip,
      IrrigationMethod.bubbler => l.irrBubbler,
      IrrigationMethod.sprinkler => l.irrSprinkler,
      IrrigationMethod.flood => l.irrFlood,
      IrrigationMethod.falaj => l.irrFalaj,
    };
    IconData icon(IrrigationMethod m) => switch (m) {
      IrrigationMethod.drip => Icons.water_drop_outlined,
      IrrigationMethod.bubbler => Icons.bubble_chart_outlined,
      IrrigationMethod.sprinkler => Icons.shower_outlined,
      IrrigationMethod.flood => Icons.waves_outlined,
      IrrigationMethod.falaj => Icons.water_outlined,
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final m in IrrigationMethod.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Choice(
              key: ValueKey('j-irr-${m.name}'),
              selected: _irrigation == m,
              icon: icon(m),
              label: name(m),
              onTap: () => setState(() => _irrigation = m),
            ),
          ),
      ],
    );
  }

  // ---- step 5: soil and water ---------------------------------------------

  Widget _soilStep(AppLocalizations l, ThemeData theme) {
    Widget field(String key, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        key: ValueKey('j-lab-$key'),
        controller: _lab[key],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      ),
    );
    final labProblem = _labProblem(l), waterProblem = _waterProblem(l);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l.jSoilOptional, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 10),
        SegmentedButton<SoilLevel>(
          segments: [
            ButtonSegment(value: SoilLevel.map, label: Text(l.jSoilDontKnow)),
            ButtonSegment(value: SoilLevel.description, label: Text(l.jSoilSimple)),
            ButtonSegment(value: SoilLevel.lab, label: Text(l.jSoilLab)),
          ],
          selected: {_soilLevel},
          onSelectionChanged: (s) => setState(() => _soilLevel = s.first),
        ),
        const SizedBox(height: 12),
        ...switch (_soilLevel) {
          SoilLevel.map => [Text(l.jSoilDontKnowNote, style: theme.textTheme.bodyMedium)],
          SoilLevel.description => [
            Text(l.jHandTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final (h, label, grain) in [
              (HandTexture.sandy, l.jHandSandy, 0),
              (HandTexture.loamy, l.jHandLoamy, 1),
              (HandTexture.clayey, l.jHandClayey, 2),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _Choice(
                  key: ValueKey('j-hand-${h.name}'),
                  selected: _hand == h,
                  art: _SoilArt(grain: grain),
                  label: label,
                  onTap: () => setState(() => _hand = h),
                ),
              ),
            CheckboxListTile(value: _gravel, onChanged: (v) => setState(() => _gravel = v!), title: Text(l.jGravel)),
            CheckboxListTile(
              value: _saltCrust,
              onChanged: (v) => setState(() => _saltCrust = v!),
              title: Text(l.jSaltCrust),
            ),
            const SizedBox(height: 6),
            Text(l.jInfilTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, label) in [
                  (Infiltration.fast, l.jInfilFast),
                  (Infiltration.medium, l.jInfilMedium),
                  (Infiltration.slow, l.jInfilSlow),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _infiltration == i,
                    onSelected: (_) => setState(() => _infiltration = i),
                  ),
              ],
            ),
          ],
          SoilLevel.lab => [
            field('sand', l.jLabSand),
            field('silt', l.jLabSilt),
            field('clay', l.jLabClay),
            _textureField(l, theme),
            field('ec', l.jLabEc),
            field('ph', l.jLabPh),
            field('om', l.jLabOm),
            if (labProblem != null) _note(theme, labProblem, error: true),
          ],
        },
        const Divider(height: 32),
        Text(l.jWaterTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (s, label) in [
              (WaterSource.well, l.srcWell),
              (WaterSource.falaj, l.srcFalaj),
              (WaterSource.municipal, l.srcMunicipal),
              (WaterSource.desalinated, l.srcDesalinated),
              (WaterSource.other, l.srcOther),
            ])
              ChoiceChip(
                label: Text(label),
                selected: _waterSource == s,
                onSelected: (on) => setState(() => _waterSource = on ? s : null),
              ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          key: const ValueKey('j-water-ec'),
          controller: _waterEc,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: l.jWaterEc, helperText: l.jWaterEcNote, helperMaxLines: 3),
          onChanged: (_) => setState(() {}),
        ),
        if (waterProblem != null) _note(theme, waterProblem, error: true),
      ],
    );
  }

  String _texName(AppLocalizations l, UsdaTexture t) => switch (t) {
    UsdaTexture.sand => l.tex_sand,
    UsdaTexture.loamySand => l.tex_loamySand,
    UsdaTexture.sandyLoam => l.tex_sandyLoam,
    UsdaTexture.loam => l.tex_loam,
    UsdaTexture.siltLoam => l.tex_siltLoam,
    UsdaTexture.silt => l.tex_silt,
    UsdaTexture.sandyClayLoam => l.tex_sandyClayLoam,
    UsdaTexture.clayLoam => l.tex_clayLoam,
    UsdaTexture.siltyClayLoam => l.tex_siltyClayLoam,
    UsdaTexture.sandyClay => l.tex_sandyClay,
    UsdaTexture.siltyClay => l.tex_siltyClay,
    UsdaTexture.clay => l.tex_clay,
  };

  /// Soil texture (owner request, 12 Dec 2026): worked out from the particle
  /// sizes when they are given, otherwise picked from the lab report.
  Widget _textureField(AppLocalizations l, ThemeData theme) {
    final computed = _labTexture();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: computed != null
          ? InputDecorator(
              key: const ValueKey('j-texture-computed'),
              decoration: InputDecoration(labelText: l.jTexture, helperText: l.jTextureFromLab),
              child: Text(_texName(l, computed), style: theme.textTheme.titleMedium),
            )
          : DropdownButtonFormField<UsdaTexture>(
              key: const ValueKey('j-texture'),
              initialValue: _texture,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.jTexture, helperText: l.jTextureHelp, helperMaxLines: 2),
              items: [for (final t in UsdaTexture.values) DropdownMenuItem(value: t, child: Text(_texName(l, t)))],
              onChanged: (t) => setState(() => _texture = t),
            ),
    );
  }

  // ---- step 6: result -------------------------------------------------------

  Widget _doneStep(AppLocalizations l, ThemeData theme) {
    final crops = ref.watch(knowledgeProvider).asData?.value.crops ?? const <Crop>[];
    final crop = crops.where((c) => c.id == _cropId).firstOrNull;
    final cell = _cell;
    final weather = ref.watch(pointWeatherProvider((_point!.lat, _point!.lon))).asData?.value;
    final today = ref.read(todayProvider);
    final farm = _record(l);
    final first = crop == null || cell == null
        ? null
        : firstIrrigation(farm: farm, crop: crop, cell: cell, today: today, weather: weather);
    final fmt = NumberFormat.decimalPattern('en');
    String conf(Confidence c) => switch (c) {
      Confidence.estimate => l.confEstimate,
      Confidence.medium => l.confMedium,
      Confidence.precise => l.confPrecise,
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          key: const ValueKey('j-name'),
          controller: _name,
          decoration: InputDecoration(labelText: l.jName, hintText: l.jDefaultName),
          maxLength: 80,
        ),
        const SizedBox(height: 8),
        Material(
          key: const ValueKey('j-result'),
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: first == null
                ? Text(l.jNoKc, style: theme.textTheme.bodyLarge)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.jTodayWater, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(
                        l.jLitres(fmt.format(first.litresPerDay.round())),
                        key: const ValueKey('j-litres'),
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        first.result.intervalDays <= 1
                            ? l.jEveryDay
                            : l.jEveryDays(
                                '${first.result.intervalDays}',
                                fmt.format(first.litresPerIrrigation.round()),
                              ),
                        style: theme.textTheme.bodyLarge,
                      ),
                      if (first.result.splitInTwo) _note(theme, l.jSplit),
                      const SizedBox(height: 6),
                      Text(l.jConfidence(conf(first.result.confidence)), style: theme.textTheme.labelLarge),
                      _note(theme, weather?.on(today) != null ? l.jForecastNote : l.jEstimateNote),
                      ExpansionTile(
                        key: const ValueKey('j-how'),
                        tilePadding: EdgeInsets.zero,
                        title: Text(l.jHow),
                        children: [
                          for (final s in first.result.steps)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(s.formula, textDirection: TextDirection.ltr, style: theme.textTheme.bodyMedium),
                                  Text(
                                    '= ${fmtNum(s.value)} ${s.unit} · ${s.source}',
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
    );
  }
}

/// A large tappable answer (≥ 56 px) with an icon or a small drawing.
class _Choice extends StatelessWidget {
  const _Choice({super.key, required this.selected, required this.label, required this.onTap, this.icon, this.art});
  final bool selected;
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? art;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: selected ? cs.primaryContainer : cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                art ?? Icon(icon, color: cs.primary, size: 28),
                const SizedBox(width: 14),
                Expanded(child: Text(label, style: theme.textTheme.titleMedium)),
                if (selected) Icon(Icons.check_circle_rounded, color: cs.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small original drawing of soil in the hand: coarse dots for sand, fine
/// for loam, a smooth ribbon for clay.
class _SoilArt extends StatelessWidget {
  const _SoilArt({required this.grain});
  final int grain;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(40, 40), painter: _SoilPainter(grain, Theme.of(context).colorScheme));
}

class _SoilPainter extends CustomPainter {
  _SoilPainter(this.grain, this.cs);
  final int grain;
  final ColorScheme cs;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFD9C29A);
    canvas.drawCircle(size.center(Offset.zero), size.width / 2, bg);
    final dot = Paint()..color = const Color(0xFF845B29);
    if (grain == 2) {
      final path = Path()
        ..moveTo(6, size.height * 0.6)
        ..quadraticBezierTo(size.width / 2, size.height * 0.25, size.width - 6, size.height * 0.55);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF6B4423)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
      return;
    }
    final r = grain == 0 ? 3.2 : 1.6;
    final step = grain == 0 ? 8.0 : 5.0;
    for (var y = 6.0; y < size.height - 4; y += step) {
      for (var x = (y ~/ step).isOdd ? 6.0 + step / 2 : 6.0; x < size.width - 4; x += step) {
        if ((Offset(x, y) - size.center(Offset.zero)).distance < size.width / 2 - 4) {
          canvas.drawCircle(Offset(x, y), r, dot);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SoilPainter old) => old.grain != grain;
}

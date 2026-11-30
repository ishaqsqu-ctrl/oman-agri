import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:calc_engine/calc_engine.dart' show SuitClass, SuitFactor, SuitabilityResult;
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/core/motion.dart';
import 'package:oman_agri/core/terrace_header.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/crop_art.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/farm_location.dart';
import 'package:oman_agri/features/map/crop_suitability.dart';
import 'package:oman_agri/features/map/land_class.dart';
import 'package:oman_agri/features/map/map_data.dart';
export 'package:oman_agri/features/map/map_data.dart';
import 'package:oman_agri/features/map/map_labels.dart';
import 'package:oman_agri/features/map/site_assessment.dart';
import 'package:oman_agri/features/map/soil.dart';
import 'package:oman_agri/features/map/suitability.dart';
import 'package:oman_agri/features/map/terrain3d.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

Color suitColor(int score, {required bool dark}) {
  if (score >= 80) return dark ? const Color(0xFF6FCF8F) : const Color(0xFF1E7B45);
  if (score >= 50) return dark ? const Color(0xFF9BD8A9) : const Color(0xFF6DB37E);
  if (score > 0) return dark ? const Color(0xFFE0C27A) : const Color(0xFFE6C36A);
  return dark ? const Color(0xFF39433D) : const Color(0xFFE2E5E0);
}

enum MapLayer { suitability, terrain, land, texture, ph, salinity }

Color textureColor(String? t, {required bool dark}) => switch (t) {
      'sand' => const Color(0xFFE9D29A),
      'loam' => const Color(0xFFB88A5A),
      'clay' => const Color(0xFF7B4F2E),
      _ => dark ? const Color(0xFF39433D) : const Color(0xFFE2E5E0),
    };

Color phColor(double? ph, {required bool dark}) {
  if (ph == null) return dark ? const Color(0xFF39433D) : const Color(0xFFE2E5E0);
  if (ph <= 7.0) return const Color(0xFF6FA8DC);
  if (ph <= 7.5) return const Color(0xFF93C47D);
  if (ph <= 8.0) return const Color(0xFFE6C36A);
  return const Color(0xFFD9893D);
}

/// FAO salinity classes, light to dark.
Color salinityColor(double? ec, {required bool dark}) => switch (salinityClass(ec)) {
      0 => const Color(0xFFCFE8C9),
      1 => const Color(0xFFF2DC8B),
      2 => const Color(0xFFE9A55B),
      3 => const Color(0xFFC9583F),
      4 => const Color(0xFF7E2B3A),
      _ => dark ? const Color(0xFF39433D) : const Color(0xFFE2E5E0),
    };

/// Atlas 1990 land classes: greens as printed, so the map reads like the atlas.
Color landColor(LandClass c, {required bool dark}) => switch (c) {
      LandClass.s1 => dark ? const Color(0xFF3E9A57) : const Color(0xFF2F7D3F),
      LandClass.s2 => dark ? const Color(0xFF8FCB8F) : const Color(0xFF9ACD8A),
      LandClass.n => dark ? const Color(0xFF8A7F55) : const Color(0xFFEAD9A0),
      LandClass.noSheet => dark ? const Color(0xFF3B423E) : const Color(0xFFD9DBD6),
    };

/// Colour of one cell on [layer]; shared by the flat map's land layer and the 3D model.
Color layerColor(MapLayer layer, EnvCell c,
    {required CropRequirements? req,
    required int month,
    required LandRaster? land,
    required MapData data,
    required bool dark}) {
  switch (layer) {
    case MapLayer.suitability:
      return suitColor(req == null ? 0 : (suitabilityOf(req, c, plantMonth: month)?.score ?? 0), dark: dark);
    case MapLayer.terrain:
      return terrainColor(c.elev, dark: dark);
    case MapLayer.texture:
      return textureColor(textureClass(c.sand, c.clay), dark: dark);
    case MapLayer.ph:
      return phColor(c.ph, dark: dark);
    case MapLayer.salinity:
      return salinityColor(c.ec, dark: dark);
    case MapLayer.land:
      final v = land?.at(data.lonOf(c), data.latOf(c));
      return v == null ? terrainColor(c.elev, dark: dark) : landColor(v, dark: dark);
  }
}

String suitLabel(AppLocalizations l, int score) => score >= 80
    ? l.suitHigh
    : score >= 50
        ? l.suitMedium
        : score > 0
            ? l.suitLow
            : l.suitNone;

String _monthName(int m, String lang) => latinDigits(DateFormat.MMMM(lang).format(DateTime(2026, m)));

String limitText(AppLocalizations l, Suitability s, String lang) => switch (s.limit) {
      Limit.none => l.limitNone,
      Limit.cold => l.limitCold(_monthName(s.month!, lang), fmtNum(s.value)),
      Limit.heat => l.limitHeat(_monthName(s.month!, lang), fmtNum(s.value)),
      Limit.altitude => l.limitAltitude(fmtNum(s.value)),
    };

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  String _cropId = 'tomato';
  late int _month = ref.read(todayProvider).month;
  EnvCell? _picked;
  LandClass? _pickedLand;
  MapLayer _layer = MapLayer.suitability;
  bool _threeD = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final lang = locale.languageCode;
    final crops = ref.watch(knowledgeProvider).asData?.value.crops ?? const <Crop>[];
    final crop = crops.where((c) => c.id == _cropId).firstOrNull ?? crops.firstOrNull;
    final data = ref.watch(mapDataProvider);
    final req = crop?.requirements;
    final usable = req != null && req.tMin != null && req.tOptLow != null && req.tOptHigh != null && req.tMax != null;
    final picked = _picked;
    final land = ref.watch(landRasterProvider).asData?.value;
    final pickedSuit = (picked != null && usable) ? suitabilityOf(req, picked, plantMonth: _month) : null;

    final share = (usable && data.hasValue) ? _shareFor(crop!.id, req, data.value!) : null;
    final mapDir = Directionality.of(context);

    return TabPage(header: TerraceHeader(title: l10n.mapTitle, subtitle: l10n.mapSubtitle, seed: 1), children: [
      // What and when: one card.
      Container(
        decoration: sectionDecoration(context),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (crop != null)
            Material(
              color: Colors.transparent,
              child: InkWell(
                key: const ValueKey('map-crop'),
                onTap: () async {
                  final id = await showModalBottomSheet<String>(
                    context: context,
                    useRootNavigator: true,
                    showDragHandle: true,
                    isScrollControlled: true,
                    builder: (c) => SizedBox(
                      height: MediaQuery.sizeOf(c).height * 0.7,
                      child: ListView(children: [
                        for (final x in crops)
                          ListTile(
                            leading: CropArt(cropArtAsset(x), size: 28),
                            title: Text(x.localizedName(locale)),
                            selected: x.id == crop.id,
                            onTap: () => Navigator.pop(c, x.id),
                          ),
                      ]),
                    ),
                  );
                  if (id != null) setState(() => _cropId = id);
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Row(children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                          color: cropTint(crop, dark: theme.brightness == Brightness.dark).soft, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: CropArt(cropArtAsset(crop), size: 30),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(crop.localizedName(locale), style: theme.textTheme.titleMedium),
                        Text(l10n.mapPickCrop,
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
                      ]),
                    ),
                    Text(l10n.mapChangeCrop,
                        style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.secondary)),
                    Icon(Icons.expand_more_rounded, color: theme.colorScheme.secondary),
                  ]),
                ),
              ),
            ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l10n.mapPlantIn, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.outline)),
              const SizedBox(height: 8),
              // All twelve months at once, so the chosen one is always in view.
              GridView.count(
                crossAxisCount: 6,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.45 / MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6),
                children: [
                  for (var m = 1; m <= 12; m++)
                    _MonthCell(
                      key: ValueKey('map-month-$m'),
                      label: _monthName(m, lang),
                      selected: m == _month,
                      onTap: () => setState(() => _month = m),
                    ),
                ],
              ),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      // Layers scroll sideways so every name stays whole on a narrow phone.
      SingleChildScrollView(
        key: const ValueKey('map-layer'),
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (l, label, icon) in [
            (MapLayer.suitability, l10n.mapLayerSuit, Icons.eco_outlined),
            (MapLayer.terrain, l10n.mapLayerTerrain, Icons.landscape_outlined),
            (MapLayer.land, l10n.mapLayerLand, Icons.grass_outlined),
            (MapLayer.texture, l10n.mapLayerTexture, Icons.grain_rounded),
            (MapLayer.ph, l10n.mapLayerPh, Icons.science_outlined),
            (MapLayer.salinity, l10n.mapLayerSalinity, Icons.opacity_rounded),
          ])
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                avatar: Icon(icon,
                    size: 18, color: _layer == l ? theme.colorScheme.onPrimary : theme.colorScheme.primary),
                label: Text(label,
                    style: _layer == l ? TextStyle(color: theme.colorScheme.onPrimary) : null),
                selected: _layer == l,
                showCheckmark: false,
                onSelected: (_) => setState(() => _layer = l),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      SegmentedButton<bool>(
        key: const ValueKey('map-view'),
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: false, icon: const Icon(Icons.map_outlined), label: Text(l10n.map2d)),
          ButtonSegment(value: true, icon: const Icon(Icons.view_in_ar_rounded), label: Text(l10n.map3d)),
        ],
        selected: {_threeD},
        onSelectionChanged: (v) => setState(() => _threeD = v.first),
      ),
      const SizedBox(height: 12),
      if (_layer == MapLayer.suitability && share != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Row(children: [
            Icon(Icons.insights_rounded, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.mapSuitShare('\u2066${(share * 100).round()}%\u2069', _monthName(_month, lang)),
                style: theme.textTheme.titleSmall,
              ),
            ),
          ]),
        ),
      if (!usable && _layer == MapLayer.suitability)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(l10n.mapNoRequirements, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
        )
      else
        data.when(
          loading: () => Padding(
            padding: const EdgeInsets.all(32),
            child: Column(children: [const CircularProgressIndicator(), const SizedBox(height: 8), Text(l10n.mapLoading)]),
          ),
          error: (_, _) => Text(l10n.loadError),
          data: (d) => _threeD
              ? Terrain3DView(
                  data: d,
                  colorKey: (_layer, _month, usable ? req : null, land != null),
                  colorOf: (c) => layerColor(_layer, c,
                      req: usable ? req : null, month: _month, land: land, data: d,
                      dark: theme.brightness == Brightness.dark),
                  picked: picked,
                  farm: ref.watch(farmCellProvider),
                  names: ref.watch(placeNamesProvider).asData?.value ?? const [],
                  resetLabel: l10n.map3dReset,
                  hint: picked == null
                      ? Directionality(
                          textDirection: mapDir,
                          child: _Pill(icon: Icons.threed_rotation_rounded, text: l10n.map3dHint),
                        )
                      : null,
                  onPick: (c, lon, lat) => _onPick(c, lon, lat, land),
                )
              : _MapCanvas(
            data: d,
            layer: _layer,
            req: usable ? req : null,
            month: _month,
            land: land,
            picked: picked,
            names: ref.watch(placeNamesProvider).asData?.value ?? const [],
            farm: ref.watch(farmCellProvider),
            // Overlays read in the app's direction; the map itself stays north-up.
            hint: picked == null
                ? Directionality(
                    textDirection: mapDir,
                    child: _Pill(icon: Icons.touch_app_outlined, text: l10n.mapTapHintShort),
                  )
                : null,
            onPick: (c, lon, lat) => _onPick(c, lon, lat, land),
          ),
        ),
      const SizedBox(height: 10),
      if (usable || _layer != MapLayer.suitability) _Legend(layer: _layer),
      const SizedBox(height: 8),
      Text(l10n.mapZoomHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.secondary)),
      const SizedBox(height: 4),
      Text(l10n.mapModelNote, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
      const SizedBox(height: 12),
      if (picked != null)
        KeyedSubtree(
          key: _cardKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _PlaceCard(
            cell: picked,
            suit: pickedSuit,
            crop: crop,
            year: crop == null ? null : assessCrop(crop, picked),
            req: req,
            month: _month,
            lang: lang,
            assessment: assessSite(
              cell: picked,
              land: _pickedLand,
              relief: data.asData?.value.relief(picked),
              crops: crops,
              month: _month,
            ),
            cropNames: {for (final c in crops) c.id: c.localizedName(locale)},
          ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey('map-set-farm'),
              onPressed: () async {
                final d = data.asData?.value;
                if (d == null) return;
                final names = ref.read(placeNamesProvider).asData?.value ?? const <PlaceName>[];
                final lat = d.latOf(picked), lon = d.lonOf(picked);
                await ref.read(farmLocationProvider.notifier).set(
                    FarmLocation(lat: lat, lon: lon, placeId: nearestWilayat(names, lat, lon)?.id));
                if (context.mounted) {
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l10n.mapFarmSaved)));
                }
              },
              icon: const Icon(Icons.home_work_outlined),
              label: Text(l10n.mapSetFarm),
            ),
          ]),
        ),
      const SizedBox(height: 12),
      Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: Material(type: MaterialType.transparency, child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 4),
          childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          leading: Icon(Icons.menu_book_outlined, color: theme.colorScheme.outline),
          title: Text(l10n.mapAboutData, style: theme.textTheme.titleSmall),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.soilNote, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
            const SizedBox(height: 6),
            Text(l10n.mapSources, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
          ],
        )),
      ),
    ]);
  }

  void _onPick(EnvCell? c, double lon, double lat, LandRaster? land) {
    setState(() {
      _picked = c;
      _pickedLand = land?.at(lon, lat);
    });
    // Bring the answer into view without moving the map away.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _cardKey.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(ctx,
            duration: Motion.reduced(ctx) ? Duration.zero : const Duration(milliseconds: 420),
            curve: Motion.easeOut,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      }
    });
  }

  final _cardKey = GlobalKey();
  final _shareCache = <String, double>{};

  /// Share of land cells scoring >= 80 for this crop and month (memoised).
  double _shareFor(String cropId, CropRequirements req, MapData d) => _shareCache.putIfAbsent('$cropId/$_month', () {
        var good = 0;
        for (final c in d.cells) {
          if ((suitabilityOf(req, c, plantMonth: _month)?.score ?? 0) >= 80) good++;
        }
        return d.cells.isEmpty ? 0 : good / d.cells.length;
      });
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Material(
      color: selected ? s.primary : s.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: selected ? s.onPrimary : s.onSurface)),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small frosted label over the map.
class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: theme.colorScheme.secondary),
        const SizedBox(width: 6),
        Text(text, style: theme.textTheme.labelMedium),
      ]),
    );
  }
}

class _MapCanvas extends StatefulWidget {
  const _MapCanvas(
      {required this.data,
      required this.land,
      required this.layer,
      required this.req,
      required this.month,
      required this.picked,
      required this.onPick,
      this.hint,
      this.farm,
      this.names = const []});
  final EnvCell? farm;
  final Widget? hint;
  final List<PlaceName> names;
  final MapData data;
  final LandRaster? land;
  final MapLayer layer;
  final CropRequirements? req;
  final int month;
  final EnvCell? picked;
  final void Function(EnvCell? cell, double lon, double lat) onPick;

  @override
  State<_MapCanvas> createState() => _MapCanvasState();
}

class _MapCanvasState extends State<_MapCanvas> {
  final _cache = _RenderCache();
  final _tc = TransformationController();
  final _zoom = ValueNotifier<double>(1);

  @override
  void initState() {
    super.initState();
    _tc.addListener(() => _zoom.value = zoomOf(_tc.value));
  }

  @override
  void dispose() {
    _tc.dispose();
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final data = w.data;
    // Geography never mirrors: keep north up and east on the right in Arabic too.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1B2A30) : const Color(0xFFE3EEF2),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: AspectRatio(
          aspectRatio: data.cols / data.rows,
          child: LayoutBuilder(builder: (context, box) {
            final cw = box.maxWidth / data.cols, ch = box.maxHeight / data.rows;
            final map = InteractiveViewer(
              transformationController: _tc,
              maxScale: 10,
              child: GestureDetector(
                onTapUp: (e) {
                  final at = e.localPosition;
                  final lon = data.originLon + at.dx / cw * data.cellDeg;
                  final lat = data.originLat - at.dy / ch * data.cellDeg;
                  w.onPick(data.nearestLand((at.dx / cw).floor(), (at.dy / ch).floor()), lon, lat);
                },
                child: Stack(children: [
                  RepaintBoundary(
                  child: CustomPaint(
                    key: const ValueKey('map-canvas'),
                    size: Size(box.maxWidth, box.maxHeight),
                    painter: _MapPainter(
                      data: data,
                      land: w.land,
                      layer: w.layer,
                      req: w.req,
                      month: w.month,
                      picked: w.picked,
                      farm: w.farm,
                      water: DataColors.of(context).water,
                      dark: dark,
                      cache: _cache,
                      outlineColor: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                      pickColor: theme.colorScheme.onSurface,
                    ),
                  ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: LabelPainter(
                          names: w.names,
                          originLon: data.originLon,
                          originLat: data.originLat,
                          cellDeg: data.cellDeg,
                          cols: data.cols,
                          rows: data.rows,
                          zoom: _zoom,
                          arabic: Localizations.localeOf(context).languageCode == 'ar',
                          dark: dark,
                          showLandforms: w.layer == MapLayer.terrain,
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            );
            // The south-east is the Arabian Sea: room for the hint.
            return Stack(children: [
              Positioned.fill(child: map),
              if (w.hint != null) Positioned(right: 10, bottom: 10, child: IgnorePointer(child: w.hint!)),
            ]);
          }),
        ),
      ),
    );
  }
}

/// Built geometry for one layer at one size; rebuilt only when either changes.
class _RenderCache {
  Object? key;
  ui.Vertices? mesh, shade;
  Map<int, Path>? landPaths;
  Path? outline;
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.data,
    required this.land,
    required this.layer,
    required this.req,
    required this.month,
    required this.picked,
    required this.dark,
    required this.cache,
    this.farm,
    this.water = Colors.teal,
    required this.outlineColor,
    required this.pickColor,
  });
  final MapData data;
  final LandRaster? land;
  final MapLayer layer;
  final CropRequirements? req;
  final int month;
  final EnvCell? picked, farm;
  final Color water;
  final bool dark;
  final _RenderCache cache;
  final Color outlineColor, pickColor;

  Color? _cellColor(EnvCell c) => switch (layer) {
        MapLayer.suitability =>
          suitColor(req == null ? 0 : (suitabilityOf(req!, c, plantMonth: month)?.score ?? 0), dark: dark),
        MapLayer.land => null,
        MapLayer.terrain => terrainColor(c.elev, dark: dark),
        MapLayer.texture => textureColor(textureClass(c.sand, c.clay), dark: dark),
        MapLayer.ph => phColor(c.ph, dark: dark),
        MapLayer.salinity => salinityColor(c.ec, dark: dark),
      };

  /// A grid of values with land cells filled in and two rings of
  /// neighbours copied outwards, so the coastline clip never shows a gap.
  List<T?> _grid<T>(T? Function(EnvCell c) f) {
    final g = List<T?>.filled(data.cols * data.rows, null);
    for (final c in data.cells) {
      g[c.row * data.cols + c.col] = f(c);
    }
    for (var pass = 0; pass < 2; pass++) {
      final src = List<T?>.of(g);
      for (var r = 0; r < data.rows; r++) {
        for (var c = 0; c < data.cols; c++) {
          if (src[r * data.cols + c] != null) continue;
          for (final (dr, dc) in const [(0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)]) {
            final rr = r + dr, cc = c + dc;
            if (rr < 0 || cc < 0 || rr >= data.rows || cc >= data.cols) continue;
            final v = src[rr * data.cols + cc];
            if (v != null) {
              g[r * data.cols + c] = v;
              break;
            }
          }
        }
      }
    }
    return g;
  }

  /// Triangles between cell centres, coloured per vertex: smooth shading.
  ui.Vertices _meshOf(List<int?> argb, double cw, double ch) {
    final pos = <double>[], col = <int>[];
    void v(int r, int c) {
      pos..add((c + 0.5) * cw)..add((r + 0.5) * ch);
      col.add(argb[r * data.cols + c]!);
    }

    for (var r = 0; r + 1 < data.rows; r++) {
      for (var c = 0; c + 1 < data.cols; c++) {
        final a = argb[r * data.cols + c], b = argb[r * data.cols + c + 1];
        final d = argb[(r + 1) * data.cols + c], e = argb[(r + 1) * data.cols + c + 1];
        if (a == null || b == null || d == null || e == null) continue;
        v(r, c); v(r, c + 1); v(r + 1, c);
        v(r, c + 1); v(r + 1, c + 1); v(r + 1, c);
      }
    }
    return ui.Vertices.raw(ui.VertexMode.triangles, Float32List.fromList(pos), colors: Int32List.fromList(col));
  }

  void _build(Size size) {
    final cw = size.width / data.cols, ch = size.height / data.rows;
    cache.mesh?.dispose();
    cache.shade?.dispose();
    cache.mesh = null;
    cache.landPaths = null;
    if (layer == MapLayer.land) {
      final l = land;
      if (l != null) {
        final paths = <int, Path>{};
        final sx = l.deg / data.cellDeg * cw, sy = l.deg / data.cellDeg * ch;
        final x0 = (l.originLon - data.originLon) / data.cellDeg * cw;
        final y0 = (data.originLat - l.originLat) / data.cellDeg * ch;
        for (var r = 0; r < l.height; r++) {
          var c = 0;
          while (c < l.width) {
            final v = l.values[r * l.width + c];
            var e = c + 1;
            while (e < l.width && l.values[r * l.width + e] == v) {
              e++;
            }
            if (v != 0) {
              (paths[v] ??= Path()).addRect(Rect.fromLTWH(x0 + c * sx, y0 + r * sy, (e - c) * sx + 0.3, sy + 0.3));
            }
            c = e;
          }
        }
        cache.landPaths = paths;
      }
    } else {
      cache.mesh = _meshOf([for (final c in _grid<Color>(_cellColor)) c?.toARGB32()], cw, ch);
    }
    // Hill shading from elevation: light from the north-west, shadows only.
    final z = _grid<int>((c) => c.elev);
    final kmX = data.cellDeg * 111.32 * math.cos(21 * math.pi / 180) * 1000, kmY = data.cellDeg * 110.57 * 1000;
    final shadeArgb = List<int?>.filled(z.length, null);
    for (var r = 0; r < data.rows; r++) {
      for (var c = 0; c < data.cols; c++) {
        if (z[r * data.cols + c] == null) continue;
        int at(int rr, int cc) =>
            z[rr.clamp(0, data.rows - 1) * data.cols + cc.clamp(0, data.cols - 1)] ?? z[r * data.cols + c]!;
        final dzdx = (at(r, c + 1) - at(r, c - 1)) / (2 * kmX) * 3;
        final dzdy = (at(r + 1, c) - at(r - 1, c)) / (2 * kmY) * 3;
        final slope = math.atan(math.sqrt(dzdx * dzdx + dzdy * dzdy));
        final aspect = math.atan2(dzdy, -dzdx);
        const zen = 45 * math.pi / 180, az = 135 * math.pi / 180;
        final lum = math.cos(zen) * math.cos(slope) + math.sin(zen) * math.sin(slope) * math.cos(az - aspect);
        final g = (255 * (1 - (math.cos(zen) - lum).clamp(0.0, 0.45) * 1.1)).round().clamp(0, 255);
        shadeArgb[r * data.cols + c] = 0xFF000000 | (g << 16) | (g << 8) | g;
      }
    }
    cache.shade = _meshOf(shadeArgb, cw, ch);
    Offset toPx(Offset p) =>
        Offset((p.dx - data.originLon) / data.cellDeg * cw, (data.originLat - p.dy) / data.cellDeg * ch);
    final outline = Path()..fillType = PathFillType.nonZero;
    for (final ring in data.outline) {
      if (ring.isEmpty) continue;
      final f = toPx(ring.first);
      outline.moveTo(f.dx, f.dy);
      for (final p in ring.skip(1)) {
        final q = toPx(p);
        outline.lineTo(q.dx, q.dy);
      }
      outline.close();
    }
    cache.outline = outline;
  }

  Color _landColor(int v) => switch (LandRaster.decode(v)) {
        LandClass.s1 => landColor(LandClass.s1, dark: dark),
        LandClass.s2 => landColor(LandClass.s2, dark: dark),
        LandClass.n => landColor(LandClass.n, dark: dark),
        _ => landColor(LandClass.noSheet, dark: dark),
      };

  @override
  void paint(Canvas canvas, Size size) {
    final key = (size, layer, month, req, dark, identical(land, null), data);
    if (cache.key != key) {
      _build(size);
      cache.key = key;
    }
    final outline = cache.outline!;
    final hasOutline = data.outline.isNotEmpty;
    canvas.save();
    if (hasOutline) canvas.clipPath(outline);
    canvas.drawColor(dark ? const Color(0xFF2A332E) : const Color(0xFFF3F1EA), BlendMode.src);
    final mesh = cache.mesh;
    if (mesh != null) canvas.drawVertices(mesh, BlendMode.dst, Paint());
    cache.landPaths?.forEach((v, path) => canvas.drawPath(path, Paint()..color = _landColor(v)));
    final shade = cache.shade;
    if (shade != null) {
      canvas.drawVertices(shade, BlendMode.dst, Paint()..blendMode = BlendMode.multiply);
    }
    canvas.restore();
    if (hasOutline) {
      canvas.drawPath(
          outline,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..strokeJoin = StrokeJoin.round
            ..color = outlineColor);
    }
    final f = farm;
    if (f != null) {
      final cw = size.width / data.cols, ch = size.height / data.rows;
      final c = Offset((f.col + 0.5) * cw, (f.row + 0.5) * ch);
      // A small pin: the farm.
      final pin = Path()
        ..moveTo(c.dx, c.dy)
        ..quadraticBezierTo(c.dx - 7, c.dy - 9, c.dx - 7, c.dy - 14)
        ..arcToPoint(Offset(c.dx + 7, c.dy - 14), radius: const Radius.circular(7))
        ..quadraticBezierTo(c.dx + 7, c.dy - 9, c.dx, c.dy)
        ..close();
      canvas.drawPath(pin, Paint()..color = Colors.white);
      canvas.drawPath(pin, Paint()
        ..color = water
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
      canvas.drawCircle(c.translate(0, -14), 3.2, Paint()..color = water);
    }
    final p = picked;
    if (p != null) {
      final cw = size.width / data.cols, ch = size.height / data.rows;
      final center = Offset((p.col + 0.5) * cw, (p.row + 0.5) * ch);
      canvas.drawCircle(center, 7, Paint()..color = Colors.white);
      canvas.drawCircle(center, 7, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = pickColor);
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) =>
      old.layer != layer ||
      old.month != month ||
      old.req != req ||
      old.picked != picked ||
      old.farm != farm ||
      old.dark != dark ||
      old.land != land ||
      old.data != data;
}

class _Legend extends StatelessWidget {
  const _Legend({required this.layer});
  final MapLayer layer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    Widget item(Color color, String label) => Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.labelMedium),
        ]));
    return Wrap(spacing: 14, runSpacing: 4, children: [
      ...switch (layer) {
      MapLayer.suitability => [
          item(suitColor(100, dark: dark), l10n.suitHigh),
          item(suitColor(60, dark: dark), l10n.suitMedium),
          item(suitColor(20, dark: dark), l10n.suitLow),
          item(suitColor(0, dark: dark), l10n.suitNone),
        ],
      MapLayer.terrain => [
          for (final (e, label) in [(2400, '> 2000'), (1600, '1200 – 2000'), (900, '600 – 1200'), (350, '200 – 600'), (60, '< 200')])
            item(terrainColor(e, dark: dark), '$label ${l10n.unitMeters}'),
        ],
      MapLayer.land => [
          item(landColor(LandClass.s1, dark: dark), l10n.landS1),
          item(landColor(LandClass.s2, dark: dark), l10n.landS2),
          item(landColor(LandClass.n, dark: dark), l10n.landN),
          item(landColor(LandClass.noSheet, dark: dark), l10n.landNoSheet),
        ],
      MapLayer.texture => [
          item(textureColor('sand', dark: dark), l10n.textureSand),
          item(textureColor('loam', dark: dark), l10n.textureLoam),
          item(textureColor('clay', dark: dark), l10n.textureClay),
          item(textureColor(null, dark: dark), l10n.soilUnknown),
        ],
      MapLayer.ph => [
          item(phColor(7.0, dark: dark), l10n.phUpTo7),
          item(phColor(7.4, dark: dark), l10n.ph7to75),
          item(phColor(7.9, dark: dark), l10n.ph75to8),
          item(phColor(8.2, dark: dark), l10n.phAbove8),
        ],
      MapLayer.salinity => [
          item(salinityColor(1, dark: dark), l10n.salNone),
          item(salinityColor(3, dark: dark), l10n.salSlight),
          item(salinityColor(6, dark: dark), l10n.salModerate),
          item(salinityColor(12, dark: dark), l10n.salStrong),
          item(salinityColor(20, dark: dark), l10n.salVeryStrong),
          item(salinityColor(null, dark: dark), l10n.soilUnknown),
        ],
      },
    ]);
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.cell,
    required this.suit,
    required this.crop,
    required this.year,
    required this.req,
    required this.month,
    required this.lang,
    required this.assessment,
    required this.cropNames,
  });
  final SiteAssessment assessment;
  final Map<String, String> cropNames;
  final EnvCell cell;
  final Suitability? suit;
  final Crop? crop;

  /// FAO class over all planting months (calc engine), null without data.
  final SuitabilityResult? year;
  final CropRequirements? req;
  final int month;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final i = month - 1;
    Widget fact(String label, String value) => Expanded(
          child: Column(children: [
            Text(value, textDirection: TextDirection.ltr, style: theme.textTheme.titleMedium),
            Text(label, textAlign: TextAlign.center, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline)),
          ]),
        );
    return Container(
      key: const ValueKey('map-place'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (crop != null && year != null) ...[
          _YearVerdict(crop: crop!, result: year!, lang: lang),
          const Divider(height: 24),
        ],
        if (suit != null) ...[
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: suitColor(suit!.score, dark: dark), borderRadius: BorderRadius.circular(12)),
              child: Text('${suit!.score}',
                  style: theme.textTheme.titleMedium?.copyWith(
                      color: suit!.score >= 50 ? Colors.white : theme.colorScheme.onSurface)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(suitLabel(l10n, suit!.score), style: theme.textTheme.titleLarge)),
          ]),
          const SizedBox(height: 8),
          Text(limitText(l10n, suit!, lang), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
        ],
        _SiteSection(assessment: assessment, cropNames: cropNames, lang: lang),
        const Divider(height: 24),
        Text(l10n.siteClimateTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 6),
        Row(children: [
          fact(l10n.envElevation, '${cell.elev} m'),
          fact('${l10n.envTavg} (${_monthName(month, lang)})', '${fmtNum(cell.tavg[i])}°'),
          fact(l10n.envTmin, '${fmtNum(cell.tmin[i])}°'),
          fact(l10n.envTmax, '${fmtNum(cell.tmax[i])}°'),
        ]),
        const Divider(height: 24),
        Text(l10n.soilTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 6),
        if (cell.ph == null && cell.sand == null && cell.ec == null)
          Text(l10n.soilUnknown, style: theme.textTheme.bodyMedium)
        else ...[
          Row(children: [
            fact(l10n.soilTexture, () {
              final t = textureClass(cell.sand, cell.clay);
              return t == null ? '—' : textureLabel(l10n, t);
            }()),
            fact('pH', cell.ph == null ? '—' : cell.ph!.toStringAsFixed(1)),
            fact(l10n.soilSalinity, cell.ec == null ? '—' : '${cell.ec!.toStringAsFixed(1)} dS/m'),
          ]),
          if (cell.sand != null && cell.clay != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(l10n.soilSandClay(cell.sand!.round().toString(), cell.clay!.round().toString()),
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
            ),
          if (req != null) ...[
            const SizedBox(height: 8),
            ..._conditions(l10n, theme),
          ],
        ],
      ]),
    );
  }

  /// A dS/m value kept left-to-right inside Arabic text.
  static String _ds(String v) => '\u2066$v dS/m\u2069';

  List<Widget> _conditions(AppLocalizations l10n, ThemeData theme) {
    final cs = soilConditions(req!, cell);
    if (cs.isEmpty) return [Text(l10n.soilNoConditions, style: theme.textTheme.bodySmall)];
    return [
      Text(l10n.soilConditionsTitle, style: theme.textTheme.labelLarge),
      for (final c in cs)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.info_outline, size: 16, color: theme.colorScheme.tertiary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                switch (c.issue) {
                  SoilIssue.texture => l10n.condTexture(textureLabel(l10n, textureClass(cell.sand, cell.clay)!)),
                  SoilIssue.phHigh => l10n.condPhHigh(c.value!.toStringAsFixed(1), fmtNum(c.limit)),
                  SoilIssue.phLow => l10n.condPhLow(c.value!.toStringAsFixed(1), fmtNum(c.limit)),
                  SoilIssue.salinity => l10n.condSalinity(_ds(c.value!.toStringAsFixed(1)), _ds(fmtNum(c.limit))),
                },
                style: theme.textTheme.bodySmall,
              ),
            ),
          ]),
        ),
    ];
  }
}

/// The crop's FAO class here over the whole year, the one-sentence reason,
/// the field-trial flag and the factors left out for lack of data.
class _YearVerdict extends StatelessWidget {
  const _YearVerdict({required this.crop, required this.result, required this.lang});
  final Crop crop;
  final SuitabilityResult result;
  final String lang;

  static Color classColor(SuitClass k, bool dark) => switch (k) {
        SuitClass.s1 => suitColor(100, dark: dark),
        SuitClass.s2 => suitColor(65, dark: dark),
        SuitClass.s3 => suitColor(30, dark: dark),
        SuitClass.n => suitColor(0, dark: dark),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final name = crop.localizedName(Localizations.localeOf(context));
    final strong = result.klass == SuitClass.s1 || result.klass == SuitClass.s2;
    String factor(SuitFactor f) => switch (f) {
          SuitFactor.chill => l10n.factorChill,
          SuitFactor.salinity => l10n.factorSalinity,
          SuitFactor.ph => l10n.factorPh,
          SuitFactor.texture => l10n.factorTexture,
          SuitFactor.altitude => l10n.factorAltitude,
          SuitFactor.temperature => l10n.factorTemperature,
        };
    return Column(key: const ValueKey('map-year'), crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l10n.suitYearTitle, style: theme.textTheme.titleSmall),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Container(
          key: const ValueKey('map-year-class'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: classColor(result.klass, dark), borderRadius: BorderRadius.circular(12)),
          child: Text(classLabel(l10n, result.klass),
              style: theme.textTheme.titleMedium?.copyWith(color: strong ? Colors.white : theme.colorScheme.onSurface)),
        ),
        if (result.needsFieldTrial)
          Container(
            key: const ValueKey('map-field-trial'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.tertiary),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.science_outlined, size: 18, color: theme.colorScheme.tertiary),
              const SizedBox(width: 6),
              Text(l10n.fieldTrialBadge, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.tertiary)),
            ]),
          ),
      ]),
      const SizedBox(height: 8),
      Text(explainSuitability(l10n, result, name, lang),
          key: const ValueKey('map-year-why'), style: theme.textTheme.bodyLarge),
      if (result.needsFieldTrial) ...[
        const SizedBox(height: 6),
        Text(l10n.fieldTrialNote, style: theme.textTheme.bodySmall),
      ],
      if (result.unknown.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(l10n.suitUnknownFactors(result.unknown.map(factor).join('، ')),
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
      ],
    ]);
  }
}

/// Potential and challenges of the place, each a short line with its value.
class _SiteSection extends StatelessWidget {
  const _SiteSection({required this.assessment, required this.cropNames, required this.lang});
  final SiteAssessment assessment;
  final Map<String, String> cropNames;
  final String lang;

  static String _n(double v, [int digits = 1]) => '\u2066${v.toStringAsFixed(digits)}\u2069';

  String _text(AppLocalizations l, SiteFinding f) {
    final v = f.value;
    final m = f.month == null ? '' : _monthName(f.month!, lang);
    return switch (f.note) {
      SiteNote.landS1 => l.siteLandS1,
      SiteNote.landS2 => l.siteLandS2,
      SiteNote.landN => l.siteLandN,
      SiteNote.landNoSheet => l.siteLandNoSheet,
      SiteNote.nonSaline => l.siteNonSaline(_PlaceCard._ds(v!.toStringAsFixed(1))),
      SiteNote.salineSlight => l.siteSalineSlight(_PlaceCard._ds(v!.toStringAsFixed(1))),
      SiteNote.salineModerate => l.siteSalineModerate(_PlaceCard._ds(v!.toStringAsFixed(1))),
      SiteNote.salineStrong => l.siteSalineStrong(_PlaceCard._ds(v!.toStringAsFixed(1))),
      SiteNote.loam => l.siteLoam,
      SiteNote.sandy => l.siteSandy,
      SiteNote.clayey => l.siteClayey,
      SiteNote.alkaline => l.siteAlkaline(_n(v!)),
      SiteNote.mountainous => l.siteMountainous(_n(v!, 0)),
      SiteNote.rolling => l.siteRolling(_n(v!, 0)),
      SiteNote.highland => l.siteHighland(_n(v!, 0)),
      SiteNote.summerHeat => l.siteSummerHeat(_n(v!, 0), m),
      SiteNote.winterCold => l.siteWinterCold(_n(v!, 0), m),
      SiteNote.mildWinter => l.siteMildWinter(_n(v!, 0), m),
      SiteNote.cropsNow => l.siteCropsNow(m, [for (final id in f.crops) cropNames[id] ?? id].join(l.listSeparator)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final good = dark ? const Color(0xFF7CC79A) : const Color(0xFF2E7D4F);
    final hard = dark ? const Color(0xFFE5B85C) : const Color(0xFFB7791F);
    Widget group(String title, IconData icon, Color color, List<SiteFinding> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Text(title, style: theme.textTheme.labelLarge?.copyWith(color: color)),
            ]),
            for (final f in items)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 24, top: 4),
                child: Text(_text(l10n, f), style: theme.textTheme.bodyMedium),
              ),
          ],
        );
    return Column(key: const ValueKey('map-site'), crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l10n.siteTitle, style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      if (assessment.potential.isNotEmpty) group(l10n.sitePotential, Icons.eco_outlined, good, assessment.potential),
      if (assessment.potential.isNotEmpty && assessment.challenges.isNotEmpty) const SizedBox(height: 10),
      if (assessment.challenges.isNotEmpty)
        group(l10n.siteChallenges, Icons.warning_amber_rounded, hard, assessment.challenges),
    ]);
  }
}

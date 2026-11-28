import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:oman_agri/core/arabic_normalize.dart';
import 'package:oman_agri/core/motion.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/core/terrace_header.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/crop_art.dart';
import 'package:oman_agri/features/crops/ui/draft_banner.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

class CropsListScreen extends ConsumerStatefulWidget {
  const CropsListScreen({super.key});

  @override
  ConsumerState<CropsListScreen> createState() => _CropsListScreenState();
}

class _CropsListScreenState extends ConsumerState<CropsListScreen> {
  String _query = '';
  CropCategory? _category;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final snap = ref.watch(knowledgeProvider);
    final lang = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final greeting = now.hour < 12 ? l10n.greetingMorning : l10n.greetingEvening;
    final date = latinDigits(DateFormat.MMMMEEEEd(lang).format(now));
    final header = TerraceHeader(
      title: l10n.appTitle,
      subtitle: '$greeting${lang == 'ar' ? '، ' : ', '}$date',
      seed: 0,
      expandedHeight: 210,
    );
    Widget centered(Widget child) => SliverFillRemaining(hasScrollBody: false, child: Center(child: child));
    return CustomScrollView(
      slivers: [
        header,
        const SliverToBoxAdapter(child: DraftBanner()),
        ...snap.when(
          loading: () => [
            centered(Column(mainAxisSize: MainAxisSize.min, children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 12),
              Text(l10n.loading),
            ])),
          ],
          error: (e, _) => [
            centered(Column(mainAxisSize: MainAxisSize.min, children: [
              Text(l10n.loadError),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => ref.invalidate(knowledgeProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l10n.retry),
              ),
            ])),
          ],
          data: (s) => _body(context, l10n, s.crops),
        ),
      ],
    );
  }

  List<Widget> _body(BuildContext context, AppLocalizations l10n, List<Crop> all) {
    final theme = Theme.of(context);
    if (all.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.emptyCrops, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
            ),
          ),
        ),
      ];
    }
    final locale = Localizations.localeOf(context);
    final shown = [
      for (final c in all)
        if ((_category == null || c.categories.contains(_category)) && cropMatches(c, _query)) c,
    ];
    final present = {for (final c in all) ...c.categories};
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        sliver: SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l10n.homeHeadline, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 12),
            TextField(
              decoration: InputDecoration(
                hintText: l10n.searchCrops,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ]),
        ),
      ),
      SliverToBoxAdapter(
        // A soft fade at the far edge says the row scrolls.
        child: ShaderMask(
          shaderCallback: (r) => LinearGradient(
            begin: AlignmentDirectional.centerStart.resolve(Directionality.of(context)),
            end: AlignmentDirectional.centerEnd.resolve(Directionality.of(context)),
            colors: const [Colors.black, Colors.black, Colors.transparent],
            stops: const [0, 0.88, 1],
          ).createShader(r),
          blendMode: BlendMode.dstIn,
          child: SizedBox(
            height: 64,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              children: [
                _chip(l10n.allCategories, null, _category == null, () => setState(() => _category = null)),
                for (final c in CropCategory.values)
                  if (present.contains(c))
                    _chip(categoryLabel(l10n, c), categoryArtAsset(c), _category == c,
                        () => setState(() => _category = _category == c ? null : c)),
              ],
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
        sliver: SliverToBoxAdapter(
          child: Text(l10n.cropsHeading(shown.length),
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.outline)),
        ),
      ),
      if (shown.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.search_off_rounded, size: 40, color: theme.colorScheme.outline),
              const SizedBox(height: 8),
              Text(l10n.noMatches, style: theme.textTheme.titleMedium),
            ]),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          sliver: SliverGrid(
            // The picture and the band are fixed; the name lines grow with the
            // phone's text size, so the tile does too.
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 100 + MediaQuery.textScalerOf(context).scale(104),
            ),
            delegate: SliverChildBuilderDelegate(
              (context, i) => CropTile(crop: shown[i], locale: locale),
              childCount: shown.length,
            ),
          ),
        ),
    ];
  }

  Widget _chip(String label, String? art, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: FilterChip(
          avatar: art == null ? null : CropArt(art, size: 20),
          label: Text(label, style: selected ? TextStyle(color: Theme.of(context).colorScheme.onPrimary) : null),
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      );
}

/// A crop: its picture on a small plot of its colour, both names, and its
/// temperature band (absolute range light, optimum dark) on a 0-50 °C scale.
class CropTile extends StatelessWidget {
  const CropTile({super.key, required this.crop, required this.locale});
  final Crop crop;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final tint = cropTint(crop, dark: theme.brightness == Brightness.dark);
    final isAr = locale.languageCode == 'ar';
    final r = crop.requirements;
    final temp = fmtRange(r?.tOptLow, r?.tOptHigh);
    return Pressable(
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.tile),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: tint.soft.withValues(alpha: 0.5),
          onTap: () => context.push('/crops/${crop.id}'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(color: tint.soft, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Hero(tag: 'crop-art-${crop.id}', child: CropArt(cropArtAsset(crop), size: 40)),
                ),
                const SizedBox(height: 10),
                Text(
                  crop.localizedName(locale),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(height: 1.3),
                ),
                Text(
                  isAr ? crop.nameEn : crop.nameAr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: isAr ? TextDirection.ltr : TextDirection.rtl,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                ),
                const Spacer(),
                if (temp != null)
                  Semantics(
                    label: l10n.tempBand(temp),
                    excludeSemantics: true,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('$temp°',
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.labelMedium?.copyWith(color: DataColors.of(context).heat)),
                      const SizedBox(height: 4),
                      TempBand(req: r!),
                    ]),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A crop's temperatures on a fixed 0-50 °C track, left to right like a thermometer.
class TempBand extends StatelessWidget {
  const TempBand({super.key, required this.req, this.height = 6});
  final CropRequirements req;
  final double height;

  static const _lo = 0.0, _hi = 50.0;

  @override
  Widget build(BuildContext context) {
    final heat = DataColors.of(context);
    final track = Theme.of(context).colorScheme.surfaceContainerHigh;
    double f(double? v, double fallback) => (((v ?? fallback) - _lo) / (_hi - _lo)).clamp(0.0, 1.0);
    final a0 = f(req.tMin, req.tOptLow ?? 0), a1 = f(req.tMax, req.tOptHigh ?? 0);
    final o0 = f(req.tOptLow, 0), o1 = f(req.tOptHigh, 0);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        Widget seg(double from, double to, Color c) => Positioned(
              left: w * from,
              width: math.max(w * (to - from), height),
              top: 0,
              bottom: 0,
              child: DecoratedBox(decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(height))),
            );
        return SizedBox(
          height: height,
          child: Stack(children: [
            Positioned.fill(
              child: DecoratedBox(decoration: BoxDecoration(color: track, borderRadius: BorderRadius.circular(height))),
            ),
            seg(a0, a1, heat.heatSoft),
            seg(o0, o1, heat.heat),
          ]),
        );
      }),
    );
  }
}

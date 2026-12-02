import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:oman_agri/core/arabic_normalize.dart';
import 'package:oman_agri/core/theme.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/farm/farm_location.dart';
import 'package:oman_agri/features/map/map_labels.dart';
import 'package:oman_agri/features/map/crop_suitability.dart';
import 'package:oman_agri/features/map/suitability.dart' show SuitClass;
import 'package:oman_agri/l10n/app_localizations.dart';

String placeLabel(PlaceName? p, String lang) => p == null ? '' : (lang == 'ar' ? p.nameAr : p.nameEn);

/// The named wilayat for the saved farm location.
final farmPlaceProvider = Provider<PlaceName?>((ref) {
  final loc = ref.watch(farmLocationProvider);
  final names = ref.watch(placeNamesProvider).asData?.value ?? const <PlaceName>[];
  if (loc == null) return null;
  return names.where((p) => p.id == loc.placeId).firstOrNull ?? nearestWilayat(names, loc.lat, loc.lon);
});

/// Pick the farm's wilayat from a searchable list.
Future<void> showWilayatPicker(BuildContext context, WidgetRef ref) async {
  final names = [
    for (final p in await ref.read(placeNamesProvider.future))
      if (p.isWilayat) p
  ];
  if (!context.mounted) return;
  final lang = Localizations.localeOf(context).languageCode;
  names.sort((a, b) => placeLabel(a, lang).compareTo(placeLabel(b, lang)));
  final picked = await showModalBottomSheet<PlaceName>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => _WilayatSheet(names: names, lang: lang),
  );
  if (picked != null) {
    await ref.read(farmLocationProvider.notifier).set(FarmLocation(lat: picked.lat, lon: picked.lon, placeId: picked.id));
  }
}

class _WilayatSheet extends StatefulWidget {
  const _WilayatSheet({required this.names, required this.lang});
  final List<PlaceName> names;
  final String lang;

  @override
  State<_WilayatSheet> createState() => _WilayatSheetState();
}

class _WilayatSheetState extends State<_WilayatSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final q = normalizeArabic(_q.trim().toLowerCase());
    final shown = [
      for (final p in widget.names)
        if (q.isEmpty || normalizeArabic(p.nameAr).contains(q) || p.nameEn.toLowerCase().contains(q)) p
    ];
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(l10n.homeSetLocationTitle, style: theme.textTheme.headlineSmall),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const ValueKey('wilayat-search'),
              decoration: InputDecoration(
                hintText: l10n.wilayatSearch,
                prefixIcon: const Icon(Icons.search_rounded),
                fillColor: theme.scaffoldBackgroundColor,
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: shown.length,
              itemBuilder: (_, i) => ListTile(
                leading: Icon(Icons.place_outlined, color: theme.colorScheme.secondary),
                title: Text(placeLabel(shown[i], widget.lang)),
                onTap: () => Navigator.pop(context, shown[i]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextButton.icon(
              onPressed: () {
                // Take the router before this sheet closes and its context goes.
                final router = GoRouter.of(context);
                Navigator.pop(context);
                router.push('/map');
              },
              icon: const Icon(Icons.map_outlined),
              label: Text(l10n.homeOrMap),
            ),
          ),
        ]),
      ),
    );
  }
}

/// "Your farm is in …" with a change button, or the prompt to set it.
class FarmLocationCard extends ConsumerWidget {
  const FarmLocationCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final loc = ref.watch(farmLocationProvider);
    final place = ref.watch(farmPlaceProvider);
    if (loc == null) {
      return Container(
        key: const ValueKey('farm-location-prompt'),
        padding: const EdgeInsets.all(16),
        decoration: sectionDecoration(context, color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.6)),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: theme.colorScheme.surface, shape: BoxShape.circle),
            child: Icon(Icons.location_on_outlined, color: theme.colorScheme.secondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l10n.homeSetLocationTitle, style: theme.textTheme.titleMedium),
              Text(l10n.homeSetLocationBody, style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const ValueKey('farm-location-pick'),
                onPressed: () => showWilayatPicker(context, ref),
                icon: const Icon(Icons.place_outlined),
                label: Text(l10n.homePickWilayat),
              ),
            ]),
          ),
        ]),
      );
    }
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        key: const ValueKey('farm-location-change'),
        borderRadius: BorderRadius.circular(Radii.tile),
        onTap: () => showWilayatPicker(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            Icon(Icons.location_on_rounded, color: theme.colorScheme.secondary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(l10n.homeFarmIn(placeLabel(place, lang)), style: theme.textTheme.titleSmall),
            ),
            Text(l10n.homeChange, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.secondary)),
          ]),
        ),
      ),
    );
  }
}

/// Twelve planting months at the farm, coloured by the engine's FAO class.
class PlantingMonthsStrip extends StatelessWidget {
  const PlantingMonthsStrip({super.key, required this.classes, required this.month});
  final List<SuitClass> classes;
  final int month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final lang = Localizations.localeOf(context).languageCode;
    final l10n = AppLocalizations.of(context);
    return Row(children: [
      for (var m = 1; m <= 12; m++)
        Expanded(
          child: Semantics(
            label: '${DateFormat.MMMM(lang).format(DateTime(2026, m))}: ${classLabel(l10n, classes[m - 1])}',
            excludeSemantics: true,
            child: Column(children: [
              Container(
                height: 34,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: classColor(classes[m - 1], dark: dark),
                  borderRadius: BorderRadius.circular(6),
                  border: m == month ? Border.all(color: theme.colorScheme.onSurface, width: 2) : null,
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                child: Text(latinDigits('$m'),
                    style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: m == month ? FontWeight.w700 : FontWeight.w500,
                        color: m == month ? theme.colorScheme.onSurface : theme.colorScheme.outline)),
              ),
            ]),
          ),
        ),
    ]);
  }
}

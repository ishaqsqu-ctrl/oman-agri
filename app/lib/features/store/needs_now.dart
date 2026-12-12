import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:oman_agri/features/crops/data/knowledge_repository.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/crops/ui/labels.dart';
import 'package:oman_agri/features/farm/farm_screen.dart' show todayProvider;
import 'package:oman_agri/features/farm/fertilizer/fertilizer_screen.dart';
import 'package:oman_agri/features/farm/journey/farm_record.dart';
import 'package:oman_agri/features/farm/spray/spray_record.dart';
import 'package:oman_agri/features/store/store_repository.dart';
import 'package:oman_agri/l10n/app_localizations.dart';

/// "My needs now" (SPEC §12, first tab): the fertilizer doses and sprays of
/// the farmer's schedules in the next two weeks, with where to buy them.
class NeedsNowCard extends ConsumerWidget {
  const NeedsNowCard({super.key, required this.onSearch});

  /// Opens the store search for an active ingredient.
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final today = ref.watch(todayProvider);
    final until = DateTime(today.year, today.month, today.day + 14);
    final from = DateTime(today.year, today.month, today.day);
    final farms = ref.watch(farmRecordsProvider);
    final info = ref.watch(knowledgeProvider).asData?.value.fertilizerProducts ?? const <FertilizerProductInfo>[];
    final done = ref.watch(fertDoneProvider);
    String date(DateTime d) => latinDigits(DateFormat.MMMEd(locale.languageCode).format(d));
    bool soon(DateTime d) => !d.isBefore(from) && d.isBefore(until);

    final rows = <Widget>[];
    for (final f in farms) {
      final plan = ref.watch(fertilizerPlanProvider(f.id)).asData?.value.plan;
      for (final d in plan?.doses ?? const []) {
        if (!soon(d.date) || (done[f.id]?.contains(d.date.toIso8601String().substring(0, 10)) ?? false)) continue;
        rows.add(ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.grass_rounded),
          title: Text(l.needsFert(f.name, date(d.date), productsLine(l, locale, info, d.products))),
          trailing: TextButton(onPressed: () => context.push('/farm/fertilizer/${f.id}'), child: Text(l.needsCompare)),
        ));
      }
    }
    for (final s in ref.watch(spraysProvider)) {
      final f = farms.where((x) => x.id == s.farmId).firstOrNull;
      if (f == null || s.doneAt != null || !soon(s.plannedOn)) continue;
      rows.add(ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.pest_control_outlined),
        title: Text(l.needsSpray(f.name, date(s.plannedOn), s.productName, s.label.activeIngredient)),
        trailing: TextButton(onPressed: () => onSearch(s.label.activeIngredient), child: Text(l.needsCompare)),
      ));
    }
    if (farms.isEmpty) return const SizedBox.shrink();
    return Card(
      key: const ValueKey('needs-now'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.needsTitle, style: theme.textTheme.titleMedium),
          if (rows.isEmpty) Text(l.needsNone, style: theme.textTheme.bodyMedium) else ...rows,
        ]),
      ),
    );
  }
}

final storeSearchProvider = FutureProvider.family<List<FertOffer>, String>(
    (ref, q) => q.trim().length < 2 ? Future.value(const []) : ref.watch(storeRepositoryProvider).searchProducts(q));

final _omr = NumberFormat('#,##0.000', 'en');

/// Search across all approved shops by product name or active ingredient,
/// cheapest first, to compare the same product between shops (SPEC §12).
class StoreSearch extends ConsumerStatefulWidget {
  const StoreSearch({super.key, required this.controller});
  final TextEditingController controller;

  @override
  ConsumerState<StoreSearch> createState() => _StoreSearchState();
}

class _StoreSearchState extends ConsumerState<StoreSearch> {
  String _q = '';

  @override
  void initState() {
    super.initState();
    _q = widget.controller.text;
    widget.controller.addListener(_sync);
  }

  void _sync() {
    if (widget.controller.text != _q) setState(() => _q = widget.controller.text);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        key: const ValueKey('store-search'),
        controller: widget.controller,
        decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: l.storeSearch),
      ),
      if (_q.trim().length >= 2)
        ...ref.watch(storeSearchProvider(_q.trim())).when(
              loading: () => [const LinearProgressIndicator()],
              error: (_, _) => [Text(l.loadError)],
              data: (list) {
                final sorted = [...list]..sort((a, b) => (a.product.priceOmr ?? double.infinity).compareTo(b.product.priceOmr ?? double.infinity));
                if (sorted.isEmpty) return [Padding(padding: const EdgeInsets.all(8), child: Text(l.storeNoResults))];
                return [
                  for (final o in sorted)
                    ListTile(
                      key: ValueKey('search-${o.product.id}'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(o.product.name),
                      subtitle: Text([o.shop.name, if (o.product.label != null) o.product.label!.activeIngredient].join(' · ')),
                      trailing: o.product.priceOmr == null
                          ? null
                          : Text(l.priceOmr(_omr.format(o.product.priceOmr)), style: theme.textTheme.titleSmall),
                      onTap: () => context.push('/store/shop/${o.shop.id}'),
                    ),
                ];
              },
            ),
    ]);
  }
}

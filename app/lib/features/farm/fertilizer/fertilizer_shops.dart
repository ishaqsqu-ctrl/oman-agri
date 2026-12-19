import 'package:calc_engine/calc_engine.dart' show ProductAmount, packsCost;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:oman_agri/core/config.dart';
import 'package:oman_agri/features/crops/data/models.dart';
import 'package:oman_agri/features/store/store_repository.dart';
import 'package:oman_agri/features/store/store_screens.dart' show waNumber;
import 'package:oman_agri/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// The best offer for one season product: whole packs and their cost.
@immutable
class BuyLine {
  const BuyLine({required this.need, this.offer, this.packs, this.cost});
  final ProductAmount need;
  final FertOffer? offer;
  final int? packs;
  final double? cost;
}

/// The cheapest priced offer per product (whole packs, engine), shops in the
/// farm's wilayat first when prices tie.
List<BuyLine> bestOffers(List<ProductAmount> season, List<FertOffer> offers, {String? wilayatId}) => [
  for (final need in season)
    () {
      final options =
          [
            for (final o in offers)
              if (o.product.genericId == need.product.id && o.product.packKg != null && o.product.priceOmr != null)
                (o: o, r: packsCost(need.kg, o.product.packKg!, o.product.priceOmr!)),
          ]..sort((a, b) {
            final c = a.r.cost.compareTo(b.r.cost);
            if (c != 0) return c;
            return (b.o.shop.wilayatId == wilayatId ? 1 : 0) - (a.o.shop.wilayatId == wilayatId ? 1 : 0);
          });
      if (options.isEmpty) return BuyLine(need: need);
      final best = options.first;
      return BuyLine(need: need, offer: best.o, packs: best.r.packs, cost: best.r.cost);
    }(),
];

final fertOffersProvider = FutureProvider.family<List<FertOffer>, String>((ref, idsKey) async {
  if (!ref.watch(hasBackendProvider)) return const [];
  final ids = idsKey.split(',').where((s) => s.isNotEmpty).toSet();
  return ref.watch(storeRepositoryProvider).fertilizerOffers(ids);
});

final _omr = NumberFormat('#,##0.000', 'en');

/// "Where to buy the season's fertilizer": cheapest shop per product, the
/// season cost, and a WhatsApp order per shop with the packs (SPEC §7).
class FertilizerShops extends ConsumerWidget {
  const FertilizerShops({super.key, required this.season, required this.info, this.wilayatId});
  final List<ProductAmount> season;
  final List<FertilizerProductInfo> info;

  /// The farm's wilayat: on equal prices its shops come first.
  final String? wilayatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    String name(String id) => info.where((p) => p.id == id).firstOrNull?.localizedName(locale) ?? id;
    final key = (season.map((s) => s.product.id).toList()..sort()).join(',');
    return Card(
      key: const ValueKey('f-shops'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.fBuyTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            ...ref
                .watch(fertOffersProvider(key))
                .when(
                  loading: () => [const LinearProgressIndicator()],
                  error: (_, _) => [Text(l.fBuyOffline)],
                  data: (offers) {
                    if (!ref.watch(hasBackendProvider)) return [Text(l.fBuyOffline)];
                    final lines = bestOffers(season, offers, wilayatId: wilayatId);
                    final priced = lines.where((b) => b.cost != null);
                    final total = priced.fold<double>(0, (a, b) => a + b.cost!);
                    final byShop = <String, List<BuyLine>>{};
                    for (final b in priced) {
                      byShop.putIfAbsent(b.offer!.shop.id, () => []).add(b);
                    }
                    return [
                      for (final b in lines)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name(b.need.product.id), style: theme.textTheme.titleSmall),
                              Text(
                                b.offer == null
                                    ? l.fBuyNone
                                    : l.fBuyLine(
                                        b.offer!.shop.name,
                                        '${b.packs}',
                                        NumberFormat('#,##0.#', 'en').format(b.offer!.product.packKg),
                                        _omr.format(b.cost),
                                      ),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      if (priced.isNotEmpty) ...[
                        const Divider(),
                        Text(
                          l.fSeasonCost(_omr.format(total)),
                          key: const ValueKey('f-cost'),
                          style: theme.textTheme.titleMedium,
                        ),
                        if (priced.length < lines.length) Text(l.fSeasonCostPartial, style: theme.textTheme.bodySmall),
                        const SizedBox(height: 8),
                        for (final e in byShop.entries)
                          if (e.value.first.offer!.shop.whatsapp != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: OutlinedButton.icon(
                                key: ValueKey('f-order-${e.key}'),
                                icon: const Icon(Icons.chat_outlined),
                                label: Text(l.fOrderWhatsApp(e.value.first.offer!.shop.name)),
                                onPressed: () {
                                  final items = [
                                    for (final b in e.value)
                                      '- ${b.offer!.product.name}: ${b.packs} × ${NumberFormat('#,##0.#', 'en').format(b.offer!.product.packKg)} kg',
                                  ].join('\n');
                                  final uri = Uri.https('wa.me', '/${waNumber(e.value.first.offer!.shop.whatsapp!)}', {
                                    'text': l.fOrderMessage(items),
                                  });
                                  launchUrl(uri, mode: LaunchMode.externalApplication);
                                },
                              ),
                            ),
                      ],
                    ];
                  },
                ),
          ],
        ),
      ),
    );
  }
}

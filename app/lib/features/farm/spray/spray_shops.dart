import 'package:calc_engine/calc_engine.dart'
    show CalcInputError, DoseBasis, PesticideLabel, SprayRequest, packsCost, spray;
import 'package:flutter/foundation.dart';
import 'package:oman_agri/features/crops/data/models.dart' show BannedPesticide;
import 'package:oman_agri/features/farm/spray/spray_record.dart';
import 'package:oman_agri/features/store/store_repository.dart';

/// One shop's offer for a planned spray: the packs the engine says to buy
/// (from that product's own label) and their cost.
@immutable
class SprayBuy {
  const SprayBuy({required this.offer, required this.amount, required this.packs, required this.cost});
  final FertOffer offer;

  /// ml or g of product for the whole spray, from the offer's label.
  final double amount;
  final int packs;
  final double cost;
}

/// Store products with the spray's active ingredient, cheapest first; on a
/// tie, a shop in the farm's wilayat first. Sponsorship plays no part
/// (SPEC §17). Banned ingredients never appear (decision 160/2023). The
/// amount uses each product's own label dose, since brands differ in
/// strength; a product whose label the engine rejects is left out.
List<SprayBuy> sprayBuyOptions(
  SprayRecord s,
  List<FertOffer> offers, {
  required double areaM2,
  int? trees,
  String? wilayatId,
  bool Function(String activeIngredient)? isBanned,
}) {
  final ai = BannedPesticide.norm(s.label.activeIngredient);
  if (ai.isEmpty) return const [];
  final out = <SprayBuy>[];
  for (final o in offers) {
    final lab = o.product.label;
    final price = o.product.priceOmr;
    if (lab == null || price == null || lab.packSize == null || lab.packSize! <= 0) continue;
    if (BannedPesticide.norm(lab.activeIngredient) != ai) continue;
    if (isBanned?.call(lab.activeIngredient) ?? false) continue;
    try {
      final r = spray(
        SprayRequest(
          label: PesticideLabel(
            dose: lab.dose,
            basis: lab.perHectare ? DoseBasis.perHectare : DoseBasis.perLitre,
            phiDays: lab.phiDays,
            reiHours: lab.reiHours ?? 0,
            rainFreeHours: lab.rainFreeHours,
            moaGroup: lab.moaGroup,
          ),
          tankLitres: s.tankLitres,
          litresPerTree: s.litresPerTree,
          trees: s.litresPerTree != null ? trees : null,
          litresPerHa: s.litresPerHa,
          areaM2: areaM2,
        ),
      );
      final c = packsCost(r.productAmount, lab.packSize!, price);
      out.add(SprayBuy(offer: o, amount: r.productAmount, packs: c.packs, cost: c.cost));
    } on CalcInputError {
      continue;
    }
  }
  int local(SprayBuy b) => b.offer.shop.wilayatId == wilayatId ? 0 : 1;
  out.sort((a, b) {
    final c = a.cost.compareTo(b.cost);
    return c != 0 ? c : local(a) - local(b);
  });
  return out;
}

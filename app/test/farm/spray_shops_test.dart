import 'package:flutter_test/flutter_test.dart';
import 'package:oman_agri/features/farm/spray/spray_record.dart';
import 'package:oman_agri/features/farm/spray/spray_shops.dart';
import 'package:oman_agri/features/store/store_repository.dart';

const _lab = LabelInfo(
  activeIngredient: 'Imidacloprid',
  dose: 0.5,
  perHectare: false,
  phiDays: 21,
  packSize: 100,
  packUnit: 'ml',
);

final _spray = SprayRecord(
  id: 's1',
  farmId: 'f1',
  pest: 'الدوباس',
  productName: 'X',
  label: _lab,
  tankLitres: 16,
  litresPerTree: 10,
  plannedOn: DateTime(2026, 12, 20),
);

Shop _shop(String id, String w, {DateTime? sponsored}) => Shop(
  id: id,
  ownerId: id,
  name: id,
  wilayatId: w,
  phone: '9',
  status: ShopStatus.approved,
  sponsoredUntil: sponsored,
);

FertOffer _offer(Shop s, String ai, double dose, double pack, double price) => FertOffer(
  s,
  ShopProduct(
    id: '${s.id}-$ai',
    shopId: s.id,
    name: 'P',
    category: ProductCategory.pesticide,
    priceOmr: price,
    label: LabelInfo(activeIngredient: ai, dose: dose, perHectare: false, phiDays: 21, packSize: pack, packUnit: 'ml'),
  ),
);

void main() {
  test('amount from each product\'s own label, packs and cost from the engine, cheapest first', () {
    // 30 trees × 10 L = 300 L. Shop a: 0.5 ml/L → 150 ml → 2 × 100 ml × 3 = 6.
    // Shop b: a stronger brand, 0.25 ml/L → 75 ml → 1 × 100 ml × 4 = 4.
    final r = sprayBuyOptions(
      _spray,
      [
        _offer(_shop('a', 'seeb'), 'Imidacloprid', 0.5, 100, 3),
        _offer(_shop('b', 'nizwa'), 'imidacloprid ', 0.25, 100, 4),
        _offer(_shop('c', 'seeb'), 'Abamectin', 0.5, 100, 1),
      ],
      areaM2: 4200,
      trees: 30,
    );
    expect(r.map((b) => b.offer.shop.id), ['b', 'a']);
    expect(r.first.amount, closeTo(75, 1e-9));
    expect(r.first.packs, 1);
    expect(r.first.cost, 4);
    expect(r.last.packs, 2);
    expect(r.last.cost, 6);
  });

  test('a tie goes to the farm\'s wilayat; sponsorship does not count', () {
    final r = sprayBuyOptions(
      _spray,
      [
        _offer(_shop('far', 'nizwa', sponsored: DateTime(2030)), 'Imidacloprid', 0.5, 100, 3),
        _offer(_shop('near', 'seeb'), 'Imidacloprid', 0.5, 100, 3),
      ],
      areaM2: 4200,
      trees: 30,
      wilayatId: 'seeb',
    );
    expect(r.map((b) => b.offer.shop.id), ['near', 'far']);
  });

  test('banned, unpriced or pack-less products and implausible labels are left out', () {
    final r = sprayBuyOptions(
      _spray,
      [
        _offer(_shop('a', 'seeb'), 'Imidacloprid', 0.5, 100, 3),
        FertOffer(
          _shop('b', 'seeb'),
          const ShopProduct(id: 'x', shopId: 'b', name: 'P', category: ProductCategory.pesticide, label: _lab),
        ),
        _offer(_shop('c', 'seeb'), 'Imidacloprid', 0.5, 0, 3),
        _offer(_shop('d', 'seeb'), 'Imidacloprid', 0, 100, 3),
      ],
      areaM2: 4200,
      trees: 30,
      isBanned: (ai) => false,
    );
    expect(r.map((b) => b.offer.shop.id), ['a']);
    expect(
      sprayBuyOptions(
        _spray,
        [_offer(_shop('a', 'seeb'), 'Imidacloprid', 0.5, 100, 3)],
        areaM2: 4200,
        trees: 30,
        isBanned: (ai) => true,
      ),
      isEmpty,
    );
  });
}

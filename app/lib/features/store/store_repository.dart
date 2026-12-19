import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum ShopStatus { pending, approved, suspended }

enum ProductCategory { seeds, seedlings, fertilizer, pesticide, irrigation, tools, greenhouse, services, other }

/// How a seedling was propagated (SPEC §12); names match the database.
// ignore: constant_identifier_names
enum Propagation { offshoot, tissue_culture, seed, grafted, cutting }

@immutable
class Shop {
  const Shop({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.wilayatId,
    required this.phone,
    this.whatsapp,
    this.address,
    this.status = ShopStatus.pending,
    this.crNumber,
    this.agLicenseNumber,
    this.sponsoredUntil,
  });

  final String id, ownerId, name, wilayatId, phone;

  /// Paid placement in the shop directory, through this day; set by the
  /// admin only. It moves the shop up the directory and shows «ممول», and
  /// never touches a recommendation (SPEC §17).
  final DateTime? sponsoredUntil;

  bool sponsoredOn(DateTime day) {
    final u = sponsoredUntil;
    return u != null && !DateTime(day.year, day.month, day.day).isAfter(DateTime(u.year, u.month, u.day));
  }

  final String? whatsapp, address;

  /// Commercial registration, and the ministry licence to sell fertilizers or
  /// pesticides (SPEC §12 vendor approval).
  final String? crNumber, agLicenseNumber;
  final ShopStatus status;

  factory Shop.fromJson(Map<String, dynamic> j) => Shop(
    id: j['id'] as String,
    ownerId: j['owner_id'] as String,
    name: j['name'] as String,
    wilayatId: j['wilayat_id'] as String,
    phone: j['phone'] as String,
    whatsapp: j['whatsapp'] as String?,
    address: j['address'] as String?,
    status: ShopStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => ShopStatus.pending),
    crNumber: j['cr_number'] as String?,
    agLicenseNumber: j['ag_license_number'] as String?,
    sponsoredUntil: DateTime.tryParse('${j['sponsored_until'] ?? ''}'),
  );
}

/// The shop directory's order: shops sponsored today first, otherwise the
/// order given (stable). Used for the directory only, never for what the
/// engine recommends or for price comparisons.
List<Shop> directoryOrder(List<Shop> shops, DateTime today) => [
  for (final s in shops)
    if (s.sponsoredOn(today)) s,
  for (final s in shops)
    if (!s.sponsoredOn(today)) s,
];

@immutable
class ShopProduct {
  const ShopProduct({
    required this.id,
    required this.shopId,
    required this.name,
    required this.category,
    this.priceOmr,
    this.unit,
    this.available = true,
    this.genericId,
    this.packKg,
    this.label,
    this.variety,
    this.propagation,
    this.healthCertificate,
  });

  final String id, shopId, name;
  final ProductCategory category;
  final double? priceOmr;
  final String? unit;
  final bool available;

  /// The generic fertilizer this is (fertilizer_products.id), and its pack.
  final String? genericId;
  final double? packKg;

  /// Pesticides: what the label says (SPEC §8); null for other products.
  final LabelInfo? label;

  /// Seedlings (SPEC §12).
  final String? variety;
  final Propagation? propagation;
  final bool? healthCertificate;

  /// Price per kg, when the price and the pack size are both known.
  double? get pricePerKg => priceOmr != null && packKg != null && packKg! > 0 ? priceOmr! / packKg! : null;

  factory ShopProduct.fromJson(Map<String, dynamic> j) => ShopProduct(
    id: j['id'] as String,
    shopId: j['shop_id'] as String,
    name: j['name'] as String,
    category: ProductCategory.values.firstWhere((c) => c.name == j['category'], orElse: () => ProductCategory.other),
    priceOmr: (j['price_omr'] as num?)?.toDouble(),
    unit: j['unit'] as String?,
    available: j['available'] as bool? ?? true,
    genericId: j['generic_id'] as String?,
    packKg: (j['pack_kg'] as num?)?.toDouble(),
    label: LabelInfo.tryParse(j),
    variety: j['variety'] as String?,
    propagation: Propagation.values.where((p) => p.name == j['propagation']).firstOrNull,
    healthCertificate: j['health_certificate'] as bool?,
  );
}

/// A pesticide label as the shop entered it from the product.
@immutable
class LabelInfo {
  const LabelInfo({
    required this.activeIngredient,
    required this.dose,
    required this.perHectare,
    required this.phiDays,
    this.reiHours,
    this.rainFreeHours,
    this.moaGroup,
    this.packSize,
    this.packUnit,
  });
  final String activeIngredient;
  final double dose;
  final bool perHectare;
  final int phiDays;
  final int? reiHours, rainFreeHours;
  final String? moaGroup;
  final double? packSize;
  final String? packUnit; // 'ml' or 'g'

  static LabelInfo? tryParse(Map<String, dynamic> j) {
    final ai = j['active_ingredient'], dose = j['label_dose'], phi = j['phi_days'];
    if (ai is! String || dose is! num || phi is! num) return null;
    return LabelInfo(
      activeIngredient: ai,
      dose: dose.toDouble(),
      perHectare: j['dose_basis'] == 'per_hectare',
      phiDays: phi.toInt(),
      reiHours: (j['rei_hours'] as num?)?.toInt(),
      rainFreeHours: (j['rain_free_hours'] as num?)?.toInt(),
      moaGroup: j['moa_group'] as String?,
      packSize: (j['pack_size'] as num?)?.toDouble(),
      packUnit: j['pack_unit'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'active_ingredient': activeIngredient,
    'label_dose': dose,
    'dose_basis': perHectare ? 'per_hectare' : 'per_litre',
    'phi_days': phiDays,
    'rei_hours': reiHours,
    'rain_free_hours': rainFreeHours,
    'moa_group': moaGroup,
    'pack_size': packSize,
    'pack_unit': packUnit,
  };
}

/// A shop's offer of one generic fertilizer.
@immutable
class FertOffer {
  const FertOffer(this.shop, this.product);
  final Shop shop;
  final ShopProduct product;
}

/// New or edited shop details (owner and status are set by the server rules).
@immutable
class ShopDraft {
  const ShopDraft({
    required this.name,
    required this.wilayatId,
    required this.phone,
    this.whatsapp,
    this.address,
    this.crNumber,
    this.agLicenseNumber,
  });
  final String name, wilayatId, phone;
  final String? whatsapp, address, crNumber, agLicenseNumber;

  Map<String, dynamic> toJson() => {
    'name': name,
    'wilayat_id': wilayatId,
    'phone': phone,
    'whatsapp': whatsapp,
    'address': address,
    'cr_number': crNumber,
    'ag_license_number': agLicenseNumber,
  };
}

@immutable
class ProductDraft {
  const ProductDraft({
    required this.name,
    required this.category,
    this.priceOmr,
    this.unit,
    this.available = true,
    this.genericId,
    this.packKg,
    this.label,
    this.variety,
    this.propagation,
    this.healthCertificate,
  });
  final String name;
  final ProductCategory category;
  final double? priceOmr;
  final String? unit;
  final bool available;
  final String? genericId;
  final double? packKg;
  final LabelInfo? label;
  final String? variety;
  final Propagation? propagation;
  final bool? healthCertificate;

  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category.name,
    'price_omr': priceOmr,
    'unit': unit,
    'available': available,
    'generic_id': category == ProductCategory.fertilizer ? genericId : null,
    'pack_kg': category == ProductCategory.fertilizer ? packKg : null,
    ...?(category == ProductCategory.pesticide ? label?.toJson() : null),
    if (category == ProductCategory.seedlings) ...{
      'variety': variety,
      'propagation': propagation?.name,
      'health_certificate': healthCertificate,
    },
  };
}

abstract class StoreRepository {
  Future<List<Shop>> approvedShops();
  Future<List<ShopProduct>> products(String shopId);

  /// Available offers of these generic fertilizers in approved shops.
  Future<List<FertOffer>> fertilizerOffers(Set<String> genericIds);

  /// Pesticides with a label in approved shops.
  Future<List<FertOffer>> pesticideOffers();

  /// Available products in approved shops whose name or active ingredient
  /// contains [query] (SPEC §12 search).
  Future<List<FertOffer>> searchProducts(String query);

  String? get currentUserId;
  Future<void> signIn(String email, String password);

  /// Returns true when the account still needs its email confirmed.
  Future<bool> signUp(String email, String password);
  Future<void> signOut();

  Future<Shop?> myShop();
  Future<void> registerShop(ShopDraft d);
  Future<void> updateShop(String id, ShopDraft d);
  Future<void> saveProduct(String shopId, ProductDraft d, {String? id});
  Future<void> deleteProduct(String id);

  // Admin.
  Future<List<Shop>> shopsByStatus(ShopStatus s);
  Future<void> setShopStatus(String id, ShopStatus s);
}

class SupabaseStoreRepository implements StoreRepository {
  SupabaseClient get _c => Supabase.instance.client;

  @override
  Future<List<Shop>> approvedShops() async => [
    for (final r in await _c.from('shops').select().eq('status', 'approved').order('name')) Shop.fromJson(r),
  ];

  @override
  Future<List<ShopProduct>> products(String shopId) async => [
    for (final r in await _c.from('shop_products').select().eq('shop_id', shopId).order('name'))
      ShopProduct.fromJson(r),
  ];

  @override
  Future<List<FertOffer>> fertilizerOffers(Set<String> genericIds) async {
    if (genericIds.isEmpty) return const [];
    final rows = await _c
        .from('shop_products')
        .select('*, shops!inner(*)')
        .inFilter('generic_id', genericIds.toList())
        .eq('available', true)
        .eq('shops.status', 'approved');
    return [
      for (final r in rows) FertOffer(Shop.fromJson(r['shops'] as Map<String, dynamic>), ShopProduct.fromJson(r)),
    ];
  }

  @override
  Future<List<FertOffer>> searchProducts(String query) async {
    final q = query.trim().replaceAll(RegExp(r'[%_,()]'), ' ');
    if (q.length < 2) return const [];
    final rows = await _c
        .from('shop_products')
        .select('*, shops!inner(*)')
        .or('name.ilike.%$q%,active_ingredient.ilike.%$q%')
        .eq('available', true)
        .eq('shops.status', 'approved')
        .limit(100);
    return [
      for (final r in rows) FertOffer(Shop.fromJson(r['shops'] as Map<String, dynamic>), ShopProduct.fromJson(r)),
    ];
  }

  @override
  Future<List<FertOffer>> pesticideOffers() async {
    final rows = await _c
        .from('shop_products')
        .select('*, shops!inner(*)')
        .eq('category', 'pesticide')
        .eq('available', true)
        .not('active_ingredient', 'is', null)
        .eq('shops.status', 'approved');
    return [
      for (final r in rows) FertOffer(Shop.fromJson(r['shops'] as Map<String, dynamic>), ShopProduct.fromJson(r)),
    ];
  }

  @override
  String? get currentUserId => _c.auth.currentUser?.id;

  @override
  Future<void> signIn(String email, String password) async {
    await _c.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<bool> signUp(String email, String password) async {
    final res = await _c.auth.signUp(email: email, password: password);
    return res.session == null;
  }

  @override
  Future<void> signOut() => _c.auth.signOut();

  @override
  Future<Shop?> myShop() async {
    final uid = currentUserId;
    if (uid == null) return null;
    final r = await _c.from('shops').select().eq('owner_id', uid).maybeSingle();
    return r == null ? null : Shop.fromJson(r);
  }

  @override
  Future<void> registerShop(ShopDraft d) => _c.from('shops').insert({...d.toJson(), 'owner_id': currentUserId});

  @override
  Future<void> updateShop(String id, ShopDraft d) => _c.from('shops').update(d.toJson()).eq('id', id);

  @override
  Future<void> saveProduct(String shopId, ProductDraft d, {String? id}) => id == null
      ? _c.from('shop_products').insert({...d.toJson(), 'shop_id': shopId})
      : _c.from('shop_products').update(d.toJson()).eq('id', id);

  @override
  Future<void> deleteProduct(String id) => _c.from('shop_products').delete().eq('id', id);

  @override
  Future<List<Shop>> shopsByStatus(ShopStatus s) async => [
    for (final r in await _c.from('shops').select().eq('status', s.name).order('created_at')) Shop.fromJson(r),
  ];

  @override
  Future<void> setShopStatus(String id, ShopStatus s) => _c.from('shops').update({'status': s.name}).eq('id', id);
}

final storeRepositoryProvider = Provider<StoreRepository>((ref) => SupabaseStoreRepository());

final approvedShopsProvider = FutureProvider<List<Shop>>((ref) => ref.watch(storeRepositoryProvider).approvedShops());

final shopProductsProvider = FutureProvider.family<List<ShopProduct>, String>(
  (ref, id) => ref.watch(storeRepositoryProvider).products(id),
);

final myShopProvider = FutureProvider<Shop?>((ref) => ref.watch(storeRepositoryProvider).myShop());

final pendingShopsProvider = FutureProvider<List<Shop>>(
  (ref) => ref.watch(storeRepositoryProvider).shopsByStatus(ShopStatus.pending),
);

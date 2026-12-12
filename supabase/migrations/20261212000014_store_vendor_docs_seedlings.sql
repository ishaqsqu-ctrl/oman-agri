-- Store, SPEC §12: vendor approval documents, seedling details, and the
-- greenhouse and services categories.
alter type product_category add value if not exists 'greenhouse';
alter type product_category add value if not exists 'services';

-- Commercial registration for every shop; the ministry licence for those
-- selling fertilizers or pesticides. The admin checks them before approval.
alter table shops
  add column cr_number text check (cr_number is null or char_length(cr_number) between 3 and 30),
  add column ag_license_number text check (ag_license_number is null or char_length(ag_license_number) between 3 and 40);

-- Seedlings: variety, how they were propagated, health certificate.
alter table shop_products
  add column variety text check (variety is null or char_length(variety) <= 60),
  add column propagation text check (propagation is null or propagation in ('offshoot', 'tissue_culture', 'seed', 'grafted', 'cutting')),
  add column health_certificate boolean;

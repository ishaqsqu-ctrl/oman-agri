-- Fertilizer schedule ↔ store (SPEC §7 "الربط بالمتجر"): a shop's product
-- names the generic fertilizer it is (urea, DAP, ...) and its pack size, so
-- the app can find it for each dose, price it per kg and count the packs.
alter table shop_products
  add column generic_id text references fertilizer_products(id),
  add column pack_kg numeric check (pack_kg is null or (pack_kg > 0 and pack_kg <= 2000));
create index shop_products_generic on shop_products(generic_id) where generic_id is not null;

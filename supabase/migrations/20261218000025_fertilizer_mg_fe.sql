-- Magnesium and iron content of fertilizer grades (FAO B16 pp. 104, 112),
-- so Epsom salt and iron chelate rows carry their nutrient. Draft until reviewed.
alter table fertilizer_products
  add column mg_pct numeric check (mg_pct between 0 and 100),
  add column fe_pct numeric check (fe_pct between 0 and 100);

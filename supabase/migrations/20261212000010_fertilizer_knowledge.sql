-- Fertilizer knowledge (PLAN 2.1): crop nutrient uptake, tree rates, fertilizer grades,
-- soil-test classes and nutrient recovery. Drafts until the owner reviews them (CLAUDE.md rule 2).

create table crop_nutrient_uptake (
  crop_id text primary key references crops(id) on delete cascade,
  n_per_unit numeric not null check (n_per_unit >= 0 and n_per_unit < 1000),
  p2o5_per_unit numeric not null check (p2o5_per_unit >= 0 and p2o5_per_unit < 1000),
  k2o_per_unit numeric not null check (k2o_per_unit >= 0 and k2o_per_unit < 1000),
  unit text not null,
  basis text not null check (basis in ('uptake', 'removal')),
  source_row text,
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  constraint crop_nutrient_uptake_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);
alter table crop_nutrient_uptake enable row level security;
create policy crop_nutrient_uptake_read on crop_nutrient_uptake for select to anon, authenticated using (status = 'published');
create policy crop_nutrient_uptake_admin_all on crop_nutrient_uptake for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

create table tree_nutrient_rates (
  crop_id text not null references crops(id) on delete cascade,
  age_from_years int not null check (age_from_years >= 0),
  age_to_years int check (age_to_years is null or age_to_years >= age_from_years),
  n_g_per_tree_year numeric check (n_g_per_tree_year >= 0),
  p_g_per_tree_year numeric check (p_g_per_tree_year >= 0),
  k_g_per_tree_year numeric check (k_g_per_tree_year >= 0),
  printed_as text,
  splits_note text,
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  primary key (crop_id, age_from_years),
  constraint tree_nutrient_rates_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);
alter table tree_nutrient_rates enable row level security;
create policy tree_nutrient_rates_read on tree_nutrient_rates for select to anon, authenticated using (status = 'published');
create policy tree_nutrient_rates_admin_all on tree_nutrient_rates for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

create table fertilizer_products (
  id text primary key,
  name_ar text not null,
  name_en text not null,
  n_pct numeric not null check (n_pct between 0 and 100),
  p2o5_pct numeric not null check (p2o5_pct between 0 and 100),
  k2o_pct numeric not null check (k2o_pct between 0 and 100),
  ca_pct numeric check (ca_pct between 0 and 100),
  s_pct numeric check (s_pct between 0 and 100),
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  constraint fertilizer_products_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);
alter table fertilizer_products enable row level security;
create policy fertilizer_products_read on fertilizer_products for select to anon, authenticated using (status = 'published');
create policy fertilizer_products_admin_all on fertilizer_products for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

create table soil_test_classes (
  nutrient text primary key,
  unit text not null,
  very_low_below numeric not null,
  low_below numeric not null,
  medium_below numeric not null,
  high_below numeric not null,
  relative_yield_very_low text,
  relative_yield_low text,
  relative_yield_medium text,
  relative_yield_high text,
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  constraint soil_test_classes_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);
alter table soil_test_classes enable row level security;
create policy soil_test_classes_read on soil_test_classes for select to anon, authenticated using (status = 'published');
create policy soil_test_classes_admin_all on soil_test_classes for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

create table nutrient_recovery (
  nutrient text not null,
  source_kind text not null,
  recovery_min_pct numeric not null check (recovery_min_pct > 0 and recovery_min_pct <= 100),
  recovery_max_pct numeric not null check (recovery_max_pct >= recovery_min_pct and recovery_max_pct <= 100),
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  primary key (nutrient, source_kind),
  constraint nutrient_recovery_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);
alter table nutrient_recovery enable row level security;
create policy nutrient_recovery_read on nutrient_recovery for select to anon, authenticated using (status = 'published');
create policy nutrient_recovery_admin_all on nutrient_recovery for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

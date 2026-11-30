-- PLAN step 1.1: farms, plots and everything the calculation engine needs
-- about them, plus the schedules and daily tasks it produces.
--
-- Privacy (CLAUDE.md, SPEC §2): a farmer sees and changes only their own
-- farms and everything under them. Row Level Security is on for every table
-- here; ownership is checked through the farm, so a row can never be moved
-- into someone else's farm.

create schema if not exists extensions;
create extension if not exists postgis with schema extensions;

create type irrigation_method as enum ('drip', 'bubbler', 'sprinkler', 'flood', 'falaj');
create type data_confidence as enum ('estimate', 'medium', 'precise');
create type soil_data_level as enum ('map', 'description', 'lab');
create type water_source as enum ('well', 'falaj', 'municipal', 'desalinated', 'other');
create type schedule_kind as enum ('irrigation', 'fertilizer', 'spray');

-- ---------------------------------------------------------------------------
-- Farms and plots

create table farms (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (length(name) between 1 and 80),
  location extensions.geography(Point, 4326),
  wilayat_id text references wilayats(id),
  created_at timestamptz not null default now()
);
create index farms_owner_idx on farms(owner_id);

create table plots (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references farms(id) on delete cascade,
  name text not null check (length(name) between 1 and 80),
  -- Drawn on the map; when present, the area is computed from it.
  boundary extensions.geography(Polygon, 4326),
  area_m2 numeric check (area_m2 > 0),
  crop_id text references crops(id),
  planted_on date,
  tree_age_years numeric check (tree_age_years >= 0 and tree_age_years < 200),
  created_at timestamptz not null default now(),
  constraint plots_area_known check (boundary is not null or area_m2 is not null)
);
create index plots_farm_idx on plots(farm_id);

-- The area always follows the drawn boundary (m², on the WGS84 ellipsoid).
create function public.plots_area_from_boundary() returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.boundary is not null then
    new.area_m2 := round(extensions.st_area(new.boundary)::numeric, 1);
  end if;
  return new;
end;
$$;

create trigger plots_area_from_boundary
  before insert or update on plots
  for each row execute function public.plots_area_from_boundary();

-- One irrigation setup per plot. Efficiency defaults come from the engine
-- (SPEC §6 step 6), so a missing value means "use the method's default".
create table irrigation_systems (
  plot_id uuid primary key references plots(id) on delete cascade,
  method irrigation_method not null,
  efficiency numeric check (efficiency > 0 and efficiency <= 1),
  plant_spacing_m numeric check (plant_spacing_m > 0 and plant_spacing_m < 50),
  row_spacing_m numeric check (row_spacing_m > 0 and row_spacing_m < 50),
  emitters_per_plant smallint check (emitters_per_plant between 1 and 100),
  emitter_flow_lph numeric check (emitter_flow_lph > 0 and emitter_flow_lph <= 500),
  updated_at timestamptz not null default now()
);

-- Soil, at three levels of knowledge (SPEC §5): read from the atlas, described
-- by hand, or measured by a laboratory. Every field is optional.
create table soil_profiles (
  id uuid primary key default gen_random_uuid(),
  plot_id uuid not null references plots(id) on delete cascade,
  level soil_data_level not null,
  confidence data_confidence not null,
  texture text check (texture in ('sand', 'loamy_sand', 'sandy_loam', 'loam', 'silt_loam', 'clay_loam', 'clay')),
  sand_pct numeric check (sand_pct between 0 and 100),
  silt_pct numeric check (silt_pct between 0 and 100),
  clay_pct numeric check (clay_pct between 0 and 100),
  ec_dsm numeric check (ec_dsm >= 0 and ec_dsm < 200),
  ph numeric check (ph between 0 and 14),
  organic_matter_pct numeric check (organic_matter_pct between 0 and 100),
  caco3_pct numeric check (caco3_pct between 0 and 100),
  field_capacity numeric check (field_capacity > 0 and field_capacity < 1),
  wilting_point numeric check (wilting_point > 0 and wilting_point < 1),
  has_gravel boolean,
  salt_crust boolean,
  source text,
  measured_on date,
  created_at timestamptz not null default now(),
  constraint soil_particles_sum check (
    sand_pct is null or silt_pct is null or clay_pct is null
    or abs(sand_pct + silt_pct + clay_pct - 100) <= 2),
  constraint soil_fc_above_wp check (
    field_capacity is null or wilting_point is null or field_capacity > wilting_point)
);
create index soil_profiles_plot_idx on soil_profiles(plot_id);

-- Irrigation water tests (SPEC §5): EC alone from a meter, or a full analysis.
create table water_tests (
  id uuid primary key default gen_random_uuid(),
  farm_id uuid not null references farms(id) on delete cascade,
  source water_source not null,
  ec_dsm numeric not null check (ec_dsm >= 0 and ec_dsm < 200),
  sar numeric check (sar >= 0 and sar < 200),
  chloride_meq_l numeric check (chloride_meq_l >= 0),
  boron_mg_l numeric check (boron_mg_l >= 0),
  bicarbonate_meq_l numeric check (bicarbonate_meq_l >= 0),
  ph numeric check (ph between 0 and 14),
  measured_on date not null default current_date,
  created_at timestamptz not null default now()
);
create index water_tests_farm_idx on water_tests(farm_id);

-- ---------------------------------------------------------------------------
-- Scientific parameters the irrigation engine needs (CLAUDE.md rule 2): each
-- with its source; a draft is invisible to farmers until the owner reviews it.

create table crop_water_params (
  crop_id text primary key references crops(id) on delete cascade,
  root_depth_min_m numeric check (root_depth_min_m > 0 and root_depth_min_m <= 5),
  root_depth_max_m numeric check (root_depth_max_m > 0 and root_depth_max_m <= 5),
  depletion_p numeric check (depletion_p > 0 and depletion_p < 1),
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  constraint crop_water_params_roots check (
    root_depth_min_m is null or root_depth_max_m is null or root_depth_max_m >= root_depth_min_m),
  constraint crop_water_params_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);

-- ---------------------------------------------------------------------------
-- Weather, cached per grid cell and day, with its source (SPEC §5).
-- Written only by the server (service role); readable by signed-in users.

create table weather_cache (
  cell text not null,
  day date not null,
  source text not null,
  tmax_c numeric,
  tmin_c numeric,
  rh_mean_pct numeric check (rh_mean_pct between 0 and 100),
  wind_2m_ms numeric check (wind_2m_ms >= 0),
  solar_mj_m2 numeric check (solar_mj_m2 >= 0),
  rain_mm numeric check (rain_mm >= 0),
  et0_mm numeric check (et0_mm >= 0),
  is_forecast boolean not null default true,
  fetched_at timestamptz not null default now(),
  primary key (cell, day, source)
);

-- ---------------------------------------------------------------------------
-- Schedules produced by the engine, and the farmer's daily tasks.

create table schedules (
  id uuid primary key default gen_random_uuid(),
  plot_id uuid not null references plots(id) on delete cascade,
  kind schedule_kind not null,
  confidence data_confidence not null,
  engine_version text not null,
  -- Every value the engine used, for "How was this calculated?".
  inputs jsonb not null default '{}'::jsonb,
  generated_at timestamptz not null default now()
);
create index schedules_plot_idx on schedules(plot_id);

create table schedule_items (
  id uuid primary key default gen_random_uuid(),
  schedule_id uuid not null references schedules(id) on delete cascade,
  period_start date not null,
  period_end date not null,
  stage text,
  litres_per_plant numeric check (litres_per_plant >= 0),
  litres_per_m2 numeric check (litres_per_m2 >= 0),
  run_minutes numeric check (run_minutes >= 0),
  events_per_period smallint check (events_per_period >= 0),
  farm_m3 numeric check (farm_m3 >= 0),
  steps jsonb not null default '[]'::jsonb,
  constraint schedule_items_period check (period_end >= period_start)
);
create index schedule_items_schedule_idx on schedule_items(schedule_id);

create table tasks (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  plot_id uuid not null references plots(id) on delete cascade,
  kind schedule_kind not null,
  due_on date not null,
  planned_litres numeric check (planned_litres >= 0),
  planned_minutes numeric check (planned_minutes >= 0),
  done_at timestamptz,
  done_litres numeric check (done_litres >= 0),
  created_at timestamptz not null default now()
);
create index tasks_owner_due_idx on tasks(owner_id, due_on);

create table notification_prefs (
  owner_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  quiet_start time,
  quiet_end time,
  morning_digest boolean not null default true,
  updated_at timestamptz not null default now()
);

-- Values the owner confirms later (CLAUDE.md): settings, never constants.
create table app_settings (
  key text primary key,
  value jsonb,
  note text,
  updated_at timestamptz not null default now()
);
insert into app_settings(key, value, note) values
  ('feddan_m2', null, 'Area of the Omani feddan in m²; to be confirmed with the Ministry.'),
  ('oman_met_api_url', null, 'Omani Meteorology API endpoint, once access is granted.');

-- ---------------------------------------------------------------------------
-- Ownership checks. security definer so policies can look through parents
-- without the caller needing rights on them; search_path pinned.

create function public.owns_farm(p_farm uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.farms f where f.id = p_farm and f.owner_id = auth.uid());
$$;

create function public.owns_plot(p_plot uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.plots p join public.farms f on f.id = p.farm_id
    where p.id = p_plot and f.owner_id = auth.uid());
$$;

create function public.owns_schedule(p_schedule uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.schedules s
    join public.plots p on p.id = s.plot_id
    join public.farms f on f.id = p.farm_id
    where s.id = p_schedule and f.owner_id = auth.uid());
$$;

revoke execute on function public.owns_farm(uuid), public.owns_plot(uuid), public.owns_schedule(uuid) from public;
grant execute on function public.owns_farm(uuid), public.owns_plot(uuid), public.owns_schedule(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Row Level Security

alter table farms enable row level security;
create policy farms_own on farms for all to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));

alter table plots enable row level security;
create policy plots_own on plots for all to authenticated
  using ((select public.owns_farm(farm_id))) with check ((select public.owns_farm(farm_id)));

alter table irrigation_systems enable row level security;
create policy irrigation_systems_own on irrigation_systems for all to authenticated
  using ((select public.owns_plot(plot_id))) with check ((select public.owns_plot(plot_id)));

alter table soil_profiles enable row level security;
create policy soil_profiles_own on soil_profiles for all to authenticated
  using ((select public.owns_plot(plot_id))) with check ((select public.owns_plot(plot_id)));

alter table water_tests enable row level security;
create policy water_tests_own on water_tests for all to authenticated
  using ((select public.owns_farm(farm_id))) with check ((select public.owns_farm(farm_id)));

alter table schedules enable row level security;
create policy schedules_own on schedules for all to authenticated
  using ((select public.owns_plot(plot_id))) with check ((select public.owns_plot(plot_id)));

alter table schedule_items enable row level security;
create policy schedule_items_own on schedule_items for all to authenticated
  using ((select public.owns_schedule(schedule_id))) with check ((select public.owns_schedule(schedule_id)));

alter table tasks enable row level security;
create policy tasks_own on tasks for all to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()) and (select public.owns_plot(plot_id)));

alter table notification_prefs enable row level security;
create policy notification_prefs_own on notification_prefs for all to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));

-- Knowledge: everyone reads what is published; admins manage drafts.
alter table crop_water_params enable row level security;
create policy crop_water_params_read on crop_water_params for select to anon, authenticated
  using (status = 'published');
create policy crop_water_params_admin_all on crop_water_params for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

-- Weather: signed-in users read; only the server writes (no write policy).
alter table weather_cache enable row level security;
create policy weather_cache_read on weather_cache for select to authenticated using (true);

-- Settings: everyone reads; admins change.
alter table app_settings enable row level security;
create policy app_settings_read on app_settings for select to anon, authenticated using (true);
create policy app_settings_admin_all on app_settings for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

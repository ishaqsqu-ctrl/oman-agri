-- Omani cultivated area and production by crop (NCSI Statistical Year Book,
-- Table 5-2). The fertilizer engine derives the default target yield from it.
create table omani_crop_production (
  crop_id text not null references crops(id) on delete cascade,
  year int not null check (year between 1970 and 2100),
  area_feddan numeric not null check (area_feddan > 0),
  production_t numeric not null check (production_t >= 0),
  source_row text,
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  primary key (crop_id, year),
  constraint omani_crop_production_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);
alter table omani_crop_production enable row level security;
create policy omani_crop_production_read on omani_crop_production for select to anon, authenticated
  using (status = 'published');
create policy omani_crop_production_admin_all on omani_crop_production for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

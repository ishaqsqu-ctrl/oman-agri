-- Published planting windows in Oman (research merge step 2, 18 Dec 2026).
-- The app already works out good planting months from the climate (calc
-- engine); these rows are the dates Omani trials or official sources give.
-- region: a governorate id, or 'oman' for the whole country. A window may run
-- over the new year (start after end). Rows start as drafts until the owner
-- reviews them, like every knowledge table.

create table crop_planting_windows (
  crop_id text not null references crops(id) on delete cascade,
  region text not null check (region ~ '^[a-z_]+$'),
  start_month smallint not null check (start_month between 1 and 12),
  start_day smallint not null check (start_day between 1 and 31),
  end_month smallint not null check (end_month between 1 and 12),
  end_day smallint not null check (end_day between 1 and 31),
  note_ar text check (length(note_ar) <= 1000),
  note_en text check (length(note_en) <= 1000),
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  primary key (crop_id, region, start_month, start_day),
  constraint crop_planting_windows_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);

alter table crop_planting_windows enable row level security;
create policy crop_planting_windows_read on crop_planting_windows for select to anon, authenticated
  using (status = 'published');
create policy crop_planting_windows_admin_all on crop_planting_windows for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

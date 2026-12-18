-- Winter chill a fruit tree needs to break dormancy, in hours between 0 and
-- 7.2 °C (research merge step 4). Kept apart from crop_requirements so each
-- value carries its own source (crop_requirements rows cite EcoCrop; these
-- cite Luedeling et al. 2009). Rows start as drafts until the owner reviews.

create table crop_chill (
  crop_id text primary key references crops(id) on delete cascade,
  chill_hours_min int not null check (chill_hours_min between 0 and 3000),
  note_ar text check (length(note_ar) <= 1000),
  note_en text check (length(note_en) <= 1000),
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  constraint crop_chill_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);

alter table crop_chill enable row level security;
create policy crop_chill_read on crop_chill for select to anon, authenticated
  using (status = 'published');
create policy crop_chill_admin_all on crop_chill for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

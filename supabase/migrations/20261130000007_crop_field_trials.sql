-- Unfamiliar crops shown with «يحتاج تجربة ميدانية» until Omani field trials are
-- published (SPEC §4). A crop is flagged by having a row here; the owner extends the list.

create table crop_field_trials (
  crop_id text primary key references crops(id) on delete cascade,
  note_ar text,
  note_en text,
  status knowledge_status not null default 'draft',
  source_id text not null references sources(id),
  source_page text,
  reviewed_by text,
  reviewed_at timestamptz,
  constraint crop_field_trials_published_reviewed check (
    status <> 'published' or (reviewed_by is not null and reviewed_at is not null))
);

alter table crop_field_trials enable row level security;
create policy crop_field_trials_read on crop_field_trials for select to anon, authenticated
  using (status = 'published');
create policy crop_field_trials_admin_all on crop_field_trials for all to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));
